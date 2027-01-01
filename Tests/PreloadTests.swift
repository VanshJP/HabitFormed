import Foundation
import SwiftData
import Testing
@testable import Habit_Formed

/// Every test that writes, one at a time, in the app's own stores, which are in
/// memory while testing.
@MainActor @Suite(.serialized) struct StoredTests {}

enum Stores {
    @MainActor static func clear() {
        for goal in Store.goals() { Store.context.delete(goal) }
        for habit in HabitStore.habits() { HabitStore.context.delete(habit) }
        try? Store.context.save()
        try? HabitStore.context.save()
    }

    @MainActor @discardableResult
    static func habit(_ title: String, _ frequency: HabitFrequency = .daily, _ perWeek: Int = 7, source: HealthKitSource = .none) -> Habit {
        let habit = Habit(title: title, frequency: frequency, weeklyTarget: perWeek, source: source, sortOrder: HabitStore.habits().count)
        HabitStore.context.insert(habit)
        try? HabitStore.context.save()
        return habit
    }
}

extension StoredTests {
    /// The sheet for 2027: one habit on Today, and the rest on the goals page.
    @MainActor @Suite(.serialized) struct PreloadTests {
        init() { Stores.clear() }

        private let today = Preload.day(1, 1)
        private func faces() -> [GoalFace] { Store.goals().map { GoalFace($0.climb) } }

        @Test func flossingIsAHabitAndTheRestAreGoals() throws {
            Preload.fill()
            #expect(Store.goals().map(\.title) == Preload.sheet.map(\.title) && Store.goals().count == 23)
            let floss = try #require(HabitStore.habits().first)
            #expect(HabitStore.habits().map(\.title) == ["Floss", "Cardio", "Strength training"] && floss.frequency == .weekly && floss.weeklyTarget == 2)
            for (habit, base) in zip(HabitStore.habits().dropFirst(), [WorkoutRule.Base.cardio, .strength]) {
                #expect(habit.frequency == .weekly && habit.weeklyTarget == 3 && habit.workouts == WorkoutRule(base))
            }
            Preload.fill()
            #expect(Store.goals().count == 23 && HabitStore.habits().count == 3, "and none is added again")
        }

        @Test func habitsThatAreThereStay() {
            Stores.habit("Floss my teeth")
            Stores.habit("Read")
            Preload.fill()
            #expect(HabitStore.habits().map(\.title) == ["Floss my teeth", "Read", "Cardio", "Strength training"])
            #expect(HabitStore.habits().prefix(2).allSatisfy { $0.trackKind == .manual })
        }

        /// Workouts log what was there already, and there is not a second of it.
        @Test func aHabitOfWorkingOutIsLinked() {
            for title in ["Gym", "Run", "Workout"] { Stores.habit(title, .weekly, 3) }
            let steps = Stores.habit("Exercise", source: .exerciseMinutes)
            Preload.fill()
            #expect(HabitStore.habits().map(\.title) == ["Gym", "Run", "Workout", "Exercise", "Floss", "Cardio"], "the gym is strength training")
            #expect(HabitStore.habits().map { $0.workouts?.raw ?? "" } == ["strength", "+37", "any", "", "", "cardio"] && steps.trackKind == .health)
        }

        @Test func aGoalThatIsThereStays() throws {
            let plan = try #require(Guide.goal("Get down to 15% body fat"))
            Goal.add(plan, startsOn: today, place: 0)
            Preload.fill()
            #expect(Store.goals().filter { $0.unit == "%" }.map(\.title) == ["Get down to 15% body fat"] && Store.goals().count == 23)
        }

        /// What Health keeps by itself is read and never pressed, and is no goal to
        /// count.
        @Test func whereEachOfThemGoes() {
            Preload.fill()
            let faces = faces()
            #expect(faces.filter { $0.shelf == .health }.map(\.title) == ["VO2 max", "Sleep", "Steps"])
            #expect(faces.filter { $0.shelf == .health }.allSatisfy { $0.act == .none && $0.now.isEmpty })
            #expect(faces.filter { $0.shelf == .progress }.map(\.title) == ["Bench", "Caffeine", "Piano", "Books", "Guitar", "Users", "Sharp score", "Body fat", "Restaurants"])
            #expect(faces.filter { $0.shelf == .once }.count == 11)
        }

