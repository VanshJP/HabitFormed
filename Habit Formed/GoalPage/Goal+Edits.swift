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

    /// Its words are what it was read from, so new ones are read again: its key
    /// says them, and "20,000 users" is a new number to reach. The short name
    /// voice and the reminder use follows them too.
    func rename(_ words: String) {
        let old = climb, plan = Guide.goal(words, startingAt: hasNumber ? numberStart : nil)
        (title, name) = (words, words)
        // A bar is not read from what you weigh.
        defer { if health != nil, Guide.health(in: title, unit: unit) != health { health = nil } }
        guard !old.hasPlan, let plan else { return settle() }
        if let number = plan.number, hasNumber, number.unit == unit, number.goesDown == old.number?.goesDown {
            numberTarget = number.target
            trail.first?.gate = trail.isEmpty ? nil : number.target
            (title, name) = (plan.title, plan.name)
        } else if !hasNumber, let leg = trail.first, let new = plan.legs.first, new.adds == 0, plan.number == nil {
            // Often as before, unless the words say how often.
            leg.title = leg.perWeek == 0 || plan.saysPace || new.title.hasPrefix(Climb.without) ? new.title : Guide.withoutPace(words)
            if plan.saysPace, leg.perWeek > 0 { leg.perWeek = new.perWeek }
            title = leg.perWeek > 0 ? plan.title : words
            name = leg.title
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

    /// Lets Apple Health check a step off when it sees one of these, or no longer.
    func count(_ legID: UUID, from health: HealthKind?) {
        trail.first { $0.id == legID }?.healthRaw = health?.rawValue ?? ""
    }

    func move(_ legID: UUID, by offset: Int) {
        var values = trail.map(\.value)
        values.move(legID, by: offset)
        setTrail(values)
    }
}
