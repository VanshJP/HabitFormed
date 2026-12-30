import SwiftUI

/// What Home is showing. What is saved is not kept here: it changes at once,
/// and this only decides which goal is in front of you.
@Observable
final class HomeModel {
    var focus: Ask.ID?
    /// Orange: nothing more to do today.
    var isFinished = false
    /// A goal just reached, for its own orange screen.
    var reached: UUID?
    /// The goal whose number is being given on a day that does not ask for it.
    private(set) var giving: UUID?
    /// A number turned to but not set yet, and the row it was turned on.
    private var turned: (ask: Ask.ID, value: Double)?
    /// Heard, but not surely enough to write.
    private(set) var guesses: [Heard.Entry] = []
    /// Said in place of the step, for a moment.
    var note: String?
    /// The words Undo undoes, or nil when there is nothing.
    private(set) var undoes: String?
    /// A goal asked for by voice.
    var wish: String?
    /// Nothing can be heard here, so it is typed.
    var isTyping = false

    let ear = Ear()
    @ObservationIgnored private var next: Task<Void, Never>?
    /// Come to by hand, so Undo is first for this goal.
    @ObservationIgnored private var visits: UUID?

    var guess: Heard.Entry? { guesses.first }
    /// The number half heard for what is on screen, and the day it was for.
    func heard(for ask: Ask) -> Heard.Entry? { guess.flatMap { $0.isReading && $0.goalID == ask.goalID ? $0 : nil } }
    var isUnset: Bool { turned != nil || guess != nil }

    func draft(for ask: Ask) -> Double? { turned?.ask == ask.id ? turned?.value : nil }

    /// Turns a number without writing it. What it was turned on stays in front.
    func turn(_ ask: Ask, to value: Double?) {
        turned = value.map { (ask.id, $0) }
        focus = ask.id
    }

    // MARK: - Doing

    /// Counts one, or says no when once is all a day holds.
    func take(_ ask: Ask, on day: Date = .now) {
        guard case .step(let leg) = ask.kind, !ask.isClosed else { return }
        calm()
        focus = ask.id
        write([.init(goalID: ask.goalID, what: .step(legID: leg.id, count: 1, amount: nil), words: "", day: Calendar.current.startOfDay(for: day))])
        goOn(after: 1.4)
    }

    /// Takes back the last of a day.
    func takeBack(_ ask: Ask, on day: Date = .now) {
        guard case .step(let leg) = ask.kind else { return }
        calm()
        Logbook.uncheck(ask.goalID, leg: leg.id, on: day)
        look()
        stay(on: ask.goalID)
    }

    func set(_ ask: Ask) {
        guard let value = draft(for: ask) else { return }
        Haptics.press()
        calm()
        focus = ask.id
        // Said, and now sure.
        let said = heard(for: ask)
        if let guess, guess.goalID == ask.goalID { guesses.removeFirst() }
        write([.init(goalID: ask.goalID, what: .reading(value), words: "", day: said?.day ?? Calendar.current.startOfDay(for: .now))])
        goOn(after: 1)
    }

    /// Yes to a step that was only half heard.
    func agree() {
        guard let guess else { return }
        Haptics.press()
        guesses.removeFirst()
        write([guess])
        goOn(after: 1.2)
    }

    func undo() {
        calm()
        if isUnset {
            turned = nil
            if !guesses.isEmpty { guesses.removeFirst() }
            if let guess { propose(guess) }
            return
        }
        let mine = visits.flatMap { id in Self.open.contains { $0.goalID == id } ? id : nil }
        guard let receipt = Logbook.takeBack(mine), let goal = receipt.changes.last?.goalID else { return look() }
        Haptics.press()
        look()
        withMotion(Motion.flood) { isFinished = false }
        reached = nil
        stay(on: goal)
    }

    // MARK: - Going

    func visit(_ ask: Ask) {
        calm()
        drop()
        visits = ask.goalID
        withMotion(Motion.quick) { focus = ask.id }
    }

    /// Any touch cuts short what the screen was about to do, never what was
    /// saved.
    func calm() {
        next?.cancel()
        next = nil
        note = nil
    }

    /// Back to the goals from the orange.
    func leaveFinish() {
        calm()
        withMotion(Motion.flood) { isFinished = false }
    }

    /// To the next step of today, or orange when there is none.
    func goOn(after wait: Double) {
        next = Task {
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled, turned == nil else { return }
            if let guess { return propose(guess) }
            let asks = Store.goals().map(\.climb).asks(on: .now)
            visits = nil
            if let ask = asks.first(where: { !$0.isDone }) {
                withMotion(Motion.quick) { focus = ask.id }
            } else if !asks.isEmpty {
                finish()
            }
        }
    }

