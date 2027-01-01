import Foundation
import SwiftData

/// Writes what was heard or touched, for a habit or a goal, and takes it back, a
/// whole sentence at a time.
enum Logbook {
    /// Call `AfterWrite.finish()` after this when the app may be put away. What is
    /// `joining` an earlier receipt is the same sentence, and one Undo takes back both.
    static func apply(_ entries: [Heard.Entry], joining earlier: UUID? = nil) -> Receipt? {
        // Readings last, so a step taken with one is not added on top of it.
        let ordered = entries.filter { !$0.isReading } + entries.filter(\.isReading)
        let changes = ordered.compactMap { entry in
            if let habit = HabitStore.habit(entry.goalID) { return write(entry.day, to: habit) }
            return Store.goal(entry.goalID).flatMap { write(entry, to: $0) }
        }
        guard !changes.isEmpty else { return nil }
        var receipt = earlier.flatMap { Receipts.find($0) } ?? Receipt(changes: [])
        if receipt.isUndone { receipt = Receipt(changes: []) }
        receipt.changes.removeAll(where: \.isUndone)
        receipt.changes += changes
        Receipts.save(receipt)
        Store.didChange()
        return receipt
    }

    /// One press of a goal's own button.
    static func check(_ goalID: UUID, _ leg: Climb.Leg) -> Receipt? {
        apply([.init(goalID: goalID, what: .step(legID: leg.id, count: 1, amount: nil), words: "", day: Calendar.current.startOfDay(for: .now))])
    }

    /// Its number, as it was typed.
    static func record(_ goalID: UUID, _ value: Double) -> Receipt? {
        apply([.init(goalID: goalID, what: .reading(value), words: "", day: Calendar.current.startOfDay(for: .now))])
    }

    /// A habit holds one log a day.
    static func isLogged(_ entry: Heard.Entry) -> Bool { HabitStore.habit(entry.goalID)?.isCompleted(on: entry.day) ?? false }

    private static func write(_ day: Date, to habit: Habit) -> Receipt.Change? {
        guard let log = habit.log(on: day, in: HabitStore.context) else { return nil }
        let standing = habit.standing(on: day)
        return .init(goalID: habit.id, label: habit.title + ",", step: habit.title, from: "", to: standing, left: standing.firstUppercased, day: day,
                     steps: [.init(legID: habit.id, at: log.loggedAt)])
    }

    private static func write(_ entry: Heard.Entry, to goal: Goal) -> Receipt.Change? {
        let before = goal.climb
        var change = Receipt.Change(goalID: goal.id, label: "", from: "", to: "", left: "", day: entry.day)
        var legID: UUID?
        switch entry.what {
        case .step(let leg, let count, let amount):
            legID = leg
            let time = Date.now
            for i in 0..<count {
                let at = time.addingTimeInterval(Double(i) / 1_000)
                guard goal.check(leg, on: entry.day, at: at, adds: amount) else { return nil }
                change.steps.append(.init(legID: leg, at: at))
            }
        case .reading(let said):
            if entry.change != nil, before.isUnsaid, before.number?.start != 0 { return nil }
            let value = entry.change.map { max(0, before.numberNow + $0) } ?? said
            // A day gone by is written at its noon, a rise or fall always now.
            let isPast = !Calendar.current.isDateInToday(entry.day) && entry.change == nil
            let at = isPast ? entry.day.addingTimeInterval(43_200) : .now
            change.replaced = (goal.readings ?? []).filter { Calendar.current.isDate($0.at, inSameDayAs: at) }.map { .init(at: $0.at, value: $0.value, healthID: $0.healthID) }
            goal.record(value, at: at)
            change.written = .init(at: at, value: value)
        }
        Wording.fill(&change, leg: legID, from: before, to: goal.climb)
        // "Saved $1,200 to $1,450" says more than which step it was.
        if case .step(_, _, _?) = entry.what { change.step = nil }
        if let written = change.written, let number = before.number, before.isUnsaid || before.numberNow == goal.climb.numberNow {
            (change.from, change.to) = ("", number.text(written.value, unit: number.isOfItself))
        }
        return change
    }

