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
        withMotion(Motion.roll) { home.check(leg, of: goal.climb, isDone: isDone) }
        Haptics.press()
    }

    func record(_ value: Double) {
        guard let ask = asks(of: goal.climb).first(where: \.isNumber) else { return }
        withMotion(Motion.roll) { home.give(ask, value) }
        Haptics.land()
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

    /// Takes off the steps that came with it.
    func simplify() {
        write { goal.setTrail(goal.climb.simplified) }
        Haptics.land()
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
        // The day and how often are written straight to the goal.
        Store.didChange()
    }

    /// Home says that it is reached, and has the Undo.
    func finish() {
        home.finish(goal.climb)
        dismiss()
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
