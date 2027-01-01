import Foundation
import SwiftData
import Testing
@testable import Habit_Formed

extension StoredTests {
    /// New goals as they are typed, and what is made of them.
    @MainActor @Suite(.serialized) struct DraftTests {
        init() { Stores.clear() }

        @Test func nothingIsMadeOfALetter() { #expect(GoalDraft("Ru").plan == nil && GoalDraft("").plan == nil && !GoalDraft("").isReady) }

        /// What comes round every week belongs on Today. Everything else is a goal.
        @Test(arguments: [("Floss 2 times a week", true), ("Meditate every day", true), ("Lift twice a week", true), ("Quit sugar", true),
                          ("Read 20 books", false), ("Go to a comedy show", false), ("Bench 225 lb", false), ("30 days without caffeine", false), ("Run a half marathon in May", false)])
        func whatIsAHabit(_ text: String, _ isHabit: Bool) { #expect(GoalDraft(text).isHabit == isHabit, "\(text)") }

        @Test(arguments: [("Floss 2 times a week", "Habit, 2 a week"), ("Meditate every day", "Habit, every day"), ("Read 20 books", "Goal, 20 times"), ("Go to a comedy show", "Goal, done once"),
                          ("225 lb bench", "Goal, you enter the number"), ("≥ 50 VO2 max", "Goal, read from Apple Health"), ("1 month without caffeine", "Goal, 30 times")])
        func whereItGoesIsSaid(_ text: String, _ fact: String) { #expect(GoalDraft(text).fact == fact, "\(text)") }

        /// A loss is counted from where you are, so that is asked.
        @Test func aLossStartsWhereYouAre() throws {
            let draft = GoalDraft("Lose 20 pounds")
            #expect(draft.isFromNow && !draft.isReady)
            draft.now = "192"
            let begun = try #require(draft.begun)
            #expect(begun.plan.number == .init(unit: "lb", start: 192, target: 172) && begun.reading == 192)
            #expect(!GoalDraft("Weigh 170 lb").isFromNow && !GoalDraft("Read 20 books").isFromNow)
        }

        /// A weight is read from the scale, and a bar never is.
        @Test func whatHealthHasOfIt() {
            #expect(GoalDraft("Weigh 170 lb").health == .weight && GoalDraft("15% body fat").health == .fat)
            for text in ["Bench 225", "Get 10,000 users", "Lift twice a week", "Read 20 books"] { #expect(GoalDraft(text).health == nil, "\(text)") }
        }

        @Test func aListIsAddedTogether() throws {
            let words = Adding.add(["Read 12 books", "VO2 max of 50", "Lose 20 pounds", "", "Floss 2 times a week", "Meditate every day", "Bench 225 lb"].map { GoalDraft($0) })
            #expect(words == "Added 3 goals and 2 habits")
            let goals = Store.goals()
            #expect(goals.map(\.title) == ["Read 12 books", "VO2 max of 50", "Bench 225 lb"] && goals.map(\.place) == [0, 1, 2], "from where is still to be asked")
            #expect(goals.map(\.climb.isUnsaid) == [false, true, true] && goals.map(\.health) == [nil, .vo2, nil])
            let habits = HabitStore.habits()
            #expect(habits.map(\.title) == ["Floss", "Meditate"] && habits.map(\.frequency) == [.weekly, .daily] && habits[0].weeklyTarget == 2)
            #expect(Set(habits.map(\.colorHex)).count == 2)
        }

        @Test func aHabitThatIsThereIsNotMadeTwice() {
            Stores.habit("Floss", .weekly, 2)
            #expect(Adding.add([GoalDraft("Floss every day")]) == "Already there")
            #expect(HabitStore.habits().count == 1)
        }

        @Test func aNewNameIsReadAgain() throws {
            #expect(Adding.add([GoalDraft("Get 10,000 users")]) == "Get 10,000 users added")
            let goal = try #require(Store.goals().first)
            goal.rename("Get 20,000 users")
            #expect(goal.numberTarget == 20_000)
        }
    }
}