    // MARK: - Taking back

    /// Takes a sentence back, once. False when it already was.
    @discardableResult
    static func undo(_ id: UUID, only goalID: UUID? = nil) -> Bool {
        guard var receipt = Receipts.find(id) else { return false }
        var found = false
        for i in receipt.changes.indices.reversed() {
            let change = receipt.changes[i]
            guard !change.isUndone, goalID == nil || change.goalID == goalID else { continue }
            receipt.changes[i].isUndone = true
            found = true
            if let habit = HabitStore.habit(change.goalID) {
                if holds(habit, change), let day = change.day { habit.removeLog(on: day, in: HabitStore.context) }
            } else if let goal = Store.goal(change.goalID) {
                goal.erase(change)
            }
        }
        guard found else { return false }
        Receipts.save(receipt)
        Store.didChange()
        return true
    }

    /// Whether the log a habit has for that day is still the one written then, and
    /// not one made by hand since.
    private static func holds(_ habit: Habit, _ change: Receipt.Change) -> Bool {
        guard let day = change.day, let log = habit.completion(on: day) else { return false }
        return change.steps.contains { $0.isSame(.init(legID: habit.id, at: log.loggedAt)) }
    }

    /// Takes back the last time a goal's step was done today, by hand.
    static func uncheck(_ goalID: UUID, leg legID: UUID) {
        guard let goal = Store.goal(goalID),
              let step = (goal.steps ?? []).filter({ $0.legID == legID && $0.dayKey == DayKey.key(.now) }).max(by: { $0.at < $1.at }) else { return }
        remove(step, from: goal)
    }

    /// Takes one step out of a goal's history.
    static func remove(_ step: Step, from goal: Goal) {
        Receipts.forget(.init(legID: step.legID, at: step.at))
        goal.drop(step)
        goal.settle()
        Store.didChange()
    }

    static func remove(_ reading: Reading, from goal: Goal) {
        goal.drop(reading)
        goal.settle()
        Store.didChange()
    }

    /// "Undo", or "take back the run": the last thing said today, or said of one
    /// of them. What comes back holds only what was taken.
    static func takeBack(_ goalID: UUID? = nil) -> Receipt? {
        func isOpen(_ change: Receipt.Change) -> Bool {
            guard !change.isUndone, goalID == nil || change.goalID == goalID else { return false }
            return HabitStore.habit(change.goalID).map { holds($0, change) } ?? (Store.goal(change.goalID) != nil)
        }
        let last = Receipts.all.last { Calendar.current.isDateInToday($0.at) && $0.changes.contains(where: isOpen) }
        if var last {
            let taken = last.changes.filter(isOpen).map(\.id)
            if undo(last.id, only: goalID), let after = Receipts.find(last.id) {
                last.changes = after.changes.filter { taken.contains($0.id) }
                return last
            }
        }
        // Nothing said to take back, so what was logged by hand today.
        guard let goalID else { return nil }
        if let habit = HabitStore.habit(goalID) {
            guard habit.isCompletedToday, habit.isLoggedByHand else { return nil }
            habit.removeLog(on: .now, in: HabitStore.context)
            return Receipt(changes: [.init(goalID: goalID, label: habit.title + ",", step: habit.title, from: "", to: "not done", left: habit.standing(on: .now).firstUppercased, isUndone: true)])
        }
        guard let goal = Store.goal(goalID),
              let step = (goal.steps ?? []).filter({ $0.dayKey == DayKey.key(.now) }).max(by: { $0.at < $1.at }) else { return nil }
        let after = goal.climb, legID = step.legID
        remove(step, from: goal)
        var change = Receipt.Change(goalID: goalID, label: "", from: "", to: "", left: "", isUndone: true)
        Wording.fill(&change, leg: legID, from: goal.climb, to: after)
        change.left = Wording.left(goal.climb)
        return Receipt(changes: [change])
    }
}
