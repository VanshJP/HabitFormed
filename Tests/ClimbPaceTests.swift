import Foundation
import Testing
@testable import Habit_Formed

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    calendar.firstWeekday = 2
    return calendar
}()

/// Monday, January 4, 2027, plus some days.
private func on(_ offset: Int) -> Date {
    calendar.date(byAdding: .day, value: offset, to: calendar.date(from: DateComponents(year: 2027, month: 1, day: 4))!)!
}

private func books(_ count: Int, every: Int) -> Climb {
    Climb(title: "Books", name: "Books", startsOn: on(0), summitOn: on(365),
          number: .init(unit: "books", start: 0, target: Double(count)),
          legs: [.init(title: "Finish a book", times: count, perWeek: 1, gate: Double(count), adds: 1, everyDays: every)])
}

extension Climb {
    fileprivate mutating func finish(on offset: Int) {
        steps.append(.init(legID: legs[0].id, day: on(offset), at: on(offset).addingTimeInterval(Double(steps.count + 1)), adds: legs[0].adds))
    }

    fileprivate func asked(on offset: Int) -> Bool {
        if case .asks = day(on(offset), calendar: calendar) { true } else { false }
    }
}

@Suite struct ClimbPaceTests {
    @Test(arguments: [(15, 24), (10, 36), (12, 30), (3, 121), (40, 9)])
    func aSlowCountEndsByItsDayIfDoneWhenAsked(_ count: Int, _ every: Int) {
        var goal = books(count, every: every)
        var asks = 0
        for day in 0..<365 where goal.asked(on: day) {
            goal.finish(on: day)
            asks += 1
        }
        #expect(asks == count)
        #expect(goal.currentLeg == nil)
        #expect(goal.steps.last!.day <= goal.summitOn)
        #expect(!books(count, every: every).isLate(on: on(0), calendar: calendar))
    }

    @Test func aSlowCountLeftAloneDoesNotAskEveryDay() {
        let goal = books(15, every: 24)
        let days = (0..<365).filter { goal.asked(on: $0) }
        #expect(days.first == 24)
        for start in 0..<358 { #expect(days.filter { (start..<start + 7).contains($0) }.count <= 3) }
    }

    @Test func threeAtOnceRestThreeRounds() {
        var goal = books(15, every: 24)
        for _ in 0..<3 { goal.finish(on: 1) }
        #expect(goal.numberNow == 3)
        #expect((2..<96).allSatisfy { !goal.asked(on: $0) })
        #expect(goal.asked(on: 96))
    }

    @Test func behindItsRoundsItStillWaitsBetween() {
        var goal = books(15, every: 24)
        goal.finish(on: 100)
        #expect(!goal.asked(on: 101))
        #expect(goal.asked(on: 107))
    }

    @Test func severalADayCountInTheWeek() {
        let run = Climb.Leg(title: "Run", times: 12, perWeek: 3)
        var goal = Climb(title: "Run", name: "Run", startsOn: on(0), summitOn: on(140), legs: [run])
        for _ in 0..<3 { goal.finish(on: 0) }
        #expect(goal.day(on(0), calendar: calendar) == .done(run))
        #expect(goal.day(on(1), calendar: calendar) == .rests(until: on(7)))
        #expect(goal.week(of: on(0), calendar: calendar) == (3, 3))
        #expect(goal.slack(of: run, on: on(1), calendar: calendar) == 6)
        #expect(goal.stepsTaken == 3)
        #expect(goal.dial(on: on(0), calendar: calendar).short == "3 of 12 times")
    }

    @Test func morePullsThanAStretchHoldsCarryOn() {
        var goal = Climb(title: "Run", name: "Run", startsOn: on(0), summitOn: on(140),
                         legs: [.init(title: "Run", times: 2, perWeek: 3), .init(title: "Run more", times: 4, perWeek: 3)])
        for _ in 0..<5 { goal.finish(on: 0) }
        #expect(goal.stepsTaken == 2)
        #expect(goal.currentLeg?.title == "Run more")
    }

    @Test func aRhythmIsSaid() {
        func says(_ every: Int) -> String { Climb.Leg(title: "", times: 3, perWeek: 1, everyDays: every).amount(in: nil) }
        #expect(says(24) == "3 times, about every 3 weeks")
        #expect(says(30) == "3 times, about once a month")
        #expect(says(121) == "3 times, about every 4 months")
    }
}
