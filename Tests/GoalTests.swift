import Foundation
import Testing
@testable import Habit_Formed

private let calendar = Calendar.current
private let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 29))!
private func after(_ days: Int) -> Date { calendar.date(byAdding: .day, value: days, to: start)! }

private func read(_ text: String, now: Double? = nil, perWeek: Int? = nil) throws -> Plan {
    try #require(Guide.goal(text, from: start, startingAt: now, perWeek: perWeek))
}

private func climb(_ plan: Plan, partOf: UUID? = nil, place: Int = 0) -> Climb {
    Climb(title: plan.title, name: plan.name, startsOn: start, summitOn: plan.summitOn, isUndated: !plan.saysDay, partOf: partOf, place: place, number: plan.number, legs: plan.legs)
}

/// A new goal is what was typed. Nothing is made up for it.
@Suite struct GoalTests {
    struct Said: Sendable, CustomTestStringConvertible {
        var text: String, key: String, perWeek: Int
        var testDescription: String { text }
    }

    /// One key, in their words, at their pace.
    @Test(arguments: [
        Said(text: "Lift for 30 minutes two times a week", key: "Lift for 30 minutes", perWeek: 2),
        Said(text: "lift for 30 minutes, 2 times a week", key: "Lift for 30 minutes", perWeek: 2),
        Said(text: "Lift for 30 minutes twice a week", key: "Lift for 30 minutes", perWeek: 2),
        Said(text: "Run 5 miles once a week", key: "Run 5 miles", perWeek: 1),
        Said(text: "Create five TikToks a week", key: "Create a TikTok", perWeek: 5),
        Said(text: "create 5 tiktoks a week", key: "Create a TikTok", perWeek: 5),
        Said(text: "Post 3 YouTube videos a week", key: "Post a YouTube video", perWeek: 3),
        Said(text: "write an essay a week", key: "Write an essay", perWeek: 1),
        Said(text: "Send 20 cold emails a week", key: "Send 20 cold emails", perWeek: 1),
        Said(text: "Run 10 miles a week", key: "Run 10 miles", perWeek: 1),
        Said(text: "Run 4 miles 3 times a week", key: "Run 4 miles", perWeek: 3),
        Said(text: "Go to the gym 4 days a week", key: "Go to the gym", perWeek: 4),
        Said(text: "Meditate every day", key: "Meditate", perWeek: 7),
        Said(text: "Meditate for 10 minutes daily", key: "Meditate for 10 minutes", perWeek: 7),
        Said(text: "Call my parents every week", key: "Call my parents", perWeek: 1),
        Said(text: "Quit sugar", key: "A day without sugar", perWeek: 7),
        Said(text: "Run a half marathon in May", key: "Run a half marathon", perWeek: 0),
        Said(text: "Climb Mount Rainier", key: "Climb Mount Rainier", perWeek: 0),
        Said(text: "Get my passport", key: "Get my passport", perWeek: 0),
        Said(text: "Visit Japan", key: "Visit Japan", perWeek: 0),
    ])
    func whatIsDoneIsOneKey(_ said: Said) throws {
        let plan = try read(said.text)
        #expect(plan.number == nil && plan.legs.map(\.title) == [said.key] && plan.legs.map(\.perWeek) == [said.perWeek])
        #expect(plan.legs[0].goesOn == (said.perWeek > 0), "it goes on, with no end made up for it")
    }

    /// Users, a weight, money: given by hand, with no step beside it.
    @Test(arguments: [
        ("Get 10,000 users on my app", "users", 10_000.0), ("10k users", "users", 10_000), ("Get to 500 subscribers", "subscribers", 500),
        ("Weigh 170 lb", "lb", 170), ("15% body fat", "%", 15), ("Save $5,000", "$", 5_000), ("Write 60,000 words", "words", 60_000),
        ("Run a 5k in 25 minutes", "time", 1_500), ("Bench 225", "lb", 225), ("Get 100 customers", "customers", 100),
    ])
    func aNumberIsOnlyItsNumber(_ text: String, _ unit: String, _ target: Double) throws {
        let plan = try read(text)
        #expect(plan.legs.isEmpty && plan.number?.unit == unit && plan.number?.target == target)
        #expect(climb(plan).isGivenByHand)
    }

    @Test func losingIsCountedFromWhereYouAre() throws {
        let plan = try read("Lose 20 pounds", now: 192)
        #expect(plan.asksStart && plan.legs.isEmpty)
        #expect(plan.number == .init(unit: "lb", start: 192, target: 172))
    }

    /// Each one moves it, so it is pressed and not typed.
    @Test(arguments: ["Read 15 books", "Post 100 videos", "Visit 12 countries"]) func eachOneIsPressed(_ text: String) throws {
        let plan = try read(text)
        #expect(plan.legs.count == 1 && plan.legs[0].adds == 1 && !climb(plan).isGivenByHand)
    }

    @Test func whatIsPickedWins() throws {
        #expect(try read("Learn Spanish", perWeek: 2).legs.map(\.perWeek) == [2])
        #expect(try read("Lift two times a week", perWeek: 4).legs.map(\.perWeek) == [4])
        #expect(try read("Visit Japan", perWeek: 0).legs.map(\.isOnce) == [true])
    }

    /// Only a last day gives it an end.
    @Test func aLastDayIsAnEnd() throws {
        #expect(try read("30 days without caffeine").legs.map(\.times) == [30])
        #expect(try read("no caffeine").legs.map(\.times) == [0])
    }

