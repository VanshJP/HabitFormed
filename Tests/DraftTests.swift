import Foundation
import Testing
@testable import Habit_Formed

@MainActor @Suite struct DraftTests {
    private func draft(_ text: String) -> GoalDraft {
        let draft = GoalDraft()
        draft.text = text
        draft.think()
        return draft
    }

    private var later: Date { Calendar.current.date(byAdding: .day, value: 12, to: .now)! }

    @Test func aCorrectedPlanIsStartedAsItIs() throws {
        let draft = draft("run a half marathon")
        let legs = try #require(draft.plan?.legs)
        draft.remove(legs[1])
        var first = legs[2]
        first.title = "Run around the lake"
        draft.change(first)
        let begun = try #require(draft.plan(from: later))
        #expect(begun.legs.count == legs.count - 1)
        #expect(begun.legs[1].title == "Run around the lake")
        draft.move(to: Calendar.current.date(byAdding: .month, value: 5, to: .now)!)
        #expect(draft.plan?.legs.count == legs.count - 1)
    }

    @Test func aStartIsAskedForOnlyWhenItCannotBeGuessed() throws {
        #expect(!draft("read 24 books").needsStart)
        let draft = draft("get to 170 lb")
        #expect(draft.needsStart)
        draft.begin(at: 182)
        #expect(!draft.needsStart)
        #expect(draft.plan?.number?.start == 182)
        #expect(draft.plan?.legs.compactMap(\.gate) == [179, 176, 173, 170])
        draft.askStart()
        #expect(draft.needsStart)
        draft.begin(at: 178)
        #expect(draft.plan?.legs.compactMap(\.gate).first == 176)
    }

    /// "Lose weight" says no number, so one is offered. The steps on the way
    /// spread out again when it is changed, and keep it whatever else is.
    @Test func anotherTargetMovesEveryCamp() throws {
        let draft = draft("lose weight")
        draft.begin(at: 190)
        #expect(draft.plan?.number?.target == 181)
        draft.aim(at: 170)
        #expect(draft.plan?.number?.target == 170)
        #expect(draft.plan?.legs.compactMap(\.gate) == [186, 181, 174, 170])
        draft.move(to: later.addingTimeInterval(200 * 86_400))
        draft.askStart()
        draft.begin(at: 186)
        #expect(draft.plan?.number == .init(unit: "lb", start: 186, target: 170))
        #expect(draft.plan?.legs.last?.gate == 170)
        draft.aim(at: 184)
        let near = draft.plan?.legs.compactMap(\.gate) ?? []
        #expect(near.last == 184 && near.allSatisfy { $0 < 186 } && Set(near).count == near.count)
    }

    @Test func takingOffTheLastCampKeepsTheGoal() throws {
        let draft = draft("get to 170 lb")
        draft.begin(at: 182)
        draft.remove(try #require(draft.plan?.legs.last))
        #expect(draft.plan?.legs.last?.gate == 170)
    }

    @Test func goingBackKeepsTheWords() {
        let draft = draft("save $5,000")
        #expect(draft.plan != nil)
        draft.rethink()
        #expect(draft.plan == nil)
        #expect(draft.text == "save $5,000")
    }

    @Test func correctingTheStartKeepsCorrections() throws {
        let draft = draft("get my app to 10,000 users")
        var leg = try #require(draft.plan?.legs.first { $0.gate != nil })
        leg.title = "Email five people"
        draft.change(leg)
        let count = draft.plan?.legs.count
        draft.askStart()
        draft.begin(at: 50)
        let plan = try #require(draft.plan)
        #expect(plan.number?.start == 50)
        #expect(plan.legs.count == count)
        #expect(plan.legs.contains { $0.title == "Email five people" })
        #expect(plan.legs.last?.gate == 10_000)
        #expect(draft.isCorrected)
    }

    @Test func movingTheDayOfACorrectedPlanDropsNothing() throws {
        let draft = draft("run a half marathon")
        for title in ["Stretch", "Swim", "Lift"] { draft.change(.init(title: title, times: 8, perWeek: 2)) }
        let titles = try #require(draft.plan?.legs.map(\.title))
        #expect(titles.last == "Run the half marathon")
        for days in [10, 60, 300] {
            draft.move(to: Calendar.current.date(byAdding: .day, value: days, to: .now)!)
            #expect(draft.plan?.legs.map(\.title) == titles)
            #expect(draft.plan?.legs.allSatisfy { $0.times >= 1 } == true)
        }
    }

    @Test func aDayMovedAwayAndBackLeavesACorrectedPlanAsItWas() throws {
        let draft = draft("run a half marathon")
        draft.change(.init(title: "Stretch", times: 8, perWeek: 2))
        func after(_ days: Int) -> Date { Calendar.current.date(byAdding: .day, value: days, to: .now)! }
        draft.move(to: after(300))
        let times = draft.plan?.legs.map(\.times)
        draft.move(to: after(10))
        #expect(draft.plan?.legs.map(\.times) != times)
        draft.move(to: after(300))
        #expect(draft.plan?.legs.map(\.times) == times)
    }
}
