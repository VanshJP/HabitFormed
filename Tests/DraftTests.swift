import Foundation
import Testing
@testable import Habit_Formed

/// A new goal as it is typed, and what is picked over the words.
@MainActor @Suite struct DraftTests {
    private func draft(_ text: String, among wholes: [Climb] = []) -> GoalDraft {
        let draft = GoalDraft()
        draft.text = text
        draft.look(among: wholes)
        return draft
    }

    private var later: Date { Calendar.current.date(byAdding: .month, value: 5, to: Calendar.current.startOfDay(for: .now))! }

    private func number(_ title: String, _ unit: String, _ start: Double, _ target: Double) -> Climb {
        Climb(title: title, name: title, startsOn: .now, summitOn: later, number: .init(unit: unit, start: start, target: target), legs: [])
    }

    @Test func nothingIsMadeOfALetter() { #expect(draft("Ru").plan == nil && draft("").plan == nil) }

    @Test func whatIsPickedStaysAsTheWordsGoOn() {
        let draft = draft("Learn Spanish")
        draft.pick(perWeek: 4)
        #expect(draft.step?.perWeek == 4)
        draft.text = "Learn Spanish and French"
        draft.look()
        #expect(draft.step?.perWeek == 4 && draft.step?.title == "Learn Spanish and French")
        // Said in words, it is what the words say.
        draft.text = "Learn Spanish twice a week"
        draft.look()
        #expect(draft.step?.perWeek == 2 && draft.step?.title == "Learn Spanish")
    }

    /// Other words are another goal, with nothing left on it from the last.
    @Test func aPickIsNotKeptForAnotherGoal() {
        let draft = draft("Learn Spanish")
        draft.pick(perWeek: 4)
        draft.text = "Get 10,000 users on my app"
        draft.look()
        #expect(draft.step == nil && draft.plan?.number?.target == 10_000)
        draft.pick(day: later)
        draft.text = "Meditate every day"
        draft.look()
        #expect(draft.step?.goesOn == true)
        draft.text = "Learn Spanish"
        draft.look()
        draft.pick(perWeek: 4)
        draft.text = ""
        draft.look()
        draft.text = "Learn French"
        draft.look()
        #expect(draft.step?.perWeek != 4)
    }

    @Test func aDayPickedIsItsDay() {
        let draft = draft("Get 10,000 users on my app")
        draft.pick(day: later)
        #expect(draft.plan?.summitOn == later && draft.plan(at: 0)?.plan.summitOn == later)
    }

    /// Users begin at none, and where they are now is the first number given.
    @Test func usersHaveComeThisFar() throws {
        let draft = draft("Get 10,000 users on my app"), begun = try #require(draft.plan(at: 340)), none = try #require(draft.plan(at: 0))
        #expect(begun.plan.number == .init(unit: "users", start: 0, target: 10_000) && begun.reading == 340)
        #expect(none.reading == nil && begun.plan.legs.isEmpty)
    }

    /// A loss is counted from where you are, so that is where it starts.
    @Test func aLossStartsWhereYouAre() throws {
        let begun = try #require(draft("Lose 20 pounds").plan(at: 192))
        #expect(begun.plan.number == .init(unit: "lb", start: 192, target: 172) && begun.reading == nil && begun.plan.legs.isEmpty)
    }

    /// What is shown as it is typed is the number that was typed.
    @Test(arguments: [("Lose 20 pounds", 20.0), ("Weigh 170 lb", 170), ("Get 10,000 users on my app", 10_000), ("Gain 10 lbs", 10), ("15% body fat", 15), ("Save $5,000", 5_000)])
    func theNumberShownIsTheirs(_ text: String, _ shown: Double) { #expect(draft(text).aim == shown) }

    @Test func aSupposedNumberIsNotShown() { #expect(draft("lose weight").aim == nil && draft("Lift twice a week").aim == nil) }

    // MARK: - For another goal

    @Test func theGoalItIsForIsRead() {
        let weight = number("Lose 20 pounds", "lb", 192, 172), users = number("Get 10,000 users on my app", "users", 0, 10_000)
        let wholes = [weight, users]
        let lift = draft("Lift for 30 minutes twice a week for my weight", among: wholes)
        #expect(lift.partOf == weight.id)
        #expect(lift.step?.title == "Lift for 30 minutes" && lift.step?.perWeek == 2)
        #expect(draft("Create 5 TikToks a week for my app", among: wholes).partOf == users.id)
        // "For 30 minutes" is no goal of theirs.
        #expect(draft("Lift for 30 minutes", among: wholes).partOf == nil)
        #expect(draft("Cook for my family", among: wholes).partOf == nil)
    }

    @Test func theGoalPickedWins() {
        let weight = number("Lose 20 pounds", "lb", 192, 172), users = number("Get 10,000 users on my app", "users", 0, 10_000)
        let draft = draft("Lift for my weight", among: [weight, users])
        draft.partOf = users.id
        draft.look(among: [weight, users])
        #expect(draft.partOf == users.id)
        draft.partOf = nil
        draft.look(among: [weight, users])
        #expect(draft.partOf == nil)
    }
}
