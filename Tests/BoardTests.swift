import Foundation
import Testing
@testable import Habit_Formed

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    return calendar
}()

/// January 2027: the 4th is a Monday.
private func january(_ day: Int) -> Date { calendar.date(from: DateComponents(year: 2027, month: 1, day: day))! }

private func goal(_ legs: [Climb.Leg], _ title: String = "Goal", number: Climb.Number? = nil, from day: Int = 1, place: Int = 0) -> Climb {
    Climb(title: title, name: title, startsOn: january(day), summitOn: january(300), place: place, number: number, legs: legs)
}

/// What Home offers, which is everything.
@Suite struct BoardTests {
    private let pounds = Climb.Number(unit: "lb", start: 188, target: 170)
    private let walk = Climb.Leg(title: "Walk for 30 minutes", times: 60, perWeek: 5, gate: 170)

    private func row(_ goal: Climb, on day: Int = 5) throws -> Board.Row {
        try #require([goal].board(on: january(day), calendar: calendar).rows.first)
    }

    private func isScale(_ ask: Ask?) -> Bool { if case .scale = ask?.dial.instrument { true } else { false } }

    /// However it was asked for, a weight is slid on a scale and never pressed.
    @Test(arguments: ["weigh 170 lb", "get to 170 lb", "lose 20 pounds", "lose weight", "track my weight", "weigh myself every day", "gain 10 lbs", "15% body fat"])
    func aWeightIsAlwaysOnTheScale(_ text: String) throws {
        let plan = try #require(Guide.known(text, from: january(1)))
        #expect(plan.asksStart, "where it stands is asked for")
        var weight = Climb(title: plan.title, name: plan.name, startsOn: january(1), summitOn: plan.summitOn, number: plan.number, legs: plan.legs)
        for day in 1...21 {
            let asks = try row(weight, on: day).asks
            #expect(isScale(asks.first), "day \(day)")
            #expect(!asks.contains { $0.title.lowercased().hasPrefix("weigh in") || $0.title.hasPrefix("Write down") })
            // Whether it was given today or not.
            if day % 3 == 0 { weight.readings.append(.init(at: january(day), value: plan.number!.start - Double(day) / 10)) }
        }
    }

    /// Goals made before the scale was always there began with a button.
    @Test func anOldWeighInButtonIsGone() throws {
        let button = Climb.Leg(title: "Weigh in and write it down")
        var weight = goal([button, walk], "Weigh 170 lb", number: pounds)
        #expect(try row(weight).asks.map(\.title) == ["Weight", "Walk for 30 minutes"])
        #expect(weight.currentLeg == walk)
        // Pressed already, today or before.
        weight.steps = [.init(legID: button.id, day: january(5), at: january(5))]
        #expect(try row(weight).asks.map(\.title) == ["Weight", "Walk for 30 minutes"])
        // Its words alone are not enough: this one has no number to give.
        #expect(try row(goal([button, .init(title: "Lift", times: 9, perWeek: 3)])).asks.map(\.title) == ["Weigh in and write it down"])
    }

    /// A few keys for the day however many goals there are, the rest under
    /// them, and every goal by name in its place.
    @Test(arguments: [3, 8, 30]) func aDayIsAHandfulOfKeys(_ count: Int) {
        let goals = (0..<count).map { goal([.init(title: "Step \($0)", times: 30, perWeek: 5)], place: $0) }
        let board = goals.reversed().board(on: january(5), calendar: calendar)
        #expect(board.today.count == min(count, 5) && board.today.count + board.waiting.count == count)
        #expect(board.rows.map(\.id) == goals.map(\.id))
        #expect(Set((board.today + board.waiting).map(\.goalID)) == Set(goals.map(\.id)))
    }

    /// The page stays as it is while the day is lived, and so does a step
    /// taken early, one more in a full week, or the last of a stretch.
    @Test func nothingMovesAsItIsLogged() {
        let next = Climb.Leg(title: "Next", times: 30, perWeek: 3)
        var goals = (0..<12).map { goal([.init(title: "Step \($0)", times: $0 == 0 ? 1 : 30, perWeek: 3), next], place: $0) }
        goals.append(goal([next], from: 20, place: 12))
        goals.append(goal([.init(title: "Walk", times: 60, perWeek: 5, gate: 170)], number: pounds, place: 13))
        goals.append(goal([.init(title: "Post", times: 60, perWeek: 5, gate: 1_000)], number: .init(unit: "users", start: 0, target: 1_000), place: 14))
        func keys(_ asks: [Ask]) -> [Ask.ID] { asks.map(\.id) }
        let before = goals.board(on: january(5), calendar: calendar)
        for ask in before.today + before.waiting + before.scales {
            guard let i = goals.firstIndex(where: { $0.id == ask.goalID }) else { continue }
            switch ask.kind {
            case .step(let leg): goals[i].steps.append(.init(legID: leg.id, day: january(5), at: january(5)))
            case .number(_, let now): goals[i].readings.append(.init(at: january(5), value: now + 1))
            }
            let after = goals.board(on: january(5), calendar: calendar)
            #expect(keys(after.today) == keys(before.today) && keys(after.waiting) == keys(before.waiting) && keys(after.scales) == keys(before.scales))
            #expect((after.today + after.waiting + after.scales).first { $0.id == ask.id }?.isDone == true)
        }
    }

