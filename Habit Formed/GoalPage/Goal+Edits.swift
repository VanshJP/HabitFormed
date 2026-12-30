import Foundation
import SwiftData

/// What only a goal's own page changes. Call `Store.didChange()` after.
extension Goal {
    /// Makes the trail match, keeping each leg that stays.
    func setTrail(_ values: [Climb.Leg]) {
        let kept = Set(values.map(\.id))
        for old in legs ?? [] where !kept.contains(old.id) {
            legs?.removeAll { $0 === old }
            modelContext?.delete(old)
        }
        for (order, value) in values.enumerated() {
            if let leg = legs?.first(where: { $0.id == value.id }) {
                leg.value = value
                leg.order = order
            } else {
                let leg = Leg(value, order: order)
                modelContext?.insert(leg)
                leg.goal = self
            }
        }
        settle()
    }

    /// Changes one leg, adds it, or takes it off.
    func put(_ leg: Climb.Leg, remove: Bool = false) {
        var values = trail.map(\.value)
        var number = climb.number
        if remove { values.take(off: leg, number: number) } else { values.put(leg, number: &number) }
        if let number { numberTarget = number.target }
        setTrail(values)
    }

    func move(_ legID: UUID, by offset: Int) {
        var values = trail.map(\.value)
        values.move(legID, by: offset)
        setTrail(values)
    }
}

extension Date {
    /// "May 31", with the year once it is far enough to be in doubt.
    var dayName: String {
        let isFar = abs(timeIntervalSinceNow) > 300 * 86_400
        return formatted(isFar ? .dateTime.month(.wide).day().year() : .dateTime.month(.wide).day())
    }
}
