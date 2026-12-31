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

    var isListening: Bool { state == .preparing || state == .listening }

    /// The sentence, or nil when cancelled, refused, unavailable or busy.
    /// Silence gives an empty string. `isGoal` is for what someone wants, which
    /// takes more thinking than what they did.
    func listen(vocabulary: [String], isGoal: Bool = false) async -> String? {
        #if DEBUG
        if let script = Self.script { return await play(script, isGoal: isGoal) }
        #endif
        return await run(vocabulary, isGoal: isGoal) { hearing in
            guard await AVAudioApplication.requestRecordPermission() else { return false }
            try await self.microphone.start(into: hearing.feed, as: hearing.format) { level in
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
        // Up with the voice, and down slowly, or the mark flickers.
        self.level = max(level, self.level * 0.85)
        if level > 0.35 { loudAt = .now }
    }

    /// `source` starts the sound, and says false when it was not allowed to.
    func run(_ vocabulary: [String], isGoal: Bool = false, source: (Hearing) async throws -> Bool) async -> String? {
        guard !isListening else { return nil }
        turn += 1
        let mine = turn
        (state, words, level, isStopping) = (.preparing, "", 0, false)
        do {
            let hearing = try await Hearing(vocabulary: vocabulary)
            guard mine == turn else { hearing.cancel(); return nil }
            guard try await source(hearing) else { hearing.cancel(); state = .denied; return nil }
            guard mine == turn else { microphone.stop(); hearing.cancel(); return nil }
            state = .listening
            try await hearing.begin()
            let isSilent = await wait(turn: mine, isGoal: isGoal) { hearing.text }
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

    #if DEBUG
    /// A turn with no sound in it, for looking at one.
    func act(isGoal: Bool, _ text: () -> String) async -> String? {
        guard !isListening else { return nil }
        turn += 1
        let mine = turn
        (state, words, level, isStopping) = (.listening, "", 0, false)
        _ = await wait(turn: mine, isGoal: isGoal, for: text)
        guard mine == turn else { return nil }
        (state, level) = (.idle, 0)
        return words
    }
    #endif

    /// Until nothing new and no voice comes for as long as the words ask for
    /// (`Pause`), or a little longer in a loud room. Six quiet seconds of nothing
    /// gives up, and that is the one true answer.
    private func wait(turn mine: Int, isGoal: Bool, for text: () -> String) async -> Bool {
        let began = Date.now
        var changed = began
        while mine == turn, !isStopping {
            try? await Task.sleep(for: .milliseconds(100))
            guard mine == turn else { return false }
            if Task.isCancelled { cancel(); return false }
            let heard = text()
            if heard != words { words = heard; changed = .now }
            let still = -changed.timeIntervalSinceNow, pause = Pause.seconds(after: words, isGoal: isGoal)
            if !words.isEmpty, still > pause + 1.3 || (still > pause && -loudAt.timeIntervalSinceNow > 0.8) { return false }
            if words.isEmpty, -began.timeIntervalSinceNow > 6, -loudAt.timeIntervalSinceNow > 2 { return true }
            if -began.timeIntervalSinceNow > 30 { return false }
        }
        return false
    }
}
