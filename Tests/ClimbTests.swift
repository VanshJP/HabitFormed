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
    let monday = calendar.date(from: DateComponents(year: 2027, month: 1, day: 4))!
    return calendar.date(byAdding: .day, value: offset, to: monday)!
}

private func climb(_ legs: [Climb.Leg], number: Climb.Number? = nil, weeks: Int = 20) -> Climb {
    Climb(title: "Goal", name: "Goal", startsOn: on(0), summitOn: on(weeks * 7), number: number, legs: legs)
}

extension Climb {
    fileprivate mutating func take(_ leg: Int, on offset: Int) {
        steps.append(.init(legID: legs[leg].id, day: on(offset), at: on(offset).addingTimeInterval(3_600), adds: legs[leg].adds))
    }

    fileprivate func asks(on offset: Int) -> Bool {
        if case .asks = self.day(on(offset), calendar: calendar) { true } else { false }
    }
}


@Suite struct ClimbTests {
    /// Which three is theirs to choose: one day after another, or all at the end.
    @Test(arguments: [[0, 1, 2], [0, 3, 6], [4, 5, 6]]) func threeAWeekIsAnyThreeDays(_ days: [Int]) {
        var goal = climb([.init(title: "Run", times: 12, perWeek: 3)])
        for day in 0..<7 {
            #expect(goal.asks(on: day) == (days.count { $0 < day } < 3))
            if days.contains(day) { goal.take(0, on: day) }
        }
        #expect(goal.asks(on: 7))
    }

    @Test func aWeekDoneRestsUntilTheNext() {
        var goal = climb([.init(title: "Run", times: 12, perWeek: 2)])
        goal.take(0, on: 0)
        goal.take(0, on: 3)
        #expect(goal.day(on(5), calendar: calendar) == .rests(until: on(7)))
        #expect(goal.asks(on: 7))
    }

    @Test func missingDaysCostsNothing() {
        var goal = climb([.init(title: "Run", times: 12, perWeek: 3)])
        goal.take(0, on: 0)
        let before = goal.altitude
        #expect(goal.asks(on: 30))
        #expect(goal.altitude == before)
    }

    @Test func legsFollowEachOther() {
        var goal = climb([.init(title: "Book"), .init(title: "Walk", times: 2, perWeek: 7), .init(title: "Climb")])
        #expect(goal.currentLeg?.title == "Book")
        goal.take(0, on: 0)
        #expect(goal.day(on(0), calendar: calendar) == .done(goal.legs[0]))
        #expect(goal.day(on(1), calendar: calendar) == .asks(goal.legs[1]))
        goal.take(1, on: 1)
        goal.take(1, on: 2)
        // The summit waits for its day.
        #expect(goal.day(on(3), calendar: calendar) == .waits(for: goal.summitOn))
        #expect(goal.asks(on: 140))
    }

    @Test func aOneOffTakenEarlyLeavesTheDayAlone() {
        var goal = climb([.init(title: "Run", times: 12, perWeek: 3), .init(title: "Buy shoes"), .init(title: "Race")])
        goal.take(1, on: 0)
        #expect(goal.asks(on: 0))
        goal.take(0, on: 0)
        #expect(goal.day(on(0), calendar: calendar) == .done(goal.legs[0]))
    }

    @Test func noLegsAsksNothing() {
        #expect(climb([]).day(on(0), calendar: calendar) == .summited)
    }

    @Test func onlyTheNumberOpensAGate() {
        var goal = climb(
            [.init(title: "Ask", times: 3, perWeek: 7, gate: 10), .init(title: "Post", times: 10, perWeek: 3, gate: 100)],
            number: .init(unit: "users", start: 0, target: 100)
        )
        for i in 0..<5 { goal.take(0, on: i) }
        #expect(goal.currentLeg?.title == "Ask")
        #expect(goal.progress(goal.legs[0]) < 1)
        goal.readings.append(.init(at: on(5), value: 12))
        #expect(goal.currentLeg?.title == "Post")
        // A camp reached stays reached when the number falls back.
        goal.readings.append(.init(at: on(6), value: 8))
        #expect(goal.currentLeg?.title == "Post")
        #expect(goal.numberNow == 8)
    }

    @Test func aNumberReachedPutsEverythingBehind() {
        var goal = climb([.init(title: "Write it down"), .init(title: "Ask", times: 20, perWeek: 5, gate: 10), .init(title: "Post", times: 20, perWeek: 5, gate: 100)],
                         number: .init(unit: "users", start: 0, target: 100))
        goal.readings = [.init(at: on(3), value: 40)]
        #expect(goal.currentLeg?.title == "Post")
        goal.readings.append(.init(at: on(4), value: 100))
        #expect(goal.currentLeg == nil)
    }

    @Test func aNumberCanGoDown() {
        var goal = climb([.init(title: "Walk", times: 40, perWeek: 5, gate: 170)], number: .init(unit: "lb", start: 190, target: 170))
        goal.readings.append(.init(at: on(1), value: 180))
        #expect(abs(goal.progress(goal.legs[0]) - 0.5) < 0.001)
        goal.readings.append(.init(at: on(9), value: 169.5))
        #expect(goal.currentLeg == nil)
    }

    @Test func stepsCanMoveTheNumber() {
        var goal = climb([.init(title: "Save", times: 50, perWeek: 1, gate: 5_000, adds: 100)], number: .init(unit: "$", start: 0, target: 5_000))
        goal.take(0, on: 0)
        goal.take(0, on: 7)
        #expect(goal.numberNow == 200)
        #expect(goal.standing() == "$200 of $5,000")
        // A reading starts the count again from there.
        goal.readings.append(.init(at: on(8), value: 1_000))
        goal.take(0, on: 14)
        #expect(goal.numberNow == 1_100)
    }

    @Test func altitudeRunsFromFootToTop() {
        var goal = climb([.init(title: "Walk", times: 4, perWeek: 7), .init(title: "Climb")])
        #expect(goal.altitude == 0)
        var last = 0.0
        for i in 0..<4 {
            goal.take(0, on: i)
            #expect(goal.altitude > last)
            last = goal.altitude
        }
        goal.take(1, on: 5)
        #expect(goal.altitude == 1)
    }

    @Test func sleepingGoalsAskNothing() {
        var goal = climb([.init(title: "Run", times: 12, perWeek: 2)])
        goal.startsOn = on(10)
        #expect(goal.day(on(3), calendar: calendar) == .asleep(until: on(10)))
        #expect(goal.asks(on: 10))
    }
}
