import Foundation
import Testing
@testable import Habit_Formed

private func calendar(firstWeekday: Int) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    calendar.firstWeekday = firstWeekday
    return calendar
}

/// January 2027: the 3rd is a Sunday, the 4th a Monday.
private func january(_ day: Int, hour: Int = 12) -> Date {
    calendar(firstWeekday: 1).date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour))!
}

private func state(_ now: Date, sent: Date?, firstWeekday: Int = 1) -> SendWeek {
    SendWeek.state(on: now, lastSent: sent?.timeIntervalSince1970 ?? 0, calendar: calendar(firstWeekday: firstWeekday))
}

@Suite struct ShareTests {
    @Test func neverSentShowsNothing() {
        #expect(state(january(9), sent: nil) == .hidden)
        #expect(state(january(10), sent: nil, firstWeekday: 2) == .hidden)
    }

    @Test func onlyTheLastDayOfTheWeek() {
        let before = january(1)
        // Sunday first: Saturday the 9th is last.
        #expect(state(january(9), sent: before) == .due)
        #expect(state(january(8), sent: before) == .hidden)
        #expect(state(january(10), sent: before) == .hidden)
        // Monday first: Sunday the 10th is last.
        #expect(state(january(10), sent: before, firstWeekday: 2) == .due)
        #expect(state(january(9), sent: before, firstWeekday: 2) == .hidden)
        #expect(state(january(10, hour: 0), sent: before, firstWeekday: 2) == .due)
        #expect(state(january(10, hour: 23), sent: before, firstWeekday: 2) == .due)
    }

    @Test func sentThisWeek() {
        #expect(state(january(9), sent: january(3, hour: 0)) == .hidden)
        #expect(state(january(9), sent: january(8)) == .hidden)
        #expect(state(january(9, hour: 18), sent: january(9)) == .sent)
        #expect(state(january(10), sent: january(4), firstWeekday: 2) == .hidden)
    }

    @Test func sentLastWeek() {
        #expect(state(january(9), sent: january(2)) == .due)
        #expect(state(january(10), sent: january(3), firstWeekday: 2) == .due)
    }

    @Test func theWeekSaysOnlyWhatWasDone() {
        let run = Climb.Leg(title: "Run 4 miles", times: 12, perWeek: 3)
        let book = Climb.Leg(title: "Book a guide")
        let rest = Climb.Leg(title: "Stretch", times: 12, perWeek: 3)
        var goal = Climb(title: "Goal", name: "Goal", startsOn: january(1), summitOn: january(30), legs: [book, run, rest])
        goal.steps = [(run, 3), (book, 4), (run, 4), (run, 6), (run, 8)].map { leg, day in
            .init(legID: leg.id, day: january(day, hour: 0), at: january(day))
        }
        let card = Card(climbs: [goal], now: january(9), calendar: calendar(firstWeekday: 1))
        #expect(card.week.map(\.text) == ["Book a guide", "Run 4 miles, 4 times"])
    }

    /// Goals whose step was taken on Monday the 4th, or not at all.
    private func goals(_ count: Int, stepped: (Int) -> Bool = { _ in true }) -> [Climb] {
        (0..<count).map { i in
            let leg = Climb.Leg(title: "Step \(i)", times: 12, perWeek: 3)
            var goal = Climb(title: "Goal", name: "Goal", startsOn: january(1), summitOn: january(30), legs: [leg])
            if stepped(i) { goal.steps = [.init(legID: leg.id, day: january(4, hour: 0), at: january(4))] }
            return goal
        }
    }

    @Test func pastWhatFitsIsCounted() {
        let calendar = calendar(firstWeekday: 1)
        let many = Card(climbs: goals(30), now: january(5), calendar: calendar)
        #expect(many.shownWeek.count == 4 && many.moreLines == 26)
        #expect(many.title == "30 steps so far")
        // One over would only be "and 1 more".
        let five = Card(climbs: goals(5), now: january(5), calendar: calendar)
        #expect(five.shownWeek.count == 5 && five.moreLines == 0)
        #expect(Card.count(1, once: false) == ", once")
        #expect(Card.count(2, once: false) == ", twice")
    }

    @Test func aGoalsCardIsOnlyItsOwn() {
        let climbs = goals(3)
        let card = Card(climbs: climbs, goalID: climbs[1].id, now: january(5), calendar: calendar(firstWeekday: 1))
        #expect(card.year.total == 1)
        #expect(card.week.map(\.title) == ["Step 1"])
        #expect(card.title == "Goal")
        #expect(card.dial != nil && !card.isWarm)
        var reached = climbs
        reached[1].summitedAt = january(5)
        let done = Card(climbs: reached, goalID: climbs[1].id, now: january(5), calendar: calendar(firstWeekday: 1))
        #expect(done.dial == nil && done.isWarm)
    }

    @Test func swipingOffersTheWeeksGoalsAndTheOpenedOne() {
        let climbs = goals(24) { $0 % 2 == 1 }
        let pages = Card.pages(of: climbs, opened: climbs[20].id, on: january(5), calendar: calendar(firstWeekday: 1))
        #expect(pages.map(\.goalID) == [nil] + [1, 3, 5, 7, 9, 20].map { climbs[$0].id })
        #expect(Card.pages(of: goals(3) { _ in false }, opened: nil, on: january(5)).count == 1)
    }

    @Test func peopleSurviveStorage() {
        let people = [Person(name: "Sam", number: "555"), Person(name: "Alex", number: "556")]
        #expect(Person.decode(Person.encode(people)) == people)
        #expect(Person.decode("") == [])
        #expect(people.names == "Sam, Alex")
        #expect(people.sentence == "to Sam and Alex")
    }
}
