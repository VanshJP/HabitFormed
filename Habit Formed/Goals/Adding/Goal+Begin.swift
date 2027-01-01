import Foundation
import SwiftData

extension Goal {
    /// Makes a goal. `isUnsaid` when nobody was asked where its number stands. Call
    /// `Store.didChange()` after the last.
    @discardableResult
    static func add(_ plan: Plan, startsOn: Date, place: Int, health: HealthNumber? = nil, isUnsaid: Bool = false) -> Goal {
        let goal = Goal(title: plan.title, name: plan.name, startsOn: startsOn, summitOn: plan.summitOn)
        goal.isUndated = !plan.saysDay
        goal.place = place
        if let number = plan.number {
            goal.hasNumber = true
            goal.unit = number.unit
            goal.numberStart = number.start
            goal.numberTarget = number.target
            goal.startIsUnsaid = isUnsaid && plan.legs.isEmpty
        }
        Store.context.insert(goal)
        for (order, value) in plan.legs.enumerated() {
            let leg = Leg(value, order: order)
            Store.context.insert(leg)
            leg.goal = goal
        }
        goal.health = health
        return goal
    }
}
