import Foundation
import SwiftData
import Testing
@testable import Habit_Formed

/// What is written can be taken back, and only that.
@MainActor @Suite(.serialized) struct LogbookTests {
    private let today = Calendar.current.startOfDay(for: .now)

    /// A goal in the app's own store, which is in memory while testing.
    private func goal(_ legs: [Climb.Leg], number: Climb.Number? = nil) throws -> Goal {
        let isInMemory = Store.container.configurations.allSatisfy { $0.isStoredInMemoryOnly }
        try #require(isInMemory)
        let goal = Goal(title: "Weigh 170 lb", name: "170 lb", startsOn: today.addingTimeInterval(-10 * 86_400), summitOn: today.addingTimeInterval(200 * 86_400))
        Store.context.insert(goal)
        if let number { (goal.hasNumber, goal.unit, goal.numberStart, goal.numberTarget) = (true, number.unit, number.start, number.target) }
        for (i, value) in legs.enumerated() {
            let leg = Leg(value, order: i)
            Store.context.insert(leg)
            leg.goal = goal
        }
        return goal
    }

    private func log(_ goal: Goal, _ what: Heard.What) -> Receipt? { Logbook.apply([.init(goalID: goal.id, what: what, words: "", day: today)]) }

    private let walk = Climb.Leg(title: "Walk for 30 minutes", times: 60, perWeek: 5, gate: 170)
    private let shoes = Climb.Leg(title: "Buy shoes")

    /// Check the step, set the weight, tap the step again: the weight stays.
    @Test func aSecondTapTakesOnlyItsOwnStep() throws {
        let goal = try goal([walk], number: .init(unit: "lb", start: 188, target: 170))
        #expect(log(goal, .step(legID: walk.id, count: 1, amount: nil)) != nil)
        #expect(log(goal, .reading(181)) != nil)
        #expect(Logbook.uncheck(goal.id, leg: walk.id))
        #expect(goal.climb.steps.isEmpty)
        #expect(goal.climb.numberNow == 181)
        // Undo goes on to what is still there, not to the step again.
        #expect(Logbook.takeBack(goal.id)?.changes.first?.written?.value == 181)
        #expect(goal.climb.readings.isEmpty)
        #expect(Logbook.takeBack(goal.id) == nil)
    }

    @Test func oneOfThreeSaid() throws {
        let goal = try goal([walk])
        #expect(log(goal, .step(legID: walk.id, count: 3, amount: nil)) != nil)
        #expect(Logbook.uncheck(goal.id, leg: walk.id))
        #expect(goal.climb.steps.count == 2)
        #expect(Logbook.takeBack(goal.id) != nil)
        #expect(goal.climb.steps.isEmpty)
    }

    /// A day's key speaks for steps that come round, never for a one-off.
    @Test func aKeyLeavesTheOneOffAlone() throws {
        let old = Climb.Leg(title: "Run 2 miles", times: 9, perWeek: 3)
        let goal = try goal([shoes, old, walk])
        #expect(log(goal, .step(legID: old.id, count: 1, amount: nil)) != nil)
        #expect(log(goal, .step(legID: shoes.id, count: 1, amount: nil)) != nil)
        #expect(Logbook.uncheck(goal.id, leg: walk.id))
        #expect(goal.climb.steps.map(\.legID) == [shoes.id])
        #expect(!Logbook.uncheck(goal.id, leg: walk.id))
    }

    /// Apple Health does not put back what Undo took.
    @Test func healthLeavesAnUndoneDayAlone() throws {
        let goal = try goal([walk])
        let receipt = try #require(log(goal, .step(legID: walk.id, count: 1, amount: nil)))
        #expect(Logbook.undo(receipt.id))
        #expect(TakenBack.all.contains(TakenBack.mark(goal.id, .now)))
    }

    /// A number turned on one goal is never set on another.
    @Test func aTurnedNumberStaysWithItsGoal() throws {
        let home = HomeModel()
        let number = Climb.Number(unit: "lb", start: 188, target: 170)
        let mine = try goal([walk], number: number), other = try goal([walk], number: number)
        func ask(_ goal: Goal) throws -> Ask {
            let row = [goal.climb].rows(on: .now, giving: goal.id).first(where: \.isNumber)
            return try #require(row)
        }
        home.turn(try ask(mine), to: 181)
        #expect(home.draft(for: try ask(mine)) == 181)
        #expect(home.draft(for: try ask(other)) == nil)
        home.set(try ask(other))
        #expect(other.climb.readings.isEmpty)
        home.leave()
        #expect(home.draft(for: try ask(mine)) == nil)
    }
}
