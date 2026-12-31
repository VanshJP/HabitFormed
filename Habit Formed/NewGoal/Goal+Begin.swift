import Foundation
import SwiftData

extension Goal {
    /// Begins a goal, after the others. `reading` is where its number has come to
    /// already, and `health` where it is read from.
    @discardableResult
    static func begin(_ plan: Plan, startsOn: Date, among goals: [Goal], partOf: UUID? = nil, at reading: Double? = nil, health: HealthNumber? = nil) -> Goal {
        let goal = Goal(title: plan.title, name: plan.name, startsOn: startsOn, summitOn: plan.summitOn)
        goal.isUndated = !plan.saysDay
        goal.place = (goals.map(\.place).max() ?? -1) + 1
        if let number = plan.number {
            goal.hasNumber = true
            goal.unit = number.unit
            goal.numberStart = number.start
            goal.numberTarget = number.target
        }
        Store.context.insert(goal)
        for (order, value) in plan.legs.enumerated() {
            let leg = Leg(value, order: order)
            Store.context.insert(leg)
            leg.goal = goal
        }
        goal.partOf = partOf
        goal.health = health
        if let reading { goal.record(reading) }
        Store.didChange()
        return goal
    }
}
