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

@Suite struct ShareTests {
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
        #expect(many.title == "30 steps toward 30 goals")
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
        #expect(card.dial != nil && !card.isReached)
        var reached = climbs
        reached[1].summitedAt = january(5)
        let done = Card(climbs: reached, goalID: climbs[1].id, now: january(5), calendar: calendar(firstWeekday: 1))
        #expect(done.dial == nil && done.isReached)
    }

    /// Every goal has a card, a new one with no step yet as well.
    @Test func everyGoalCanBeSent() {
        let climbs = goals(24) { $0 % 2 == 1 }
        #expect(Card.pages(of: climbs, on: january(5)).map(\.goalID) == [nil] + climbs.map(\.id))
    }

    @Test func friendsSurviveStorage() {
        let chats = [Chat(people: [Person(name: "Sam", number: "555"), Person(name: "Alex", number: "556")])]
        #expect(Chat.decode(Chat.encode(chats)) == chats)
        #expect(Chat.decode("") == [])
        #expect(chats[0].name == "Sam, Alex" && chats[0].numbers == ["555", "556"])
    }

    /// Whoever was picked before is still there.
    @Test func friendsFromBeforeAreKept() throws {
        let defaults = try #require(UserDefaults(suiteName: "friends-from-before"))
        defer { defaults.removePersistentDomain(forName: "friends-from-before") }
        #expect(Chat.kept(in: defaults) == [])
        defaults.set(#"[{"name":"Sam","number":"555"}]"#, forKey: "share.people")
        defaults.set(#"""
        [{"id":"00000000-0000-0000-0000-000000000001","name":"Run club","members":[
          {"id":"00000000-0000-0000-0000-000000000002","name":"Alex","handle":"556"},
          {"id":"00000000-0000-0000-0000-000000000003","name":"Jo","handle":""}]}]
        """#, forKey: "accountability.groups")
        let chats = Chat.kept(in: defaults)
        #expect(chats.map(\.name) == ["Sam", "Run club"])
        #expect(chats.map(\.numbers) == [["555"], ["556"]])
    }
}
