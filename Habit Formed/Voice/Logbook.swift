import Foundation
import SwiftData

/// Writes what was heard, and takes it back, a whole sentence at a time.
enum Logbook {
    /// Call `AfterWrite.finish()` after this when the app may be put away.
    static func apply(_ entries: [Heard.Entry]) -> Receipt? {
        // Readings last, so a step taken with one is not added on top of it.
        let ordered = entries.filter { !$0.isReading } + entries.filter(\.isReading)
        var changes: [Receipt.Change] = []
        for entry in ordered {
            guard let goal = Store.goal(entry.goalID), let change = write(entry, to: goal) else { continue }
            changes.append(change)
        }
        guard !changes.isEmpty else { return nil }
        let receipt = Receipt(changes: changes)
        Receipts.save(receipt)
        Store.didChange()
        return receipt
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
            let value = entry.change.map { max(0, before.numberNow + $0) } ?? said
            // A day gone by is written at its noon, a rise or fall always now.
            let isPast = !Calendar.current.isDateInToday(entry.day) && entry.change == nil
            let at = isPast ? entry.day.addingTimeInterval(43_200) : .now
            change.replaced = (goal.readings ?? []).filter { Calendar.current.isDate($0.at, inSameDayAs: at) }
                .map { .init(at: $0.at, value: $0.value) }
            goal.record(value, at: at)
            change.written = .init(at: at, value: value)
        }
        Wording.fill(&change, leg: legID, from: before, to: goal.climb)
        if let written = change.written, let number = before.number, before.numberNow == goal.climb.numberNow {
            (change.from, change.to) = ("", number.text(written.value, unit: number.isMoney))
        }
        return change
    }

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
            if let goal = Store.goal(change.goalID) { goal.erase(change) }
        }
        guard found else { return false }
        Receipts.save(receipt)
        Store.didChange()
        return true
    }

    /// Takes back the last time a step was done on a day, by hand: that step and
    /// nothing written since. A day's key is down for any step that comes round,
    /// so without one of `legID` it is the last of those.
    @discardableResult
    static func uncheck(_ goalID: UUID, leg legID: UUID, on day: Date = .now) -> Bool {
        guard let goal = Store.goal(goalID) else { return false }
        let key = DayKey.key(day), paced = Set(goal.trail.map(\.value).filter { !$0.isOnce }.map(\.id))
        let taken = (goal.steps ?? []).filter { $0.dayKey == key }.sorted { $0.at < $1.at }
        guard let step = taken.last(where: { $0.legID == legID }) ?? taken.last(where: { paced.contains($0.legID) }) else { return false }
        Receipts.forget(.init(legID: step.legID, at: step.at))
        goal.uncheck(step.legID, on: day)
        Store.didChange()
        return true
    }

    /// "Undo", or "take back the run": the last thing said today, or said of a
    /// goal. What comes back holds only what was taken.
    static func takeBack(_ goalID: UUID? = nil) -> Receipt? {
        func isOpen(_ change: Receipt.Change) -> Bool {
            !change.isUndone && (goalID == nil || change.goalID == goalID) && Store.goal(change.goalID) != nil
        }
        let last = Receipts.all.last { Calendar.current.isDateInToday($0.at) && $0.changes.contains(where: isOpen) }
        if var last {
            let taken = last.changes.filter(isOpen).map(\.id)
            if undo(last.id, only: goalID), let after = Receipts.find(last.id) {
                last.changes = after.changes.filter { taken.contains($0.id) }
                return last
            }
        }
        // Nothing said to take back, so the goal's last step of today.
        guard let goalID, let goal = Store.goal(goalID),
              let step = (goal.steps ?? []).filter({ $0.dayKey == DayKey.key(.now) }).max(by: { $0.at < $1.at }) else { return nil }
        let after = goal.climb
        let legID = step.legID
        goal.uncheck(legID)
        var change = Receipt.Change(goalID: goalID, label: "", from: "", to: "", left: "", isUndone: true)
        Wording.fill(&change, leg: legID, from: goal.climb, to: after)
        change.left = Wording.left(goal.climb)
        Store.didChange()
        return Receipt(changes: [change])
    }
}
