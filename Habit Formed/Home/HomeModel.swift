import SwiftUI

/// What is going on at Home besides the goals themselves: what was just
/// written, what is being heard, and a goal just reached.
@Observable
final class HomeModel {
    /// A goal just reached, for its own screen. Undo waits under it.
    var reached: UUID? { didSet { if reached == nil, oldValue != nil, undoes != nil { fadeUndo() } } }
    /// What the scale reads while a finger is on it.
    var weighing: Weighing?
    /// Heard, but not surely enough to write.
    private(set) var guesses: [Heard.Entry] = []
    /// A few words at the foot, for a moment.
    var note: String?
    /// What Undo takes back, for a while after it was written.
    private(set) var undoes: String?
    /// The goal just said or made, to be brought into view.
    private(set) var spot: UUID?
    /// Goals asked for by voice.
    var wishes: Wishes?
    /// Nothing can be heard here, so it is typed.
    var isTyping = false

    let ear = Ear()
    @ObservationIgnored private var fading: Task<Void, Never>?

    struct Weighing: Equatable {
        var goalID: UUID
        var value: Double
    }

    var guess: Heard.Entry? { guesses.first }
    /// The line over the foot has something to say.
    var isSaying: Bool { isListening || guess != nil || note != nil || undoes != nil }

    // MARK: - Doing

    /// Counts one more.
    func take(_ ask: Ask, on day: Date = .now) {
        guard case .step(let leg) = ask.kind, !ask.isClosed else { return }
        write(leg, of: ask.goalID, on: day)
    }

    /// The thing itself is done, before its day.
    func finish(_ climb: Climb) {
        guard let leg = climb.currentLeg else { return }
        write(leg, of: climb.id)
    }

    /// One of a plan, ahead of its turn, or taken back from its own day.
    func check(_ leg: Climb.Leg, of climb: Climb, isDone: Bool) {
        guard isDone else { return write(leg, of: climb.id) }
        clear()
        for day in Set(climb.steps.filter { $0.legID == leg.id }.map(\.day)) { Logbook.uncheck(climb.id, leg: leg.id, on: day) }
    }

    /// Turns a count, up or down, by so many. False when there was nothing to
    /// turn back.
    @discardableResult
    func turn(_ ask: Ask, by count: Int) -> Bool {
        guard case .step(let leg) = ask.kind, !ask.isClosed, count > 0 || ask.dial.value > 0 || ask.dial.way == .left else { return false }
        let before = Store.goals().map(\.climb)
        clear()
        guard let receipt = Logbook.turn(ask.goalID, leg: leg.id, by: count) else { return Store.goal(ask.goalID)?.climb != before.first { $0.id == ask.goalID } }
        receipt.isTakingBack ? offer("Took back \(receipt.words)") : tell(receipt, after: before)
        return true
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

    private func write(_ leg: Climb.Leg, of goal: UUID, on day: Date = .now) {
        write([.init(goalID: goal, what: .step(legID: leg.id, count: 1, amount: nil), words: "", day: Calendar.current.startOfDay(for: day))])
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
            fading?.cancel()
            withMotion(Motion.finish) { reached = goal }
            Haptics.arrive()
        }
    }

    // MARK: - The foot

    /// A second tap takes a step back too, so Undo need not stay for long.
    private func offer(_ words: String) {
        withMotion(Motion.quick) { undoes = words }
        fadeUndo()
    }

    private func fadeUndo() {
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
    var isListening: Bool { ear.isListening }

    func listen() {
        guard !isListening else { return ear.stop() }
        clear()
        guesses = []
        let climbs = Store.goals().map(\.climb)
        HeardModel.prewarm(climbs)
        WishModel.prewarm()
        Task {
            guard let said = await ear.listen(vocabulary: Voice.vocabulary(climbs)) else {
                isTyping = ear.state == .denied || ear.state == .unavailable
                return
            }
            Haptics.lift()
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
            say(outcome.takenBack.map { "\($0.isTakingBack ? "Put" : "Took") back \($0.words)" } ?? "Nothing to undo")
        } else if outcome.receipt == nil, guesses.isEmpty, outcome.wishes == nil {
            if !outcome.isQuiet { say("Didn\u{2019}t catch that") }
        }
        wishes = outcome.wishes
    }
}