        /// Nobody said where these stand, so nothing is said of it until it is known.
        @Test func noNumberIsMadeUp() {
            Preload.fill()
            let numbers = Store.goals().filter(\.climb.isOnlyNumber)
            #expect(numbers.count == 7)
            for goal in numbers {
                let climb = goal.climb
                #expect(climb.isUnsaid && climb.toGo.isEmpty && climb.reach == 0 && GoalFace(climb).line.hasPrefix("Goal "), "\(goal.title)")
                #expect(goal.health == Guide.health(in: goal.title, unit: goal.unit), "its switch can be turned off and on: \(goal.title)")
            }
            #expect(Set(numbers.compactMap(\.health)) == [.vo2, .sleep, .steps, .fat])
        }

        @Test func theFirstNumberIsWhereItStarts() throws {
            Preload.fill()
            func goal(_ unit: String) throws -> Goal { try #require(Store.goals().first { $0.hasNumber && $0.unit == unit && $0.climb.isOnlyNumber }) }
            let fat = try goal("%"), bench = try goal("lb"), steps = try goal("steps"), vo2 = try goal(Climb.Number.vo2)
            fat.record(19, at: today.addingTimeInterval(-86_400 * 40))
            fat.record(17, at: today)
            #expect(GoalFace(fat.climb).share == 0.5 && GoalFace(fat.climb).line == "17%, goal 15%")
            bench.record(185, at: today)
            #expect(GoalFace(bench.climb).share == 0 && GoalFace(bench.climb).line == "185 lb, goal 225 lb")
            // What is counted from nothing has come this far already.
            steps.record(1_500_000, at: today, healthID: HealthReadings.totalID)
            #expect(steps.climb.reach == 0.5 && GoalFace(steps.climb).now == "1.5M")
            vo2.record(43.6, at: today, healthID: UUID())
            #expect(GoalFace(vo2.climb).now == "43.6" && GoalFace(vo2.climb).aim == "goal 50")
            // There already, whichever side it was supposed to start.
            fat.record(14.5, at: today)
            #expect(fat.summitedAt != nil && GoalFace(fat.climb).act == .none)
        }

        /// Seven hours on the first night is not a year of them.
        @Test func anAverageIsOnlyThereAtTheEnd() throws {
            Preload.fill()
            let sleep = try #require(Store.goals().first { $0.unit == Climb.Number.average })
            sleep.summitOn = Calendar.current.date(byAdding: .day, value: 30, to: .now)!
            sleep.record(7.4)
            #expect(sleep.summitedAt == nil && GoalFace(sleep.climb).now == "7.4 h")
            sleep.summitOn = Calendar.current.date(byAdding: .day, value: -1, to: .now)!
            sleep.settle()
            #expect(sleep.summitedAt != nil)
        }

        // MARK: - What a tile does

        private func face(_ title: String) throws -> GoalFace { try #require(faces().first { $0.title == title }) }

        @Test func oneTimeIsPressedOnceAndBack() throws {
            Preload.fill()
            let show = try face("Go to a comedy show")
            guard case .once(let leg) = show.act else { return #expect(Bool(false), "it is done once") }
            #expect(show.line.isEmpty && !show.isDone)
            #expect(try face("Keep a plant alive").line.hasPrefix("Dec 31"))
            #expect(Logbook.check(show.id, leg) != nil)
            #expect(try face("Go to a comedy show").isDone)
            Logbook.uncheck(show.id, leg: leg.id)
            #expect(try !face("Go to a comedy show").isDone)
        }

        @Test func aCountGoesUpByOne() throws {
            Preload.fill()
            guard case .add(let leg) = try face("Books").act else { return #expect(Bool(false), "it is one more") }
            let id = try face("Books").id
            let receipts = (0..<3).compactMap { _ in Logbook.check(id, leg) }
            #expect(try face("Books").line == "3 of 20" && face("Books").share > 0.1)
            Logbook.undo(receipts[2].id)
            #expect(try face("Books").line == "2 of 20")
        }

        @Test func aDayWithoutIsCheckedOffOnceADay() throws {
            Preload.fill()
            guard case .today(let leg, false) = try face("Caffeine").act else { return #expect(Bool(false), "today is still to come") }
            #expect(Logbook.check(try face("Caffeine").id, leg) != nil)
            #expect(try face("Caffeine").act == .today(leg, isDone: true) && face("Caffeine").line == "1 of 30 days")
        }
    }
}
