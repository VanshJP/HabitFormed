import SwiftUI

/// What is going on at Home besides the goals themselves: what was just
/// written, what is being heard, and a goal just reached.
@Observable
final class HomeModel {
    /// A goal just reached, for its own orange screen.
    var reached: UUID?
    /// Heard, but not surely enough to write.
    private(set) var guesses: [Heard.Entry] = []
    /// A few words at the foot, for a moment.
    var note: String?
    /// What Undo takes back, for a while after it was written.
    private(set) var undoes: String?
    /// The goal just said or made, to be brought into view.
    private(set) var spot: UUID?
    /// A goal asked for by voice.
    var wish: String?
    /// Nothing can be heard here, so it is typed.
    var isTyping = false

    let ear = Ear()
    @ObservationIgnored private var fading: Task<Void, Never>?

    var guess: Heard.Entry? { guesses.first }

    // MARK: - Doing

    /// Counts one more.
    func take(_ ask: Ask, on day: Date = .now) {
        guard case .step(let leg) = ask.kind, !ask.isClosed else { return }
        write([.init(goalID: ask.goalID, what: .step(legID: leg.id, count: 1, amount: nil), words: "", day: Calendar.current.startOfDay(for: day))])
    }

    /// Takes back the last of a day.
    func takeBack(_ ask: Ask, on day: Date = .now) {
        guard case .step(let leg) = ask.kind else { return }
        clear()
        Logbook.uncheck(ask.goalID, leg: leg.id, on: day)
    }

    /// Where a number stands today. The last one given is the one that counts.
    func give(_ ask: Ask, _ value: Double) {
        write([.init(goalID: ask.goalID, what: .reading(value), words: "", day: Calendar.current.startOfDay(for: .now))])
    }

    func undo() {
        clear()
        guard Logbook.takeBack() != nil else { return }
        Haptics.press()
        withMotion(Motion.finish) { reached = nil }
    }

    /// Yes to what was only half heard, or no.
    func answer(_ yes: Bool) {
        guard let guess else { return }
        withMotion(Motion.quick) { _ = guesses.removeFirst() }
        guard yes else { return }
        Haptics.press()
        write([guess])
    }

    private func write(_ entries: [Heard.Entry]) {
        let before = Store.goals().map(\.climb)
        clear()
        guard let receipt = Logbook.apply(entries) else { return }
        tell(receipt, after: before)
    }

    /// What was written, and whether it was the last of the day or of a goal.
    private func tell(_ receipt: Receipt, after before: [Climb]) {
        let now = Store.goals().map(\.climb), today = now.asks(on: .now)
        let isOver = !today.isEmpty && today.allSatisfy(\.isDone) && before.asks(on: .now).contains { !$0.isDone }
        offer(isOver ? "Done for today" : receipt.words)
        let open = Set(before.filter { !$0.isSummited }.map(\.id))
        if let goal = now.first(where: { $0.isSummited && open.contains($0.id) }) { reach(goal.id) } else if isOver { Haptics.arrive() }
    }

    private func reach(_ goal: UUID) {
        Task {
            try? await Task.sleep(for: .seconds(0.9))
            guard Store.goal(goal)?.summitedAt != nil else { return }
            withMotion(Motion.finish) { reached = goal }
            Haptics.arrive()
        }
    }

    // MARK: - The foot

    /// A second tap takes a step back too, so Undo need not stay for long.
    private func offer(_ words: String) {
        withMotion(Motion.quick) { undoes = words }
        guard !UIAccessibility.isVoiceOverRunning else { return }
        fade(after: 8)
    }

    private func say(_ words: String) {
        withMotion(Motion.quick) { note = words }
        fade(after: 2.6)
    }

    private func fade(after wait: Double) {
        fading?.cancel()
        fading = Task {
            try? await Task.sleep(for: .seconds(wait))
            if !Task.isCancelled { clear() }
        }
    }

    private func clear() {
        fading?.cancel()
        withMotion(Motion.quick) { (note, undoes) = (nil, nil) }
    }

    func show(_ goal: UUID) { spot = goal }
}

// MARK: - Hearing

extension HomeModel {
    var isListening: Bool { ear.state == .listening || ear.state == .preparing }

    func listen() {
        guard !isListening else { return ear.stop() }
        clear()
        guesses = []
        let climbs = Store.goals().map(\.climb)
        HeardModel.prewarm(climbs)
        Task {
            guard let said = await ear.listen(vocabulary: Voice.vocabulary(climbs)) else {
                isTyping = ear.state == .denied || ear.state == .unavailable
                return
            }
            guard !said.isEmpty else { return }
            read(said)
        }
    }

    func read(_ said: String) {
        clear()
        note = said
        let before = Store.goals().map(\.climb)
        Task { follow(await Voice.hear(said), after: before) }
    }

    /// Everything sure is saved by now. The rest is asked about, one by one.
    private func follow(_ outcome: Voice.Outcome, after before: [Climb]) {
        clear()
        guesses = outcome.guesses
        spot = (outcome.takenBack ?? outcome.receipt)?.changes.first?.goalID
        if let receipt = outcome.receipt { tell(receipt, after: before) }
        if outcome.askedToUndo {
            say(outcome.takenBack.map { "Took back \($0.words)" } ?? "Nothing to undo")
        } else if outcome.receipt == nil, guesses.isEmpty, outcome.wish == nil {
            if !outcome.isQuiet { say("Didn\u{2019}t catch that") }
        }
        wish = outcome.wish
    }
}
