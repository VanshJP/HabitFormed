import AVFoundation
import Foundation
import Observation
import os

/// Listens for one sentence and stops by itself when it is over.
@Observable
final class Ear {
    enum State: Equatable {
        case idle, preparing, listening
        /// The microphone was refused.
        case denied
        /// No speech recognition on this device or in this language.
        case unavailable
    }

    private(set) var state = State.idle
    /// What has been heard so far.
    private(set) var words = ""
    /// How loud it is, 0 to 1.
    private(set) var level = 0.0

    @ObservationIgnored private let microphone = Microphone()
    @ObservationIgnored private var turn = 0
    @ObservationIgnored private var isStopping = false
    @ObservationIgnored private var loudAt = Date.distantPast

    /// The sentence, or nil when cancelled, refused, unavailable or busy.
    /// Silence gives an empty string.
    func listen(vocabulary: [String]) async -> String? {
        await run(vocabulary) { hearing in
            guard await AVAudioApplication.requestRecordPermission() else { return false }
            try self.microphone.start(into: hearing.feed, as: hearing.format) { level in
                Task { @MainActor in self.heard(level) }
            }
            return true
        }
    }

    /// Ends the sentence now.
    func stop() { isStopping = true }

    /// Drops it.
    func cancel() {
        turn += 1
        microphone.stop()
        (state, words, level) = (.idle, "", 0)
    }

    func heard(_ level: Double) {
        guard state == .listening else { return }
        self.level = level
        if level > 0.35 { loudAt = .now }
    }

    /// `source` starts the sound, and says false when it was not allowed to.
    func run(_ vocabulary: [String], source: (Hearing) async throws -> Bool) async -> String? {
        guard state != .preparing, state != .listening else { return nil }
        turn += 1
        let mine = turn
        (state, words, level, isStopping) = (.preparing, "", 0, false)
        do {
            let hearing = try await Hearing(vocabulary: vocabulary)
            guard mine == turn else { hearing.cancel(); return nil }
            guard try await source(hearing) else { hearing.cancel(); state = .denied; return nil }
            guard mine == turn else { microphone.stop(); hearing.cancel(); return nil }
            state = .listening
            let isSilent = await wait(for: hearing, turn: mine)
            guard mine == turn else { hearing.cancel(); return nil }
            microphone.stop()
            level = 0
            // Finishing a silent stretch can invent a word.
            let finished = await hearing.finish()
            let said = isSilent ? "" : finished
            guard mine == turn else { return nil }
            (state, words) = (.idle, said)
            return said
        } catch {
            guard mine == turn else { return nil }
            Logger(subsystem: "com.vansh.Habit-Formed", category: "voice").error("Not listening: \(error, privacy: .public)")
            microphone.stop()
            state = .unavailable
            return nil
        }
    }

    /// Until 1.2 seconds pass with nothing new and no voice, or 2.5 with
    /// nothing new in a loud room. Six quiet seconds of nothing gives up, and
    /// that is the one true answer.
    private func wait(for hearing: Hearing, turn mine: Int) async -> Bool {
        let began = Date.now
        var changed = began
        while mine == turn, !isStopping {
            try? await Task.sleep(for: .milliseconds(100))
            guard mine == turn else { return false }
            if Task.isCancelled { cancel(); return false }
            if hearing.text != words { words = hearing.text; changed = .now }
            let still = -changed.timeIntervalSinceNow
            if !words.isEmpty, still > 2.5 || (still > 1.2 && -loudAt.timeIntervalSinceNow > 0.8) { return false }
            if words.isEmpty, -began.timeIntervalSinceNow > 6, -loudAt.timeIntervalSinceNow > 2 { return true }
            if -began.timeIntervalSinceNow > 30 { return false }
        }
        return false
    }
}
