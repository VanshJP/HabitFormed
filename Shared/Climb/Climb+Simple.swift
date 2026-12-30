import Foundation

nonisolated extension Climb {
    /// The goal as it would be made today, with none of the steps that came
    /// with it: only its number, each one it counts, the thing itself, or what
    /// it is on now, for as long as you like. What was done stays done.
    var simplified: [Leg] {
        if isGivenByHand { return [] }
        if number != nil {
            guard var each = legs.last(where: { $0.gate != nil }), each.adds == 1 else { return [] }
            each.gate = number?.target
            return [each]
        }
        guard legs.count > 1, let last = legs.last else { return legs }
        if last.isOnce {
            var thing = last
            (thing.title, thing.note) = (title, "")
            return [thing]
        }
        guard var habit = currentLeg ?? legs.last else { return legs }
        habit.times = 0
        return [habit]
    }
}
