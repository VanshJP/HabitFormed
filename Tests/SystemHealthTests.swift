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

// MARK: - Weight and body fat

/// What is written of a goal's number from what Apple Health has.
@Suite struct HealthReadingTests {
    private let ids = (0..<9).map { _ in UUID() }

    private func goal(_ readings: [Climb.Reading] = []) -> Climb {
        var goal = Climb(title: "Weigh 170", name: "170 lb", startsOn: on(0), summitOn: on(200), number: .init(unit: "lb", start: 190, target: 170), legs: [])
        goal.readings = readings
        return goal
    }

    private func sample(_ id: Int, _ day: Int, _ hour: Int, _ value: Double) -> HealthReadings.Sample { .init(id: ids[id], at: on(day, hour), value: value) }

    private func due(_ samples: [HealthReadings.Sample], _ goal: Climb, made: Date = on(0, 9), today: Int = 6) -> [Double] {
        HealthReadings.due(samples, for: goal, since: made, now: on(today, 20), calendar: calendar).map(\.value)
    }

    @Test func theLastOfEachDay() {
        #expect(due([sample(0, 2, 19, 188.4), sample(1, 1, 7, 189), sample(2, 2, 7, 188.8)], goal()) == [189, 188.4])
    }

    @Test func notFromBeforeItWasMadeNorAhead() {
        #expect(due([sample(0, -1, 7, 191), sample(1, 0, 7, 190.2), sample(2, 0, 10, 190), sample(3, 7, 7, 188)], goal()) == [190])
    }

    @Test func onceAndAgainWhenWeighedAgain() {
        let held = goal([.init(at: on(1, 7), value: 189, healthID: ids[0])])
        #expect(due([sample(0, 1, 7, 189)], held).isEmpty)
        #expect(due([sample(0, 1, 7, 189), sample(1, 1, 18, 188.6)], held) == [188.6])
        // The later one is out of what may be read now, and still the later one.
        #expect(due([sample(2, 1, 5, 189.4)], held).isEmpty)
    }

    /// "I weighed 182 yesterday" is written at its noon, and is what counts.
    @Test func aDayGivenByHandStays() {
        let given = goal([.init(at: on(1, 12), value: 182)])
        #expect(due([sample(0, 1, 7, 189), sample(1, 1, 19, 188.8), sample(2, 2, 7, 188.6)], given) == [188.6])
    }

    /// A child, or the one you share it with, never reaches your goal.
    @Test func someoneElseOnTheScale() {
        #expect(due([sample(0, 1, 7, 44), sample(1, 2, 7, 400), sample(2, 3, 7, 187)], goal()) == [187])
    }

    @Test func nothingOnceItIsReached() {
        var done = goal()
        done.summitedAt = on(2)
        #expect(due([sample(0, 3, 7, 172)], done).isEmpty)
    }

    @Test func inTheUnitOfTheGoal() {
        func value(_ kind: HealthNumber, _ quantity: HKQuantity, _ unit: String) -> Double {
            kind.value(of: HKQuantitySample(type: kind.type, quantity: quantity, start: on(0), end: on(0)), in: unit)
        }
        #expect(value(.weight, HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: 80), "lb") == 176.4)
        #expect(value(.weight, HKQuantity(unit: .pound(), doubleValue: 176.4), "kg") == 80)
        #expect(value(.fat, HKQuantity(unit: .percent(), doubleValue: 0.153), "%") == 15.3)
    }

    /// What is lifted is in pounds too, and must never be what you weigh.
    @Test(arguments: ["Bench 225", "Bench 225 lb", "Deadlift 405 pounds", "Squat 100 kg", "Lift 200 pounds", "Clean and jerk 185 pounds", "Snatch 155 lb",
                      "Hip thrust 300 lb", "Total 1,000 pounds", "Max out at 275 pounds", "Get my dog to lose 5 pounds", "Cut 200 pounds of trash", "Hike with a 40 pound pack"])
    func neverABar(_ title: String) { #expect(Guide.health(in: title, unit: "lb") == nil && Guide.health(in: title, unit: "kg") == nil) }

    @Test(arguments: ["Weigh 170", "Weigh 170 lb", "Lose 20 pounds", "Get down to 170 pounds", "Reach 180 pounds", "Get to 170", "Lose weight", "Gain 15 pounds of muscle by lifting"])
    func yourOwnWeight(_ title: String) { #expect(Guide.health(in: title, unit: "lb") == .weight) }

    @Test func yourBodyFat() {
        #expect(Guide.health(in: "Get to 15% body fat", unit: "%") == .fat && Guide.health(in: "Save 15%", unit: "%") == nil)
    }
}
