import SwiftData
import SwiftUI

/// What the page writes.
extension GoalView {
    func write(_ change: () -> Void) {
        withMotion(Motion.roll, change)
        Store.didChange()
    }

    /// A one-off, done ahead of its turn or taken back from its own day.
    func check(_ leg: Climb.Leg, isDone: Bool) {
        withMotion(Motion.roll) {
            if isDone {
                for day in Set(goal.climb.steps.filter { $0.legID == leg.id }.map(\.day)) { Logbook.uncheck(goal.id, leg: leg.id, on: day) }
            } else {
                log(.step(legID: leg.id, count: 1, amount: nil))
            }
        }
        Haptics.press()
    }

    func record(_ value: Double) {
        guard let ask = asks(of: goal.climb).first(where: \.isNumber) else { return }
        withMotion(Motion.roll) { home.give(ask, value) }
        Haptics.land()
    }

    private func log(_ what: Heard.What) {
        _ = Logbook.apply([.init(goalID: goal.id, what: what, words: "", day: Calendar.current.startOfDay(for: .now))])
    }

    func startToday() {
        write { goal.startsOn = Calendar.current.startOfDay(for: now) }
        Haptics.press()
    }

    func fit() {
        write { goal.setTrail(goal.climb.fitted(from: now)) }
        Haptics.tick()
    }

    func move(to day: Date) {
        write { goal.summitOn = day }
        Haptics.tick()
    }

    func shift(_ leg: Climb.Leg, by offset: Int) {
        write { goal.move(leg.id, by: offset) }
        Haptics.tick()
    }

    func edit(_ leg: Climb.Leg) {
        draft = leg
        removesDraft = false
        sheet = .leg(isNew: false)
    }

    func add() {
        draft = Climb.Leg(title: "", times: 8, perWeek: 2)
        removesDraft = false
        sheet = .leg(isNew: true)
    }

    func sheetClosed() {
        let old = goal.climb.legs.first { $0.id == draft.id }
        var leg = draft
        // A step left without words keeps the ones it had.
        leg.title = draft.title.trimmed.isEmpty ? old?.title ?? "" : draft.title.trimmed
        if !leg.title.isEmpty, removesDraft || leg != old {
            write { goal.put(leg, remove: removesDraft) }
        }
        draft = Climb.Leg(title: "")
        // The day sheet writes straight to the goal.
        Store.didChange()
    }

    /// Leaves first, so nothing is still reading it.
    func delete() {
        isGone = true
        let goal = goal
        dismiss()
        Task {
            try? await Task.sleep(for: .seconds(0.7))
            goal.modelContext?.delete(goal)
            Store.didChange()
        }
    }
}
