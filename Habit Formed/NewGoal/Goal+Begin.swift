import Foundation
import SwiftData

extension Goal {
    /// Begins a goal, after the others.
    @discardableResult
    static func begin(_ plan: Plan, startsOn: Date, among goals: [Goal]) -> Goal {
        let goal = Goal(title: plan.title, name: plan.name, startsOn: startsOn, summitOn: plan.summitOn)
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
        Store.didChange()
        return goal
    }
}
