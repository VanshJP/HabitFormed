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

    /// Given at Home, it is saved at once, once a day, and Undo takes it back.
    @Test func aWeightIsSavedAsItIsGiven() throws {
        let home = HomeModel()
        let goal = try goal([walk], number: .init(unit: "lb", start: 188, target: 170))
        func ask() throws -> Ask {
            let asks = [goal.climb].board(on: .now).rows.first?.asks ?? []
            return try #require(asks.first { $0.isNumber })
        }
        home.give(try ask(), 181)
        home.give(try ask(), 181.6)
        #expect(goal.climb.readings.map(\.value) == [181.6])
        #expect(try ask().isDone)
        #expect(home.undoes == "Weight 181 to 181.6")
        home.undo()
        #expect(goal.climb.numberNow == 181)
        #expect(home.undoes == nil)
    }

    /// A step checked off in a plan has its Undo too, and one taken back leaves
    /// none behind, or it would take back something else.
    @Test func aStepOfAPlanHasItsUndo() throws {
        let home = HomeModel()
        let goal = try goal([walk, shoes])
        home.check(shoes, of: goal.climb, isDone: false)
        #expect(home.undoes == "Buy shoes")
        #expect(goal.climb.steps.map(\.legID) == [shoes.id])
        home.check(shoes, of: goal.climb, isDone: true)
        #expect(home.undoes == nil)
        #expect(goal.climb.steps.isEmpty)
    }

    /// What went on another day says which, or it would look as if it had not
    /// been written.
    @Test func theNoteNamesAnotherDay() throws {
        let goal = try goal([walk], number: .init(unit: "lb", start: 188, target: 170))
        let yesterday = try #require(Calendar.current.date(byAdding: .day, value: -1, to: today))
        #expect(log(goal, .reading(181.8))?.words == "Weight 188 to 181.8")
        #expect(log(goal, .reading(181.8))?.words == "Weight 181.8")
        let step = Heard.What.step(legID: walk.id, count: 1, amount: nil)
        func entry(_ what: Heard.What) -> Heard.Entry { .init(goalID: goal.id, what: what, words: "", day: yesterday) }
        #expect(Logbook.apply([entry(.reading(182.4))])?.words == "Yesterday: Weight 182.4")
        #expect(Logbook.apply([entry(step), entry(.reading(182.2))])?.words == "Yesterday: Walk for 30 minutes, Weight")
        #expect(goal.climb.numberNow == 181.8)
    }

    /// Given over what the scale said, Undo has it as the scale said again.
    @Test func undoneItIsFromHealthAgain() throws {
        let goal = try goal([], number: .init(unit: "lb", start: 188, target: 170)), id = UUID()
        goal.record(181.4, at: today, healthID: id)
        let receipt = try #require(log(goal, .reading(180)))
        #expect(goal.climb.readings.map(\.value) == [180] && goal.climb.readings[0].healthID == nil)
        #expect(Logbook.undo(receipt.id))
        #expect(goal.climb.readings == [.init(at: today, value: 181.4, healthID: id)])
    }

    /// A weigh-in deleted in Health was a mistake, and so was reaching it.
    @Test func whatHealthDeletedGoes() throws {
        let goal = try goal([], number: .init(unit: "lb", start: 188, target: 170)), id = UUID()
        goal.record(181, at: today.addingTimeInterval(-86_400))
        goal.record(169.8, at: today, healthID: id)
        #expect(goal.summitedAt != nil)
        goal.forget([id])
        #expect(goal.summitedAt == nil && goal.climb.numberNow == 181)
    }

    /// Named for a bar, it is no longer read from what you weigh.
    @Test func aNewNameMayBeAnotherNumber() throws {
        let goal = try goal([], number: .init(unit: "lb", start: 188, target: 170))
        goal.health = .weight
        goal.rename("Weigh 165")
        #expect(goal.health == .weight && goal.numberTarget == 165)
        goal.rename("Bench 225")
        #expect(goal.health == nil)
    }

    // MARK: - Turned by hand

    private let lift = Climb.Leg(title: "Lift", times: 0, perWeek: 3)

    private func done(_ goal: Goal, _ leg: Climb.Leg) -> Double { goal.climb.dial(for: .step(leg), on: .now).value }

    /// Three at once are one act, and one Undo.
    @Test func turnedUpByThree() throws {
        let goal = try goal([lift])
        let receipt = try #require(Logbook.turn(goal.id, leg: lift.id, by: 3))
        #expect(done(goal, lift) == 3 && goal.climb.steps.allSatisfy { $0.day == today })
        #expect(receipt.words == "Lift, 3 times" && !receipt.isTakingBack)
        #expect(Logbook.takeBack() != nil)
        #expect(goal.climb.steps.isEmpty)
    }

    /// Down takes the last ones first, whatever day they are of, and Undo puts
    /// back the very same.
    @Test func turnedDownAndUndone() throws {
        let goal = try goal([lift])
        let start = try #require(Calendar.current.dateInterval(of: .weekOfYear, for: .now)?.start)
        for hour in 1...3 { goal.check(lift.id, on: start, at: start.addingTimeInterval(Double(hour) * 60), fromHealth: hour == 1) }
        let before = goal.climb.steps
        let receipt = try #require(Logbook.turn(goal.id, leg: lift.id, by: -2))
        #expect(goal.climb.steps == Array(before.prefix(1)))
        #expect(receipt.words == "Lift, twice" && receipt.isTakingBack)
        #expect(Logbook.takeBack()?.isTakingBack == true)
        #expect(goal.climb.steps == before && (goal.steps ?? []).count(where: \.fromHealth) == 1)
        // No further than there is.
        #expect(Logbook.turn(goal.id, leg: lift.id, by: -9)?.changes[0].gone?.count == 3)
        #expect(Logbook.turn(goal.id, leg: lift.id, by: -1) == nil)
    }

    /// Down and straight up again leaves every step on the day it was done.
    @Test func turnedDownAndUpAgain() throws {
        let goal = try goal([lift])
        let start = try #require(Calendar.current.dateInterval(of: .weekOfYear, for: .now)?.start)
        for hour in 1...3 { goal.check(lift.id, on: start, at: start.addingTimeInterval(Double(hour) * 60)) }
        let before = goal.climb.steps
        #expect(Logbook.turn(goal.id, leg: lift.id, by: -2) != nil)
        #expect(Logbook.turn(goal.id, leg: lift.id, by: 1) == nil)
        #expect(goal.climb.steps == Array(before.prefix(2)))
        // One more than there were is today's.
        #expect(Logbook.turn(goal.id, leg: lift.id, by: 2)?.changes[0].steps.count == 1)
        #expect(goal.climb.steps.count == 4 && Array(goal.climb.steps.prefix(3)) == before)
        #expect(goal.climb.steps.last?.day == today)
    }

    /// The same with the keys, one at a time.
    @Test func pressedDownTwiceAndUpTwice() throws {
        let goal = try goal([lift])
        let start = try #require(Calendar.current.dateInterval(of: .weekOfYear, for: .now)?.start)
        for hour in 1...3 { goal.check(lift.id, on: start, at: start.addingTimeInterval(Double(hour) * 60)) }
        let before = goal.climb.steps
        for by in [-1, -1, 1, 1] { _ = Logbook.turn(goal.id, leg: lift.id, by: by) }
        #expect(goal.climb.steps == before)
        for by in [-1, -1, 2] { _ = Logbook.turn(goal.id, leg: lift.id, by: by) }
        #expect(goal.climb.steps == before)
    }

    /// Nine books said and none of them steps: turned down, it is eight.
    @Test func aTotalThatWasGivenIsGivenAgain() throws {
        let book = Climb.Leg(title: "Finish a book", times: 24, perWeek: 1, gate: 24, adds: 1, everyDays: 14)
        let goal = try goal([book], number: .init(unit: "books", start: 0, target: 24))
        #expect(log(goal, .reading(9)) != nil)
        #expect(Logbook.turn(goal.id, leg: book.id, by: 1)?.words == "Finish a book")
        #expect(goal.climb.numberNow == 10)
        #expect(Logbook.turn(goal.id, leg: book.id, by: -1)?.isTakingBack == true)
        #expect(goal.climb.numberNow == 9)
        #expect(Logbook.turn(goal.id, leg: book.id, by: -1)?.isTakingBack == false)
        #expect(goal.climb.numberNow == 8)
        #expect(Logbook.takeBack() != nil)
        #expect(goal.climb.numberNow == 9)
        // Down past today's: its step goes too, and Undo brings all of it back.
        _ = Logbook.turn(goal.id, leg: book.id, by: 1)
        let steps = goal.climb.steps
        #expect(goal.climb.numberNow == 10 && steps.count == 1)
        #expect(Logbook.turn(goal.id, leg: book.id, by: -3)?.words == "Books 10 to 7")
        #expect(goal.climb.numberNow == 7 && goal.climb.steps.isEmpty)
        #expect(Logbook.takeBack() != nil)
        #expect(goal.climb.numberNow == 10 && goal.climb.steps == steps)
    }

    /// $1,200 was not twelve steps of $100, so it is never taken apart.
    @Test func anotherAmountIsNotTakenApart() throws {
        let save = Climb.Leg(title: "Move $100 to savings", times: 50, perWeek: 1, gate: 5_000, adds: 100)
        let goal = try goal([save], number: .init(unit: "$", start: 0, target: 5_000))
        #expect(log(goal, .step(legID: save.id, count: 1, amount: 1_200))?.words == "Saved $0 to $1,200")
        #expect(Logbook.turn(goal.id, leg: save.id, by: 1)?.words == "Move $100 to savings")
        #expect(Logbook.turn(goal.id, leg: save.id, by: -2) != nil)
        #expect(goal.climb.numberNow == 1_100 && goal.climb.steps.map(\.adds) == [1_200])
        #expect(Logbook.takeBack() != nil)
        #expect(goal.climb.numberNow == 1_300)
    }

    /// However many it was turned by, it is one act, and one Undo takes it back.
    @Test func aLongTurnIsTakenBackWhole() throws {
        let book = Climb.Leg(title: "Finish a book", times: 24, perWeek: 1, gate: 24, adds: 1, everyDays: 14)
        let read = try goal([book], number: .init(unit: "books", start: 0, target: 24))
        #expect(log(read, .reading(9)) != nil)
        #expect(read.climb.dial(for: .step(book), on: .now).room == 15)
        #expect(Logbook.turn(read.id, leg: book.id, by: 20) != nil)
        #expect(read.climb.numberNow == 29 && read.summitedAt != nil)
        #expect(Logbook.takeBack() != nil)
        #expect(read.climb.numberNow == 9 && read.summitedAt == nil)

        let short = Climb.Leg(title: "Run 2 miles", times: 4, perWeek: 3), long = Climb.Leg(title: "Run 4 miles", times: 6, perWeek: 3)
        let run = try goal([short, long])
        #expect(run.climb.dial(for: .step(short), on: .now).room == 4)
        #expect(Logbook.turn(run.id, leg: short.id, by: 7) != nil)
        #expect(run.climb.currentLeg?.id == long.id && run.climb.steps.count == 7)
        #expect(Logbook.takeBack() != nil)
        #expect(run.climb.steps.isEmpty)
    }

    /// A week has no most: a fourth time in it is a fourth time.
    @Test func aWeekHasNoEnd() throws {
        let goal = try goal([lift])
        #expect(goal.climb.dial(for: .step(lift), on: .now).room == nil)
        #expect(Logbook.turn(goal.id, leg: lift.id, by: 5) != nil)
        #expect(done(goal, lift) == 5)
    }

    /// "Take back the run" is never answered by putting one back.
    @Test func takingBackAGoalNeverAdds() throws {
        let goal = try goal([lift])
        #expect(Logbook.turn(goal.id, leg: lift.id, by: 2) != nil)
        #expect(Logbook.turn(goal.id, leg: lift.id, by: -1) != nil)
        #expect(Logbook.takeBack(goal.id)?.isTakingBack == false)
        #expect(goal.climb.steps.isEmpty)
    }
}