    /// A goal that rests, or has yet to start, can be done anyway.
    @Test func aStepCanAlwaysBeTaken() throws {
        let run = Climb.Leg(title: "Run", times: 30, perWeek: 3)
        var resting = goal([run])
        resting.steps = [3, 4, 5].map { .init(legID: run.id, day: january($0), at: january($0)) }
        let rest = [resting].board(on: january(6), calendar: calendar)
        #expect(rest.today.isEmpty && rest.waiting.map(\.isDone) == [false])
        let later = [goal([run], from: 20)].board(on: january(5), calendar: calendar)
        #expect(later.today.isEmpty && later.waiting.count == 1)
        #expect(later.rows[0].standing.hasPrefix("starts January 20"))
    }

    /// Weight has the scale and never a key. Any other number has a key, which
    /// says where it stands.
    @Test func aNumberHasOnePlace() throws {
        let weight = goal([walk], "Weigh 170 lb", number: pounds)
        let users = goal([.init(title: "Post", times: 60, perWeek: 5, gate: 1_000)], "1,000 users", number: .init(unit: "users", start: 0, target: 1_000), place: 1)
        let board = [weight, users].board(on: january(5), calendar: calendar)
        #expect(board.scales.map(\.goalID) == [weight.id])
        #expect((board.today + board.waiting).map(\.title).sorted() == ["Post", "Users", "Walk for 30 minutes"])
        #expect(board.waiting.map(\.goalLine) == ["1,000 users"])
        // Once a week it is asked for, with the steps.
        let due = [weight, users].board(on: january(9), calendar: calendar)
        #expect(due.today.contains { $0.isNumber && $0.goalID == users.id } && due.scales.count == 1)
    }

    /// What today added is told from what was there.
    @Test func aNumberSaysHowFarItHasCome() throws {
        var users = goal([], "Get 1,000 users", number: .init(unit: "users", start: 0, target: 1_000))
        users.readings = [.init(at: january(2), value: 250), .init(at: january(5).addingTimeInterval(3_600), value: 400)]
        #expect(try row(users).began == 0.25 && row(users).reach == 0.4 && users.toGo == "600 users to go")
        // The best it has been: one that dips loses nothing.
        users.readings.append(.init(at: january(6), value: 380))
        #expect(try row(users, on: 6).reach == 0.4 && row(users, on: 6).began == 0.4)
        // Down is as good a way to go.
        var weight = goal([], "Weigh 170 lb", number: pounds)
        weight.readings = [.init(at: january(5), value: 179)]
        #expect(try row(weight).reach == 0.5 && weight.toGo == "9 lb to go")
        // A scale is read to the nearest line, so its row says the figure, also as it is slid.
        #expect(try row(weight).standing == "179.0 lb" && row(weight).asks[0].dial.at(178.6).short == "178.6 lb")
    }

    /// Anything shows, and it is only full when it is there.
    @Test(arguments: [(0, 0), (0.001, 1), (0.342, 11), (0.999, 31), (1, 32)]) func marksAreHonest(_ reach: Double, _ lit: Int) {
        #expect(LevelMarks.lit(reach, of: 32) == lit)
    }

    /// A key does not say the goal twice.
    @Test func theGoalIsSaidOnce() throws {
        func line(_ step: String, _ name: String) throws -> String? {
            try row(goal([.init(title: step, times: 30, perWeek: 7)], name)).asks[0].goalLine
        }
        #expect(try line("Meditate for 10 minutes", "Meditate") == nil)
        #expect(try line("Run 4 miles", "Half marathon") == "Half marathon")
    }

    /// The thing itself counts down to its day, and is not pressed before it.
    @Test func theLastStepWaitsForItsDay() throws {
        let climb = goal([.init(title: "Book a guide"), .init(title: "Climb Mount Rainier")])
        var ready = climb
        ready.steps = [.init(legID: climb.legs[0].id, day: january(2), at: january(2))]
        #expect(try row(ready).asks.first?.isClosed == true)
        let board = [ready].board(on: january(5), calendar: calendar)
        #expect(board.today.isEmpty && board.waiting.isEmpty && board.rows[0].standing.hasSuffix("days"))
    }

    @Test func aGoalReachedStaysForTheDayThenIsOnlyItsName() {
        var done = goal([.init(title: "Mail it")])
        done.steps = [.init(legID: done.legs[0].id, day: january(5), at: january(5))]
        done.summitedAt = january(5)
        #expect([done].board(on: january(5), calendar: calendar).rows.first?.asks.first?.isDone == true)
        #expect([done].board(on: january(6), calendar: calendar).reached.count == 1)
    }

    /// A count moves by its steps, so there is no number to give.
    @Test func booksAreOnlyCounted() throws {
        let books = goal([.init(title: "Finish a book", times: 15, perWeek: 1, gate: 15, adds: 1, everyDays: 24)], number: .init(unit: "books", start: 0, target: 15))
        #expect(try row(books).asks.map(\.isNumber) == [false])
    }
}
