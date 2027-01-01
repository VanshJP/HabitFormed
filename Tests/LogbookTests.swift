import Foundation
import SwiftData
import Testing
@testable import Habit_Formed

extension StoredTests {
    /// What is written can be taken back, and only that.
    @MainActor @Suite(.serialized) struct LogbookTests {
        init() { Stores.clear() }

        private let today = Calendar.current.startOfDay(for: .now)
        private var yesterday: Date { today.previousDayStart }

        private func goal(_ legs: [Climb.Leg], number: Climb.Number? = nil) throws -> Goal {
            let isInMemory = Store.container.configurations.allSatisfy { $0.isStoredInMemoryOnly } && HabitStore.container.configurations.allSatisfy { $0.isStoredInMemoryOnly }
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

        // MARK: - Habits

        /// What the rules alone hear, and write.
        private func say(_ words: String) -> (receipt: Receipt?, heard: Heard) {
            let heard = HeardParser(Voice.climbs()).read(words)
            return (Logbook.apply(heard.entries), heard)
        }

        @Test func aHabitIsLoggedBySayingIt() throws {
            let floss = Stores.habit("Floss", .weekly, 2), lift = Stores.habit("Lift", .weekly, 3), read = Stores.habit("Read")
            let receipt = try #require(say("I flossed and lifted").receipt)
            #expect(floss.isCompletedToday && lift.isCompletedToday && !read.isCompletedToday)
            #expect(receipt.words == "Floss, Lift" && receipt.changes[0].left == "1 of 2 this week")
            #expect(Logbook.undo(receipt.id))
            #expect(!floss.isCompletedToday && !lift.isCompletedToday)
            #expect(!Logbook.undo(receipt.id))
        }

        /// A yes belongs to the sentence it was asked about.
        @Test func oneUndoForAWholeSentence() throws {
            let floss = Stores.habit("Floss", .weekly, 2), read = Stores.habit("Read")
            let first = try #require(say("I flossed").receipt)
            let both = try #require(Logbook.apply(HeardParser(Voice.climbs()).read("I read").entries, joining: first.id))
            #expect(both.id == first.id && both.words == "Floss, Read" && floss.isCompletedToday && read.isCompletedToday)
            #expect(Logbook.undo(both.id))
            #expect(!floss.isCompletedToday && !read.isCompletedToday)
            let later = try #require(Logbook.apply(HeardParser(Voice.climbs()).read("I read").entries, joining: first.id))
            #expect(later.id != first.id && later.words == "Read", "what was taken back stays so")
        }

        /// The rows of a day's report are what it counts.
        @Test func aReportHasWhatTheDayAskedFor() {
            _ = Stores.habit("Floss", .weekly, 2)
            let read = Stores.habit("Read")
            _ = Stores.habit("Walk")
            _ = read.log(on: today, in: HabitStore.context)
            let report = DailyReportBuilder.build(habits: HabitStore.habits(), day: today, options: ReportOptions(), name: "", health: DayHealthMetrics())
            #expect(Set(report.items.map(\.title)) == ["Read", "Walk"] && report.verdict == "1 of 2 done")
        }

        /// The widget has a weekly habit until its week is done, and it makes no day unfinished.
        @Test func theWidgetHasWhatCanStillBeLogged() {
            let floss = Stores.habit("Floss", .weekly, 1), read = Stores.habit("Read")
            func page() -> WidgetSnapshot.Page { WidgetSync.makeSnapshot(habits: HabitStore.habits(), today: today).today }
            #expect(page().items.map(\.title) == ["Read", "Floss"] && page().expected == 1)
            _ = read.log(on: today, in: HabitStore.context)
            #expect(page().isPerfect && page().items.contains { $0.title == "Floss" && !$0.isDone })
            _ = floss.log(on: today, in: HabitStore.context)
            #expect(page().items.allSatisfy { $0.isDone })
        }

        /// A quick second press lands on what was there for it.
        @Test func whatIsLoggedStaysWhereItIsInTheWidget() {
            let habits = ["A", "B", "C", "D"].map { Stores.habit($0) }
            func three() -> [String] { WidgetSync.makeSnapshot(habits: HabitStore.habits(), today: today).today.three.map(\.title) }
            for habit in habits.prefix(2) {
                _ = habit.log(on: today, in: HabitStore.context)
                #expect(three() == ["A", "B", "C"])
            }
            _ = habits[2].log(on: today, in: HabitStore.context)
            #expect(three() == ["D"])
            _ = habits[3].log(on: today, in: HabitStore.context)
            #expect(three() == ["D"])
        }

        @Test func forAnotherDay() throws {
            let floss = Stores.habit("Floss", .weekly, 2)
            let receipt = try #require(say("flossed yesterday").receipt)
            #expect(floss.isCompleted(on: yesterday) && !floss.isCompletedToday && receipt.words == "Yesterday: Floss")
        }

        /// A habit holds one log a day, so saying it again writes nothing.
        @Test func onceADay() {
            let read = Stores.habit("Read")
            let (first, heard) = say("I read")
            #expect(first != nil && heard.entries.allSatisfy(Logbook.isLogged))
            #expect(say("I read").receipt == nil && read.completions?.count == 1)
        }

        /// One slid by hand since is not the one that was said.
        @Test func undoLeavesWhatWasDoneByHandSince() throws {
            let read = Stores.habit("Read")
            let receipt = try #require(say("I read").receipt)
            read.removeLog(on: today, in: HabitStore.context)
            read.log(on: today, at: .now.addingTimeInterval(5), in: HabitStore.context)
            Logbook.undo(receipt.id)
            #expect(read.isCompletedToday)
        }

        @Test func takeBackTheLastThing() {
            let floss = Stores.habit("Floss"), read = Stores.habit("Read")
            #expect(say("flossed").receipt != nil && say("I read").receipt != nil)
            #expect(Logbook.takeBack(floss.id) != nil)
            #expect(!floss.isCompletedToday && read.isCompletedToday)
            #expect(Logbook.takeBack() != nil && !read.isCompletedToday)
            #expect(Logbook.takeBack() == nil)
            // Slid, and not said.
            floss.log(on: today, in: HabitStore.context)
            #expect(Logbook.takeBack(floss.id) != nil && !floss.isCompletedToday)
        }

        /// Reading tonight is the habit. Finishing a book is the goal.
        @Test func aHabitAndAGoalOfTheSameName() throws {
            Preload.fill()
            let read = Stores.habit("Read"), books = try #require(Store.goals().first { $0.title == "Read 20 books" })
            #expect(say("I read tonight").receipt != nil)
            #expect(read.isCompletedToday && books.climb.steps.isEmpty)
            #expect(say("finished a book").receipt != nil)
            #expect(books.climb.numberNow == 1 && read.completions?.count == 1)
        }

        @Test func goalsAreSaidToo() throws {
            Preload.fill()
            func goal(_ title: String) throws -> Climb { try #require(Store.goals().first { $0.title == title }).climb }
            #expect(say("benched 190").receipt != nil)
            #expect(try goal("Bench 225 lb").numberNow == 190)
            #expect(say("went to a comedy show").receipt != nil)
            #expect(try goal("Go to a comedy show").isSummited)
            #expect(say("flossed and tried a new restaurant").receipt?.changes.count == 2)
        }

        /// Apple Health logs these, and nobody has to.
        @Test func whatHealthKeepsIsNotSaid() {
            Preload.fill()
            Stores.habit("10k steps", source: .steps)
            let titles = Voice.climbs().map(\.title)
            #expect(titles.contains("Floss") && !titles.contains("10k steps"))
        }

        // MARK: - Goals

        /// Press the step, set the weight, press again: the weight stays.
        @Test func aSecondTapTakesOnlyItsOwnStep() throws {
            let goal = try goal([walk], number: .init(unit: "lb", start: 188, target: 170))
            #expect(log(goal, .step(legID: walk.id, count: 1, amount: nil)) != nil)
            #expect(log(goal, .reading(181)) != nil)
            Logbook.uncheck(goal.id, leg: walk.id)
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
            Logbook.uncheck(goal.id, leg: walk.id)
            #expect(goal.climb.steps.count == 2)
            #expect(Logbook.takeBack(goal.id) != nil)
            #expect(goal.climb.steps.isEmpty)
        }

        /// What went on another day says which, or it would look as if it had not
        /// been written.
        @Test func theNoteNamesAnotherDay() throws {
            let goal = try goal([walk], number: .init(unit: "lb", start: 188, target: 170))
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
    }
}