    @Test func nothingYet() { #expect(Guide.goal("  ", from: start) == nil) }

    // MARK: - Only a number

    /// It is reached by its number alone, and comes back when that is undone.
    @Test func theNumberAloneReachesIt() throws {
        var goal = climb(try read("Get 10,000 users on my app"))
        #expect(!goal.isReached && goal.day(after(3)) == .measured && goal.altitude == 0)
        goal.readings = [.init(at: after(2), value: 2_500)]
        #expect(goal.altitude == 0.25 && goal.standing(short: true) == "2,500 of 10,000")
        goal.readings.append(.init(at: after(4), value: 10_000))
        #expect(goal.isReached)
        goal.readings.removeLast()
        #expect(!goal.isReached)
        // A step with nothing to do with the number never ends it.
        goal.legs = [.init(title: "Call one", times: 1, perWeek: 1)]
        goal.steps = [.init(legID: goal.legs[0].id, day: start, at: start)]
        #expect(!goal.isReached)
    }

    @Test func itIsAskedForOnceAWeek() throws {
        let goals = [climb(try read("Get 10,000 users on my app"))]
        #expect(goals.asks(on: after(6)).isEmpty && goals.asks(on: after(7)).map(\.isNumber) == [true])
    }

    @Test func whatGoesOnNeverEnds() throws {
        var goal = climb(try read("Create 5 TikToks a week"))
        let monday = calendar.dateInterval(of: .weekOfYear, for: after(14))!.start, id = goal.legs[0].id
        #expect(goal.line(on: monday) == "0 of 5 this week")
        // Two in a day are two.
        for i in 0..<2 { goal.steps.append(.init(legID: id, day: monday, at: monday.addingTimeInterval(Double(i)))) }
        #expect(goal.line(on: monday) == "2 of 5 this week" && goal.dial(on: monday).value == 2)
        for i in 0..<200 { goal.steps.append(.init(legID: id, day: after(i / 4), at: after(i / 4))) }
        #expect(!goal.isReached && goal.currentLeg != nil)
    }

    // MARK: - One for another

    @Test func aGoalAndWhatIsForItAreOneGroup() throws {
        let weight = climb(try read("Lose 20 pounds", now: 190), place: 2)
        let users = climb(try read("Get 10,000 users on my app"), place: 0)
        let lift = climb(try read("Lift two times a week"), partOf: weight.id, place: 3)
        let post = climb(try read("Create 5 TikToks a week"), partOf: users.id, place: 1)
        let sit = climb(try read("Meditate every day"), place: 4)
        let groups = [users, post, weight, lift, sit].board(on: after(1)).groups
        // What is weighed is first, and every goal is there once.
        #expect(groups.map(\.id) == [weight.id, users.id, sit.id])
        #expect(groups.map { $0.keys.map(\.title) } == [["Lift"], ["Create a TikTok"], ["Meditate"]])
        // Its name is over every one, so its key says something else.
        #expect(groups[2].row.standing == "0 of 7 this week" && groups[2].keys.map(\.did) == ["Did it today"])
        // Without its goal it stands by itself.
        #expect([lift].board(on: after(1)).groups.map(\.id) == [lift.id])
    }

    @Test func theThingItselfIsALineUntilItsDay() throws {
        let race = climb(try read("Run a half marathon in May"))
        // One press would finish it, so there is none until its last week.
        func keys(_ day: Date) -> [String] { [race].board(on: day).groups[0].keys.map(\.title) }
        #expect(keys(after(1)).isEmpty)
        #expect([race].board(on: after(1)).rows[0].standing == "152 days to go")
        let near = calendar.date(byAdding: .day, value: -Climb.near, to: race.summitOn)!
        #expect(keys(calendar.date(byAdding: .day, value: -1, to: near)!).isEmpty)
        #expect(keys(near) == ["Run a half marathon"] && [race].board(on: near).groups[0].keys[0].did == "Did it")
        let run = climb(try read("Run 3 times a week"), partOf: race.id, place: 1)
        #expect([race, run].board(on: after(1)).groups[0].keys.map(\.title) == ["Run"])
        #expect([race, run].board(on: race.summitOn).groups[0].keys.map(\.title) == ["Run a half marathon", "Run"])
    }

    /// Nobody said a day, so there is none to wait for or count down to.
    @Test func withNoDayItIsAKeyAtOnce() throws {
        let passport = climb(try read("Get my passport"))
        let group = [passport].board(on: after(1)).groups[0]
        #expect(passport.isUndated && group.keys.map(\.did) == ["Did it"] && group.row.standing.isEmpty)
        // It is never asked for: when is theirs to say.
        #expect([passport].asks(on: after(1)).isEmpty)
    }

    /// Done early, its key is there to be let out again.
    @Test func doneEarlyItCanBeTakenBack() throws {
        var race = climb(try read("Run a half marathon in May"))
        race.steps = [.init(legID: race.legs[0].id, day: after(1), at: after(1))]
        race.summitedAt = after(1)
        #expect([race].board(on: after(1)).groups[0].keys.map(\.isDone) == [true])
    }

    /// What is done once for another goal is a step, on any day.
    @Test func aStepDoneOnceIsAlwaysAKey() throws {
        let climbIt = climb(try read("Climb Mount Rainier in July"))
        let guide = climb(try read("Book a guide"), partOf: climbIt.id, place: 1)
        #expect(!guide.isAhead(on: after(1)))
        #expect([climbIt, guide].board(on: after(1)).groups[0].keys.map(\.title) == ["Book a guide"])
    }

    @Test func onlySomethingToGetToHasParts() throws {
        let lift = climb(try read("Lift two times a week")), weight = climb(try read("Weigh 170 lb"))
        #expect(!lift.canHaveParts && lift.canBePart)
        #expect(weight.canHaveParts && !weight.canBePart)
    }
}
