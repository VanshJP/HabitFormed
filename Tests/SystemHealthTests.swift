import Foundation
import HealthKit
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

private func climb(_ legs: [Climb.Leg], starts: Int = 0) -> Climb {
    Climb(title: "Goal", name: "Goal", startsOn: on(starts), summitOn: on(200), legs: legs)
}

private func run(_ day: Int, _ kind: HealthKind = .run) -> HealthMatch.Activity {
    .init(kind: kind, end: on(day, 7))
}

private func checks(_ activities: [HealthMatch.Activity], _ goal: Climb, today: Int = 6, takenBack: Set<String> = []) -> [HealthMatch.Check] {
    HealthMatch.checks(for: activities, in: [goal], takenBack: takenBack, now: on(today, 20), calendar: calendar)
}

private let runs = Climb.Leg(title: "Run 2 miles", times: 12, perWeek: 3, health: .run)

@Suite struct SystemHealthTests {
    @Test func oncePerDayEvenWhenARestWasPlanned() {
        let found = checks([run(0), run(0), run(1)], climb([runs]))
        #expect(found.map(\.day) == [on(0), on(1)])
    }

    @Test func onlyTheMatchingKind() {
        #expect(checks([run(0, .swim), run(1, .walk)], climb([runs])).isEmpty)
    }

    @Test func aWeekBackAndNeverBeforeTheStart() {
        #expect(checks([run(0), run(1)], climb([runs]), today: 7).map(\.day) == [on(1)])
        #expect(checks([run(1), run(3)], climb([runs], starts: 2)).map(\.day) == [on(3)])
    }

    @Test func notAStepTakenBackOrAlreadyTaken() {
        var goal = climb([runs])
        let mark = TakenBack.mark(goal.id, on(0), calendar: calendar)
        #expect(checks([run(0)], goal, takenBack: [mark]).isEmpty)
        goal.steps = [.init(legID: runs.id, day: on(0), at: on(0, 6))]
        #expect(checks([run(0)], goal).isEmpty)
    }

    @Test func neverALegThatWasNotCurrent() {
        let first = Climb.Leg(title: "Pick your race")
        var goal = climb([first, runs])
        // Not while the step before it is still open.
        #expect(checks([run(0)], goal).isEmpty)
        goal.steps = [.init(legID: first.id, day: on(3), at: on(3, 9))]
        #expect(checks([run(1), run(4)], goal).map(\.day) == [on(4)])
    }

    @Test func aFinishedLegHandsOnTheNextDay() {
        let short = Climb.Leg(title: "Run 2 miles", times: 1, perWeek: 3, health: .run)
        let long = Climb.Leg(title: "Run 4 miles", times: 5, perWeek: 3, health: .run)
        let found = checks([run(0), run(0), run(2)], climb([short, long]))
        #expect(found.map(\.legID) == [short.id, long.id])
    }

    @Test func kindsOfWorkout() {
        #expect(HealthWatch.kinds(of: .coreTraining) == [.strength])
        #expect(HealthWatch.kinds(of: .functionalStrengthTraining) == [.strength])
        #expect(HealthWatch.kinds(of: .hiking) == [.hike, .walk])
        #expect(HealthWatch.kinds(of: .golf).isEmpty)
    }
}
