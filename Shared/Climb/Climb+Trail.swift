import Foundation

/// Changing a trail. On a goal with a number the last camp is the number
/// itself, so each follows the other, and camps stay in order whatever moves.
nonisolated extension [Climb.Leg] {
    private var lastCamp: Int? { lastIndex { $0.gate != nil } }

    /// Not the only leg, nor the only one that ends at the number.
    func canRemove(_ leg: Climb.Leg) -> Bool {
        count > 1 && (leg.gate == nil || filter { $0.gate != nil }.count > 1)
    }

    /// Changes a leg, or adds one: before the summit, or before the last camp,
    /// since nothing comes after the number is reached.
    mutating func put(_ leg: Climb.Leg, number: inout Climb.Number?) {
        if let index = firstIndex(where: { $0.id == leg.id }) {
            self[index] = leg
            if index == lastCamp, let gate = leg.gate { number?.target = gate }
            if let number { keepCampsInOrder(goesDown: number.goesDown) }
        } else {
            let endsThere = last.map { $0.gate != nil || ($0.isOnce && count > 1) } ?? false
            insert(leg, at: endsThere ? count - 1 : count)
        }
    }

    mutating func take(off leg: Climb.Leg, number: Climb.Number?) {
        guard canRemove(leg), let index = firstIndex(where: { $0.id == leg.id }) else { return }
        remove(at: index)
        if leg.gate != nil, let camp = lastCamp, let number { self[camp].gate = number.target }
    }

    /// The summit stays last, so it still waits for its day, and so does the
    /// number, which nothing comes after.
    func canMove(_ id: UUID, by offset: Int) -> Bool {
        guard let index = firstIndex(where: { $0.id == id }), indices.contains(index + offset), let last else { return false }
        guard Swift.max(index, index + offset) == count - 1 else { return true }
        if last.isOnce { return false }
        return last.gate == nil || self[Swift.min(index, index + offset)].gate != nil
    }

    mutating func move(_ id: UUID, by offset: Int) {
        guard canMove(id, by: offset), let index = firstIndex(where: { $0.id == id }) else { return }
        swapAt(index, index + offset)
        if self[index].gate != nil, self[index + offset].gate != nil {
            (self[index].gate, self[index + offset].gate) = (self[index + offset].gate, self[index].gate)
        }
    }

    /// None lies beyond the one after it, or the number could be reached with
    /// a camp still ahead.
    private mutating func keepCampsInOrder(goesDown: Bool) {
        var next: Double?
        for i in indices.reversed() {
            guard let gate = self[i].gate else { continue }
            let kept = next.map { goesDown ? Swift.max(gate, $0) : Swift.min(gate, $0) } ?? gate
            self[i].gate = kept
            next = kept
        }
    }
}
