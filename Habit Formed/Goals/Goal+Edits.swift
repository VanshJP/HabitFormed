import Foundation
import SwiftData

/// What only a goal's own page changes. Call `Store.didChange()` after.
extension Goal {
    /// Its words are what it was read from, so new ones are read again:
    /// "20,000 users" is a new number to reach. The short name follows them too.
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

    func delete() {
        Store.context.delete(self)
        Store.didChange()
    }
}
