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
            kind.value(of: HKQuantitySample(type: kind.quantity!, quantity: quantity, start: on(0), end: on(0)), in: unit)
        }
        #expect(value(.weight, HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: 80), "lb") == 176.4)
        #expect(value(.weight, HKQuantity(unit: .pound(), doubleValue: 176.4), "kg") == 80)
        #expect(value(.fat, HKQuantity(unit: .percent(), doubleValue: 0.153), "%") == 15.3)
        #expect(value(.vo2, HKQuantity(unit: HKUnit(from: "ml/kg*min"), doubleValue: 43.62), Climb.Number.vo2) == 43.6)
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

    // MARK: - What adds up

    private func asleep(_ day: Int, _ from: Double, _ hours: Double) -> DateInterval {
        DateInterval(start: on(day).addingTimeInterval(from * 3_600), duration: hours * 3_600)
    }

    private func night(_ asleep: [DateInterval], today: Int = 6) -> Double? { HealthReadings.night(of: asleep, since: on(0), now: on(today, 20), calendar: calendar) }

    @Test func aNightIsOfTheDayItEndsOn() {
        // From ten in the evening, in parts, and the night after it.
        #expect(night([asleep(-1, 22, 3), asleep(0, 1.5, 4), asleep(0, 23, 6)]) == 6.5)
        // The evening before the first day is not its own.
        #expect(night([asleep(-2, 23, 9), asleep(-1, 23, 7)]) == 7)
        // Tonight is not over.
        #expect(night([asleep(5, 23, 7), asleep(6, 19, 0.5)]) == 7)
    }

    @Test func whatTwoOfThemSawIsSleptOnce() {
        #expect(night([asleep(0, 23, 7), asleep(0, 23.5, 7), asleep(1, 1, 1)]) == 7.5)
    }

    /// Nothing worn is no night, and a nap that day does not make it one.
    @Test func aNightThatNothingSawIsLeftOut() {
        #expect(night([asleep(0, 23, 8), asleep(3, 14, 0.7)]) == 8)
        #expect(night([asleep(3, 14, 0.7)]) == nil && night([]) == nil)
    }

    /// However long ago it was measured, if it can be theirs.
    @Test func itStartsWhereItWasLastSeen() {
        #expect(HealthReadings.start(sample(0, -90, 7, 184), for: goal())?.value == 184)
        #expect(HealthReadings.start(sample(0, -90, 7, 60), for: goal()) == nil)
    }

    @Test(arguments: [("VO2 max of 50", Climb.Number.vo2, HealthNumber.vo2), ("50 VO2 max", Climb.Number.vo2, .vo2), ("Walk 3 million steps", "steps", .steps),
                      ("3 mil steps", "steps", .steps), ("Average 7 hours of sleep", Climb.Number.average, .sleep), ("Avg \u{2265}7hr sleep", Climb.Number.average, .sleep)])
    func whatElseItKeeps(_ title: String, _ unit: String, _ kind: HealthNumber) {
        #expect(Guide.health(in: title, unit: unit) == kind)
        #expect(Guide.goal(title)?.number?.unit == unit, "\(title)")
    }

    /// Done each day, so they are steps to take and not a number to read.
    @Test(arguments: ["10k steps a day", "Sleep 8 hours a night"])
    func whatIsDoneEachDayIsNot(_ title: String) { #expect(Guide.goal(title)?.number == nil, "\(title)") }
}
