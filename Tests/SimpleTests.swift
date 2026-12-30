import Foundation
import SwiftData
import Testing
@testable import Habit_Formed

/// A goal as it was made before, with steps of the app's own, can be made as
/// one is now. What was done is kept.
@MainActor @Suite(.serialized) struct SimpleTests {
    private let today = Calendar.current.startOfDay(for: .now)

    private func goal(_ title: String, number: Climb.Number? = nil, _ legs: [Climb.Leg]) -> Goal {
        let goal = Goal(title: title, name: title, startsOn: today.addingTimeInterval(-30 * 86_400), summitOn: today.addingTimeInterval(200 * 86_400))
        Store.context.insert(goal)
        if let number { (goal.hasNumber, goal.unit, goal.numberStart, goal.numberTarget) = (true, number.unit, number.start, number.target) }
        goal.setTrail(legs)
        return goal
    }

    private func simplify(_ goal: Goal) -> Climb {
        goal.setTrail(goal.climb.simplified)
        return goal.climb
    }

    @Test func aNumberKeepsOnlyItsNumber() {
        let post = Climb.Leg(title: "Post where your users are", times: 24, perWeek: 3, gate: 10_000)
        let goal = goal("Get 10,000 users", number: .init(unit: "users", start: 0, target: 10_000), [.init(title: "Ask one person", times: 10, perWeek: 5, gate: 10), post])
        goal.record(340)
        goal.check(post.id, on: today)
        #expect(goal.climb.hasPlan)
        let climb = simplify(goal)
        #expect(climb.legs.isEmpty && !climb.hasPlan && climb.isGivenByHand && !climb.isSummited)
        #expect(climb.numberNow == 340 && climb.steps.count == 1 && climb.altitude == 0.034)
        #expect([climb].board(on: .now).groups.map { [$0.number != nil, $0.keys.isEmpty] } == [[true, true]])
    }

    @Test func aCountKeepsWhatItCounts() {
        let books = goal("Read 24 books", number: .init(unit: "books", start: 0, target: 24), [
            .init(title: "Pick your first book"), .init(title: "Finish a book", times: 24, perWeek: 1, gate: 24, adds: 1, everyDays: 14),
        ])
        #expect(simplify(books).legs.map(\.title) == ["Finish a book"])
        // Money moved $100 at a time is what the app made up. It stays saved.
        let move = Climb.Leg(title: "Move $100 to savings", times: 50, perWeek: 1, gate: 5_000, adds: 100)
        let savings = goal("Save $5,000", number: .init(unit: "$", start: 0, target: 5_000), [move])
        savings.check(move.id, on: today)
        let saved = simplify(savings)
        #expect(saved.legs.isEmpty && saved.numberNow == 100 && saved.isGivenByHand)
    }

    @Test func theThingItselfAndAHabitStay() {
        let race = simplify(goal("Run a half marathon", [.init(title: "Run 2 miles", times: 12, perWeek: 3), .init(title: "Run the half marathon")]))
        #expect(race.legs.map(\.title) == ["Run a half marathon"] && race.legs[0].isOnce && race.canHaveParts)
        let first = Climb.Leg(title: "Meditate for 5 minutes", times: 1, perWeek: 7)
        let sit = goal("Meditate every day", [first, .init(title: "Meditate for 10 minutes", times: 60, perWeek: 7)])
        sit.check(first.id, on: today)
        let habit = simplify(sit)
        #expect(habit.legs.map(\.title) == ["Meditate for 10 minutes"] && habit.legs[0].goesOn && habit.steps.count == 1 && !habit.isSummited)
    }

    /// New words are read again.
    @Test func otherWordsAreReadAgain() {
        let users = goal("Get 10,000 users", number: .init(unit: "users", start: 0, target: 10_000), [])
        users.rename("Get 20,000 users")
        #expect(users.climb.number?.target == 20_000 && users.title == "Get 20,000 users")
        let weight = goal("Lose 20 pounds", number: .init(unit: "lb", start: 192, target: 172), [])
        weight.rename("Lose 25 pounds")
        #expect(weight.climb.number == .init(unit: "lb", start: 192, target: 167))
        // Its number is still there when the words no longer say one.
        weight.rename("Feel good in May")
        #expect(weight.climb.number?.target == 167 && weight.title == "Feel good in May")

        let lift = goal("Lift", [.init(title: "Lift", times: 0, perWeek: 2)])
        lift.rename("Lift for 45 minutes")
        #expect(lift.climb.legs.map(\.title) == ["Lift for 45 minutes"] && lift.climb.legs[0].perWeek == 2)
        lift.rename("Lift for 45 minutes 3 times a week")
        #expect(lift.climb.legs.map(\.perWeek) == [3] && lift.title == "Lift for 45 minutes")
    }

    /// Reached by its number, and not once that is taken back.
    @Test func undoComesBackDown() throws {
        let users = goal("Get 100 users", number: .init(unit: "users", start: 0, target: 100), [])
        let entry = Heard.Entry(goalID: users.id, what: .reading(120), words: "", day: today)
        let receipt = try #require(Logbook.apply([entry]))
        #expect(users.climb.isSummited)
        #expect(Logbook.undo(receipt.id) && !users.climb.isSummited && users.climb.numberNow == 0)
    }

    /// A goal deleted leaves what was for it standing by itself.
    @Test func partsStandByThemselves() {
        let weight = goal("Lose 20 pounds", number: .init(unit: "lb", start: 192, target: 172), []), lift = goal("Lift", [.init(title: "Lift", times: 0, perWeek: 2)])
        lift.partOf = weight.id
        #expect([weight.climb, lift.climb].board(on: .now).groups.count == 1)
        #expect([lift.climb].board(on: .now).groups.map(\.id) == [lift.id])
    }
}
