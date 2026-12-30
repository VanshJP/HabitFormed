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
    @Test func threeAWeekLeavesADayBetween() {
        var goal = climb([.init(title: "Run", times: 12, perWeek: 3)])
        #expect(goal.asks(on: 0))
        goal.take(0, on: 0)
        #expect(!goal.asks(on: 1))
        #expect(goal.asks(on: 2))
    }

    @Test func aLateWeekAsksEveryDayLeft() {
        var goal = climb([.init(title: "Run", times: 12, perWeek: 3)])
        goal.take(0, on: 4)
        // Two left and two days left: no rest between.
        #expect(goal.asks(on: 5))
        goal.take(0, on: 5)
        #expect(goal.asks(on: 6))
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

    @Test func theLastCampIsTheNumber() {
        var number: Climb.Number? = .init(unit: "lb", start: 182, target: 170)
        var legs: [Climb.Leg] = [
            .init(title: "Weigh in"), .init(title: "Walk", times: 20, perWeek: 5, gate: 176), .init(title: "Lift", times: 20, perWeek: 3, gate: 170),
        ]
        var fewer = legs
        fewer.take(off: legs[2], number: number)
        #expect(fewer.last?.gate == 170)
        #expect(!fewer.canRemove(fewer[1]))

        legs.move(legs[2].id, by: -1)
        #expect(legs.map(\.title) == ["Weigh in", "Lift", "Walk"])
        #expect(legs.map(\.gate) == [nil, 176, 170])

        legs.put(.init(title: "Sleep", times: 8, perWeek: 2), number: &number)
        #expect(legs.map(\.title) == ["Weigh in", "Lift", "Sleep", "Walk"])
        var further = legs[3]
        further.gate = 165
        legs.put(further, number: &number)
        #expect(number?.target == 165)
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
        #expect(goal.headline == "$200 of $5,000")
        #expect(!goal.wantsNumber(on: on(30), calendar: calendar))
        // A reading starts the count again from there.
        goal.readings.append(.init(at: on(8), value: 1_000))
        goal.take(0, on: 14)
        #expect(goal.numberNow == 1_100)
    }

    @Test func theNumberIsAskedForOnceAWeek() {
        var goal = climb([.init(title: "Ask", times: 9, perWeek: 7, gate: 10)], number: .init(unit: "users", start: 0, target: 10))
        #expect(!goal.wantsNumber(on: on(6), calendar: calendar))
        #expect(goal.wantsNumber(on: on(7), calendar: calendar))
        goal.readings.append(.init(at: on(7), value: 3))
        #expect(!goal.wantsNumber(on: on(13), calendar: calendar))
        #expect(goal.wantsNumber(on: on(14), calendar: calendar))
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

    @Test func fittingEndsByTheDay() {
        var goal = climb([.init(title: "Walk", times: 30, perWeek: 3), .init(title: "Hike", times: 30, perWeek: 3), .init(title: "Climb")], weeks: 10)
        #expect(goal.isLate(on: on(0), calendar: calendar))
        goal.take(0, on: 0)
        goal.legs = goal.fitted(from: on(1), calendar: calendar)
        #expect(!goal.isLate(on: on(1), calendar: calendar))
        #expect(goal.done(goal.legs[0]) == 1)
        #expect(goal.legs[0].times > 1)
    }

    @Test func weeksCountWhatWasAsked() {
        var goal = climb([.init(title: "Run", times: 12, perWeek: 2)])
        goal.take(0, on: 0)
        goal.take(0, on: 3)
        goal.take(0, on: 7)
        let weeks = goal.weeks(through: on(15), calendar: calendar)
        #expect(weeks.map(\.done) == [2, 1, 0])
        #expect(weeks.map(\.share) == [1, 0.5, 0])
    }

    @Test func sleepingGoalsAskNothing() {
        var goal = climb([.init(title: "Run", times: 12, perWeek: 2)])
        goal.startsOn = on(10)
        #expect(goal.day(on(3), calendar: calendar) == .asleep(until: on(10)))
        #expect([goal].asks(on: on(3), calendar: calendar).isEmpty)
        #expect([goal].asks(on: on(10), calendar: calendar).count == 1)
    }
}

@Suite struct TodayTests {
    /// Goals of one leg each, at these times a week.
    private func year(_ paces: [Int]) -> [Climb] {
        paces.enumerated().map { i, pace in
            var goal = climb([.init(title: "Step \(i)", times: 200, perWeek: pace)], weeks: 40)
            goal.place = i
            return goal
        }
    }

    @Test func aDayAsksForAHandful() {
        let goals = year(Array(repeating: 3, count: 30))
        #expect(goals.asks(on: on(0), calendar: calendar).count == 5)
        #expect(goals.waiting(on: on(0), calendar: calendar).count == 25)
        #expect(goals.rows(on: on(0), calendar: calendar).count == 30)
    }

    @Test func aFewGoalsAreAllShown() {
        let goals = year([3, 3, 7, 1])
        #expect(goals.waiting(on: on(0), calendar: calendar).isEmpty)
        #expect(goals.asks(on: on(0), calendar: calendar).count == 4)
    }

    @Test func whatCannotWaitComesFirst() {
        let goals = year([1, 1, 1, 1, 1, 7])
        #expect(goals.asks(on: on(0), calendar: calendar).contains { $0.goalID == goals[5].id })
    }

    @Test func theChoiceHoldsAllDay() {
        var goals = year([3, 3, 2, 2, 7, 1, 5, 4])
        let before = goals.asks(on: on(0), calendar: calendar).map(\.id)
        for ask in goals.asks(on: on(0), calendar: calendar) {
            let i = goals.firstIndex { $0.id == ask.goalID }!
            goals[i].take(0, on: 0)
            #expect(goals.asks(on: on(0), calendar: calendar).map(\.id) == before)
        }
        let isDone = goals.asks(on: on(0), calendar: calendar).allSatisfy(\.isDone)
        #expect(isDone)
    }

    /// Done every day as asked, twelve goals all get their turn, and the
    /// weeks of those that fit are kept.
    @Test func everyGoalGetsItsTurn() {
        var goals = year([3, 3, 3, 2, 2, 2, 1, 1, 1, 1, 5, 5])
        for d in 0..<28 {
            let asks = goals.asks(on: on(d), calendar: calendar)
            #expect(asks.count <= 5)
            for ask in asks { goals[goals.firstIndex { $0.id == ask.goalID }!].take(0, on: d) }
        }
        for goal in goals {
            let kept = goal.weeks(through: on(27), calendar: calendar).filter { $0.share == 1 }.count
            #expect(kept == 4, "\(goal.legs[0].perWeek) a week kept \(kept) of 4")
        }
    }

    /// More than fits in a week still leaves nobody out.
    @Test func aCrowdStillRotates() {
        var goals = year(Array(repeating: 7, count: 12))
        for d in 0..<14 {
            for ask in goals.asks(on: on(d), calendar: calendar) { goals[goals.firstIndex { $0.id == ask.goalID }!].take(0, on: d) }
        }
        let fewest = goals.map(\.steps.count).min() ?? 0
        #expect(fewest >= 5)
    }

    @Test func campsStayInOrderWhenTheNumberChanges() {
        var number: Climb.Number? = .init(unit: "users", start: 0, target: 10_000)
        var legs: [Climb.Leg] = [10, 100, 1_000, 10_000].map { .init(title: "Ask", times: 9, perWeek: 3, gate: $0) }
        legs[3].gate = 500
        legs.put(legs[3], number: &number)
        #expect(number?.target == 500)
        #expect(legs.map(\.gate) == [10, 100, 500, 500])
        var goal = climb(legs, number: number)
        goal.readings = [.init(at: on(3), value: 500)]
        #expect(goal.currentLeg == nil)
    }

    @Test func nothingMovesPastTheEnd() {
        let run = Climb.Leg(title: "Run", times: 9, perWeek: 3), walk = Climb.Leg(title: "Walk", times: 9, perWeek: 3)
        let race = Climb.Leg(title: "Race"), ask = Climb.Leg(title: "Ask", times: 9, perWeek: 3, gate: 100)
        #expect([run, walk, race].canMove(run.id, by: 1))
        #expect(![run, walk, race].canMove(walk.id, by: 1))
        #expect(![run, walk, race].canMove(race.id, by: -1))
        #expect(![run, ask].canMove(run.id, by: 1))
        #expect([run, walk].canMove(run.id, by: 1))
        #expect(![run, walk].canMove(run.id, by: -1))
    }

    @Test func fittingLeavesWhatOnlyTheNumberEnds() {
        // Fifty weeks of saving do not fit in twenty by asking for fewer.
        let save = Climb.Leg(title: "Move $100", times: 50, perWeek: 1, gate: 5_000, adds: 100)
        var goal = climb([save], number: .init(unit: "$", start: 0, target: 5_000))
        goal.summitOn = on(140)
        #expect(goal.isLate(on: on(0)))
        #expect(goal.fitted(from: on(0)) == goal.legs)

        var run = climb([.init(title: "Run", times: 60, perWeek: 3), .init(title: "Race")])
        run.summitOn = on(70)
        #expect(run.isLate(on: on(0)))
        run.legs = run.fitted(from: on(0))
        #expect(!run.isLate(on: on(0)))
    }

    @Test func aFasterLegLeavesPastWeeksAsTheyWere() {
        let slow = Climb.Leg(title: "Run", times: 4, perWeek: 2), fast = Climb.Leg(title: "Stretch", times: 70, perWeek: 7)
        var goal = climb([slow, fast])
        goal.steps = [0, 3, 7, 10].map { .init(legID: slow.id, day: on($0), at: on($0)) }
        #expect(goal.currentLeg?.title == "Stretch")
        #expect(goal.weeks(through: on(15), calendar: calendar).prefix(2).map(\.share) == [1, 1])
    }
}