    /// Which screen to open on.
    func arrive(_ asks: [Ask]) {
        look()
        if !asks.isEmpty, asks.allSatisfy(\.isDone) { isFinished = true }
    }

    /// A goal just begun comes to the front.
    func welcome(_ goal: UUID) {
        calm()
        withMotion(Motion.flood) { isFinished = false }
        show(goal)
    }

    /// Reads again what Undo would undo.
    func look() { undoes = Self.open.last?.label.trimmingCharacters(in: .punctuationCharacters) }

    private func finish() {
        guard !isFinished else { return }
        withMotion(Motion.flood) { isFinished = true }
        Haptics.arrive()
    }

    private func stay(on goal: UUID) {
        let rows = Store.goals().map(\.climb).rows(on: .now)
        guard let ask = rows.first(where: { $0.goalID == goal }) else { return }
        visits = goal
        withMotion(Motion.quick) { focus = ask.id }
    }

    /// Off to a goal's page: nothing unset is waiting on the way back.
    func leave() {
        calm()
        drop()
    }

    private func drop() {
        giving = nil
        turned = nil
        guesses = []
    }

    private func write(_ entries: [Heard.Entry]) {
        let before = Set(Store.goals().filter { $0.summitedAt != nil }.map(\.id))
        turned = nil
        _ = Logbook.apply(entries)
        look()
        if let goal = Store.goals().first(where: { $0.summitedAt != nil && !before.contains($0.id) }) { reach(goal.id) }
    }

    private func reach(_ goal: UUID) {
        Task {
            try? await Task.sleep(for: .seconds(0.9))
            withMotion(Motion.flood) { reached = goal }
            Haptics.arrive()
        }
    }

    /// Everything written today that can still be taken back.
    private static var open: [Receipt.Change] {
        Receipts.all.filter { Calendar.current.isDateInToday($0.at) }.flatMap(\.changes)
            .filter { !$0.isUndone && Store.goal($0.goalID) != nil }
    }
}

// MARK: - Hearing

extension HomeModel {
    var isListening: Bool { ear.state == .listening || ear.state == .preparing }

    /// `ask` is what is on screen, which stays until what was said is written.
    func listen(on ask: Ask?) {
        guard !isListening else { return ear.stop() }
        calm()
        drop()
        let climbs = Store.goals().map(\.climb)
        HeardModel.prewarm(climbs)
        Task {
            guard let said = await ear.listen(vocabulary: Voice.vocabulary(climbs)) else {
                isTyping = ear.state == .denied || ear.state == .unavailable
                return
            }
            guard !said.isEmpty else { return }
            read(said, on: ask)
        }
    }

    func read(_ said: String, on ask: Ask?) {
        note = said
        focus = ask?.id
        Task { follow(await Voice.hear(said, focus: ask?.goalID)) }
    }

    /// Everything is saved by now. Each goal it touched is shown in turn, then
    /// whatever was not sure.
    func follow(_ outcome: Voice.Outcome) {
        calm()
        look()
        if outcome.askedToUndo {
            guard let goal = outcome.takenBack?.changes.last?.goalID else { return say("Nothing to undo") }
            withMotion(Motion.flood) { isFinished = false }
            return stay(on: goal)
        }
        let goals = outcome.receipt?.changes.map(\.goalID) ?? []
        guesses = outcome.guesses
        guard !goals.isEmpty || !guesses.isEmpty || outcome.wish != nil else {
            if !outcome.isQuiet { say("Didn\u{2019}t catch that") }
            return
        }
        withMotion(Motion.flood) { isFinished = false }
        next = Task {
            for goal in goals {
                show(goal)
                try? await Task.sleep(for: .seconds(1.3))
                if Task.isCancelled { return }
            }
            if let guess { return propose(guess) }
            if let words = outcome.wish { return wish = words }
            goOn(after: 0.3)
        }
    }

    private func show(_ goal: UUID) {
        let rows = Store.goals().map(\.climb).rows(on: .now).filter { $0.goalID == goal }
        guard let ask = rows.first(where: \.isDone) ?? rows.first else { return }
        withMotion(Motion.quick) { focus = ask.id }
    }

    /// Puts what was half heard on its instrument, to be set by hand.
    private func propose(_ guess: Heard.Entry) {
        giving = guess.isReading ? guess.goalID : nil
        let rows = Store.goals().map(\.climb).rows(on: .now, giving: giving).filter { $0.goalID == guess.goalID }
        guard let ask = rows.first(where: { guess.isReading == $0.isNumber }) ?? rows.first else { return }
        withMotion(Motion.quick) { focus = ask.id }
        if case .reading(let value) = guess.what { turned = (ask.id, value) }
    }

    private func say(_ words: String) {
        note = words
        next = Task {
            try? await Task.sleep(for: .seconds(2.6))
            if !Task.isCancelled { note = nil }
        }
    }
}
