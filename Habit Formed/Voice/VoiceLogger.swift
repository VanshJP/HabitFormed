import SwiftUI

/// Listens, and sees to what was heard: what is sure is written at once, with an
/// Undo, and the rest is asked about one at a time.
@Observable
final class VoiceLogger {
    let ear = Ear()
    private(set) var guesses: [Heard.Entry] = []
    /// What the sentence has written so far, which a yes adds to.
    private var written: UUID?
    /// What was said, for as long as it is being read.
    private(set) var reading: String?
    /// New things asked for, until their sheet is open.
    var wishes: Wishes?
    /// Nothing can be heard here, so it is typed.
    var isTyping = false

    var guess: Heard.Entry? { guesses.first }
    var isListening: Bool { ear.isListening }
    var isReading: Bool { reading != nil }
    var isBusy: Bool { isListening || isReading }
    var words: String? { reading ?? (isListening ? ear.words.isEmpty ? "Listening" : ear.words : nil) }

    func listen(_ notices: Notices) {
        guard !isReading else { return }
        guard !isListening else { return ear.stop() }
        Haptics.medium()
        notices.clear()
        guesses = []
        let climbs = Voice.climbs()
        HeardModel.prewarm(climbs)
        WishModel.prewarm()
        Task {
            guard let said = await ear.listen(vocabulary: Voice.vocabulary(climbs)) else {
                isTyping = ear.state == .denied || ear.state == .unavailable
                return
            }
            guard !said.isEmpty else { return }
            read(said, notices)
        }
    }

    func read(_ said: String, _ notices: Notices) {
        reading = said
        Task {
            let outcome = await Voice.hear(said)
            reading = nil
            follow(outcome, notices)
        }
    }

    /// Yes to what was only half heard, or no.
    func answer(_ yes: Bool, _ notices: Notices) {
        guard let guess else { return }
        guesses.removeFirst()
        guard yes else { return Haptics.light() }
        guard let receipt = Logbook.apply([guess], joining: written) else { return }
        written = receipt.id
        notices.tell(receipt)
    }

    /// Everything sure is saved by now.
    private func follow(_ outcome: Voice.Outcome, _ notices: Notices) {
        guesses = outcome.guesses
        written = outcome.receipt?.id
        if let receipt = outcome.receipt {
            notices.tell(receipt)
        } else if outcome.askedToUndo {
            notices.say(outcome.takenBack.map { "Took back \($0.words)" } ?? "Nothing to undo", icon: "arrow.uturn.backward")
        } else if !outcome.already.isEmpty {
            notices.say("\(outcome.already.formatted(.list(type: .and))) already logged")
        } else if let noNumber = outcome.noNumber {
            notices.say(noNumber, icon: "number")
        } else if guesses.isEmpty, outcome.wishes == nil, !outcome.isQuiet {
            notices.say("Didn\u{2019}t catch that", icon: "mic.slash")
        }
        wishes = outcome.wishes
    }
}

extension View {
    /// What speaking can open: a field where nothing can be heard, and the list of
    /// new things that were asked for.
    func voiceSheets() -> some View { modifier(VoiceSheets()) }
}

private struct VoiceSheets: ViewModifier {
    @Environment(VoiceLogger.self) private var logger
    @Environment(Notices.self) private var notices
    @Environment(\.scenePhase) private var phase
    @AppStorage(ListenIntent.requestKey, store: ListenIntent.defaults) private var isAskedToListen = false
    /// Goals asked for through Siri.
    @AppStorage(TellIntent.wishKey) private var wish = ""

    func body(content: Content) -> some View {
        @Bindable var logger = logger
        content
            .sheet(isPresented: $logger.isTyping) {
                SaySheet(isRefused: logger.ear.state == .denied) { logger.read($0, notices) }
            }
            .sheet(item: $logger.wishes) { AddGoalsView(said: $0) }
            .onChange(of: isAskedToListen, initial: true) { take() }
            .onChange(of: wish, initial: true) { take() }
            .onChange(of: phase) { take() }
    }

    private func take() {
        guard phase == .active else { return }
        if isAskedToListen {
            isAskedToListen = false
            logger.listen(notices)
        }
        if !wish.isEmpty {
            logger.wishes = Wishes(saved: wish) ?? Wishes(goals: [wish])
            wish = ""
        }
    }
}
