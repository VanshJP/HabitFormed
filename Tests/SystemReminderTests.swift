import Foundation
import Testing
@testable import Habit_Formed

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    calendar.firstWeekday = 2
    return calendar
}()

/// Monday, January 4, 2027, plus some days, at an hour.
private func on(_ offset: Int, _ hour: Int = 0) -> Date {
    let monday = calendar.date(from: DateComponents(year: 2027, month: 1, day: 4, hour: hour))!
    return calendar.date(byAdding: .day, value: offset, to: monday)!
}

private func climb(_ title: String, perWeek: Int = 7, place: Int = 0, starts: Int = 0, number: Climb.Number? = nil, gate: Double? = nil) -> Climb {
    Climb(title: title, name: title, startsOn: on(starts), summitOn: on(200), place: place, number: number,
          legs: [.init(title: title, times: 100, perWeek: perWeek, gate: gate)])
}

private func week(_ climbs: [Climb], at now: Date, minute: Int = 480, sent: Bool = false) -> [ReminderPlan] {
    ReminderPlan.ahead(for: climbs, minute: minute, now: now, sentToday: sent, days: 7, calendar: calendar)
}

@Suite struct SystemReminderTests {
    @Test func todayBeforeTheTimeAndNotAfterIt() {
        let goals = [climb("Run 4 miles")]
        let early = week(goals, at: on(0, 7))
        #expect(early.count == 7)
        #expect(early.first?.fireDate == on(0, 8))
        let late = week(goals, at: on(0, 9))
        #expect(late.count == 6)
        #expect(late.first?.fireDate == on(1, 8))
    }

    @Test func oneStepIsItsTitleAndCanBeDone() {
        let plan = week([climb("Run 4 miles")], at: on(0, 7))[0]
        #expect(plan.title == "Run 4 miles")
        #expect(plan.body.isEmpty)
        #expect(plan.target != nil)
    }

    @Test func severalGoalsAreListedInOrder() {
        let goals = [climb("Learn 10 words", place: 2), climb("Run 4 miles"), climb("Read for 20 minutes", place: 1)]
        let plan = week(goals, at: on(0, 7))[0]
        #expect(plan.title == "Left this week")
        #expect(plan.body == "Run 4 miles, Read for 20 minutes, Learn 10 words")
        #expect(plan.target == nil)
    }

    /// How the week stands, and never which day to do it on.
    @Test func whatGoesOnSaysHowItsWeekStands() {
        var goal = climb("Lift", perWeek: 3)
        goal.legs[0].times = 0
        goal.steps = [.init(legID: goal.legs[0].id, day: on(0), at: on(0, 7))]
        let plan = week([goal], at: on(1, 7))[0]
        #expect((plan.title, plan.body) == ("Lift", "1 of 3 this week"))
    }

    @Test func restDaysAreSilent() {
        var goal = climb("Run", perWeek: 2)
        goal.steps = [0, 3].map { .init(legID: goal.legs[0].id, day: on($0), at: on($0, 7)) }
        // Both of the week's are done: nothing until Monday.
        #expect(week([goal], at: on(4, 7)).map(\.fireDate) == [on(7, 8), on(8, 8), on(9, 8), on(10, 8)])
    }

    @Test func aDayDoneIsSkippedAndTheNextAreNot() {
        var goal = climb("Run")
        goal.steps = [.init(legID: goal.legs[0].id, day: on(0), at: on(0, 6))]
        #expect(week([goal], at: on(0, 7)).first?.fireDate == on(1, 8))
    }

    @Test func aDayGetsOne() {
        #expect(week([climb("Run")], at: on(0, 9), minute: 600, sent: true).first?.fireDate == on(1, 10))
    }

    @Test func aGoalAsleepSaysNothingUntilItStarts() {
        #expect(week([climb("Run", starts: 3)], at: on(0, 7)).first?.fireDate == on(3, 8))
        #expect(week([climb("Run", starts: 30)], at: on(0, 7)).isEmpty)
    }

    @Test func aNumberIsAskedOnceAWeek() {
        // Rests all week after its two, leaving only the number.
        var goal = climb("Post", perWeek: 1, number: .init(unit: "users", start: 0, target: 100), gate: 100)
        goal.steps = [.init(legID: goal.legs[0].id, day: on(14), at: on(14, 6))]
        let plans = week([goal], at: on(14, 7))
        #expect(plans.map(\.title) == ["How many users now?"])
        #expect(plans.first?.fireDate == on(14, 8))
        #expect(plans.first?.target == nil)
    }

    @Test func noGoalsNoReminders() {
        #expect(week([], at: on(0, 7)).isEmpty)
    }

    @Test func fourWeeksAwayAndWithinWhatTheSystemHolds() {
        let plans = ReminderPlan.ahead(for: [climb("Run")], minute: 480, now: on(0, 7), calendar: calendar)
        #expect(plans.count == 28)
        #expect(Set(plans.map(\.id)).count == 28)
    }
}
