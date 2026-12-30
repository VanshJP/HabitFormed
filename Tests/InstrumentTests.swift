import Foundation
import Testing
@testable import Habit_Formed

private var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    calendar.firstWeekday = 1
    return calendar
}

/// January 2027: the 3rd is a Sunday.
private func january(_ day: Int) -> Date {
    calendar.date(from: DateComponents(year: 2027, month: 1, day: day))!
}

private func goal(_ legs: [Climb.Leg], number: Climb.Number? = nil, now: Double? = nil, title: String = "Goal", from: Int = 1) -> Climb {
    var goal = Climb(title: title, name: title, startsOn: january(from), summitOn: january(30), number: number, legs: legs)
    if let now { goal.readings = [.init(at: january(from), value: now)] }
    return goal
}

/// What the drums read, left to right.
private func read(_ drums: Drums) -> String {
    drums.drums.map { "\($0.mark)\(((Int($0.turn.rounded(.down)) % $0.faces) + $0.faces) % $0.faces)" }.joined()
}

@Suite struct DrumTests {
    @Test(arguments: [
        (0, "0"), (7, "7"), (13, "13"), (99, "99"), (100, "100"), (9_660, "9,660"), (17_500, "17,500"),
    ]) func aNumberIsItsDigits(value: Double, digits: String) {
        #expect(read(Drums(value)) == digits)
    }

    @Test func pointsAndClocks() {
        #expect(read(Drums(182.4, unit: 0.1, step: 0.1)) == "182.4")
        #expect(read(Drums(1_880, isTime: true)) == "31:20")
        let marathon = Drums(3 * 3_600 + 59 * 60, unit: 60, step: 60, isTime: true)
        #expect(read(marathon) == "3:59")
    }

    /// Halfway from 10 to 9 both drums are moving; from 14 to 13 only one is.
    @Test func itCarriesLikeAnOdometer() {
        let over = Drums(10, by: -0.5), along = Drums(14, by: -0.5)
        #expect(over.turns == [0.5, 9.5])
        #expect(along.turns == [1, 13.5])
    }

    /// A thumb on the tens turns the tens, and what is under them stays.
    @Test func oneDrumTurnsAlone() {
        let number = Dial(value: 341, notch: 1, way: .level, words: "", text: "", short: "", morning: 340)
        let turned = Drums(number, touched: 1, by: 0.4)
        #expect(turned.turns == [3, 34.4, 341] && turned.accent == 1)
        #expect(turned.drums.map { $0.plain != nil } == [false, true, true])
        #expect(turned.worth(of: 1, on: number) == 10)
        // Off the end of the nines it takes the hundreds with it.
        #expect(Drums(391, touched: 1, by: 0.5).turns == [3.5, 39.5, 391])
        #expect(Drums(3_850, step: 100).turns == [3, 38, 385, 3_850])
    }

    /// The orange drum is the one a notch turns.
    @Test func oneNotchTurnsTheOrangeOne() {
        let money = Drums(3_800, step: 100)
        #expect(read(money) == "3,800")
        #expect(money.accent == 1)
        #expect(Drums(24).accent == 1)
    }

    @Test func theShortWayRound() {
        let from = Drums(10), to = Drums(9).padded(to: 2).nearest(to: from)
        #expect(zip(from.turns, to.turns).allSatisfy { abs($0 - $1) <= 1 })
        #expect(read(to) == "09")
        #expect(to.isBlank(0, on: 0) && !to.isBlank(0, on: 1))
        // The nought of "0.4" is said.
        #expect(!Drums(0.4, unit: 0.1, step: 0.1).isBlank(0, on: 0))
    }

    private func dial(_ value: Double, from morning: Double, _ way: Dial.Way = .left, notch: Double = 1) -> Dial {
        Dial(value: value, notch: notch, way: way, words: "", text: "", short: "", morning: morning)
    }

    /// Orange is what today turned, and nothing before that.
    @Test func whatTodayTurnedIsOrange() {
        #expect(!Drums(dial(5, from: 5)).drums[0].isYours)
        #expect(Drums(dial(4, from: 5)).drums[0].isYours)
        #expect(Drums(dial(9, from: 10)).drums.map(\.isYours) == [true])
        #expect(Drums(dial(99, from: 100)).drums.map(\.isYours) == [false, true])
        #expect(Drums(dial(3_800, from: 3_900, notch: 100)).drums.map(\.isYours) == [false, true, false, false])
        // Any digit of a number given by hand can be new, either way.
        #expect(Drums(dial(47, from: 40, .level)).drums.map(\.isYours) == [false, true])
        #expect(Drums(dial(50, from: 40, .level)).drums.map(\.isYours) == [true, false])
        #expect(Drums(dial(38, from: 40, .level)).drums.map(\.isYours) == [true, true])
    }

    /// Rolling from one goal to the next, a drum keeps its colour until it has
    /// turned away from it.
    @Test func itRollsAwayFromOrange() {
        let done = Drums(dial(4, from: 5)), next = Drums(dial(2, from: 2)).nearest(to: done)
        #expect(done.drums[0].isYours && !next.drums[0].isYours && read(next) == "2")
        #expect(next.drums[0].plain?.contains(done.turns[0]) == false)
        let fresh = Drums(dial(7, from: 7)).nearest(to: Drums(dial(5, from: 5)))
        #expect(fresh.drums[0].plain?.contains(5) == true && read(fresh) == "7")
    }
}

@Suite struct InstrumentTests {
    private func instrument(_ goal: Climb, on day: Int = 5) -> Instrument { goal.dial(on: january(day), calendar: calendar).instrument }

    @Test func onceIsAKey() {
        #expect(instrument(goal([.init(title: "Book a guide"), .init(title: "Go")])) == .key(isDown: false))
    }

    @Test func everyDayIsAWeek() {
        let leg = Climb.Leg(title: "Meditate for 5 minutes", times: 30, perWeek: 7)
        var daily = goal([leg])
        daily.steps = [3, 4].map { .init(legID: leg.id, day: january($0), at: january($0)) }
        guard case .week(let week) = instrument(daily) else { return #expect(Bool(false), "not a week") }
        #expect(week.isDown == [true, true, false, false, false, false, false])
        #expect(week.today == 2)
        #expect(week.letters == ["S", "M", "T", "W", "T", "F", "S"])
    }

    /// The words name the stretch it is on, not the last one.
    @Test func goingWithoutSaysWhatToday() {
        let first = Climb.Leg(title: "A day without soda", times: 3, perWeek: 7), last = Climb.Leg(title: "A day without sugar", times: 30, perWeek: 7)
        var quit = goal([first, last])
        #expect(quit.dial(on: january(5), calendar: calendar).words == "days without soda")
        quit.steps = (1...3).map { .init(legID: first.id, day: january($0), at: january($0)) }
        let dial = quit.dial(on: january(5), calendar: calendar)
        #expect(dial.words == "days without sugar")
        #expect(dial.value == 3)
    }

    /// A card shows the number someone gave, and names a step only when the
    /// instrument does not say what it counts.
    @Test func aCardShowsTheNumberOrTheStep() {
        let users = goal([.init(title: "Ask one person to try it", times: 10, perWeek: 3, gate: 100)],
                         number: .init(unit: "users", start: 0, target: 100), now: 40)
        let guide = goal([.init(title: "Book a guide", times: 1, perWeek: 0), .init(title: "Climb Mount Rainier", times: 1, perWeek: 0)])
        func card(_ climb: Climb) -> Card { Card(climbs: [climb], goalID: climb.id, now: january(5), calendar: calendar) }
        #expect(card(users).dial?.value == 40)
        #expect(card(users).step == nil)
        #expect(card(guide).dial?.way == .once)
        #expect(card(guide).step == "Book a guide")
        // "Run a half marathon, 0 of 12 times" is not what was done.
        let run = goal([.init(title: "Run 2 miles", times: 12, perWeek: 3)], title: "Run a half marathon")
        #expect(card(run).step == "Run 2 miles" && card(run).dial?.caption == "of 12 times")
    }

    @Test func weightIsAScaleAndUsersAreAWheel() {
        let walk = Climb.Leg(title: "Walk", times: 60, perWeek: 5, gate: 170)
        let weight = goal([walk], number: .init(unit: "lb", start: 188, target: 170), now: 182.4)
        let kind = Ask.Kind.number(weight.number!, now: 182.4)
        #expect(weight.dial(for: kind, on: january(5), calendar: calendar).instrument == .scale(.init(value: 182.4, morning: 182.4)))
        let ask = Climb.Leg(title: "Ask", times: 60, perWeek: 5, gate: 100)
        let users = goal([ask], number: .init(unit: "users", start: 0, target: 100), now: 40)
        guard case .wheel(let drums) = users.dial(for: .number(users.number!, now: 40), on: january(5), calendar: calendar).instrument else {
            return #expect(Bool(false), "not a wheel")
        }
        #expect(read(drums) == "40")
    }

    @Test func booksCountUp() {
        let leg = Climb.Leg(title: "Finish a book", times: 15, perWeek: 1, gate: 15, adds: 1, everyDays: 24)
        var books = goal([leg], number: .init(unit: "books", start: 0, target: 15), now: 0)
        guard case .wheel(let before) = instrument(books) else { return #expect(Bool(false), "not a wheel") }
        #expect(read(before) == "0" && !before.drums[0].isYours)
        books.steps = [.init(legID: leg.id, day: january(5), at: january(5), adds: 1)]
        guard case .wheel(let after) = instrument(books) else { return #expect(Bool(false), "not a wheel") }
        #expect(read(after) == "1" && after.drums.map(\.isYours) == [true])
        // The next day it is only a number again.
        guard case .wheel(let next) = instrument(books, on: 6) else { return #expect(Bool(false), "not a wheel") }
        #expect(read(next) == "1" && !next.drums[0].isYours)
    }
}

@Suite struct YearTests {
    @Test func aDotForEachDay() {
        let leg = Climb.Leg(title: "Run", times: 12, perWeek: 3)
        var run = goal([leg])
        run.steps = [2, 4, 4].map { .init(legID: leg.id, day: january($0), at: january($0)) }
        let year = [run].year(on: january(4), calendar: calendar)
        #expect(year.days.count == 365)
        #expect(Array(year.days.prefix(5)) == [0, 1, 0, 2, 0])
        #expect(year.today == 3 && year.total == 3 && year.added == 2)
    }

    /// The second year starts on a clean sheet, a year from the first day.
    @Test func itComesRound() {
        let leg = Climb.Leg(title: "Run", times: 400, perWeek: 7)
        var run = goal([leg])
        run.steps = [.init(legID: leg.id, day: january(1), at: january(1))]
        let next = calendar.date(byAdding: .day, value: 366, to: january(1))!
        let year = [run].year(on: next, calendar: calendar)
        #expect(year.today == 1 && year.total == 0)
    }

    /// Stiff to start, geared down, sat in each line, and never the wrong way.
    @MainActor @Test func theScaleIsStiff() {
        let unit: CGFloat = 99
        #expect(ScaleTouch.lines(slid: 5, unit: unit) == 0 && ScaleTouch.lines(slid: -5, unit: unit) == 0)
        #expect(ScaleTouch.lines(slid: -80, unit: unit) > 0 && ScaleTouch.lines(slid: 80, unit: unit) < 0)
        var last = 0.0
        for slid in stride(from: 0.0, through: 300, by: 1) {
            let lines = ScaleTouch.lines(slid: -slid, unit: unit)
            #expect(lines >= last)
            last = lines
        }
        // Less of it goes by than the finger went.
        #expect(last < 300 / unit / ScaleFace.whole / Tape.line)
        // Slow to leave a line, and then it falls into the next.
        func at(_ way: Double) -> Double {
            ScaleTouch.lines(slid: -6 - unit * ScaleFace.whole * Tape.line * way / 0.7, unit: unit)
        }
        #expect(at(0.25) < 0.12 && abs(at(0.5) - 0.5) < 0.001 && at(0.75) > 0.88 && abs(at(1) - 1) < 0.001)
    }

    /// It stays under the thumb however far that goes. A flick is one more, and
    /// never runs on.
    @Test func aDrumLandsWhereItIsLeft() {
        func land(_ height: CGFloat, _ speed: CGFloat = 0) -> Int { Spin.landing(height, speed: speed, unit: 100) }
        #expect([-40, -60, -100, -260, -410].map { land($0) } == [0, 1, 1, 3, 4])
        #expect([40, 60, 300].map { land($0) } == [0, -1, -3])
        #expect(land(-20, -900) == 1 && land(20, 900) == -1)
        #expect(land(-200, -9_000) == 2 && land(-3, 0) == 0 && land(-30, -200) == 1)
    }

    /// Part way under a thumb, a nine carries the drum before it over with it.
    @Test func drumsGoRoundTogether() {
        let half = Drums(9).toward(Drums(10), 0.5)
        #expect(half.turns == [0.5, 9.5])
        #expect(read(Drums(9).toward(Drums(10), 1)) == "10")
        // A hundred at a time turns one drum, and not the two after it.
        let money = Drums(1_200, step: 100).toward(Drums(1_300, step: 100), 0.5)
        #expect(zip(money.turns, Drums(1_200, step: 100).turns).map { $0 - $1 } == [0, 0.5, 0, 0])
    }

    /// A drum is turned by itself, and rests in each digit.
    @MainActor @Test func aDrumRestsInItsDigits() {
        for whole in -3...3 { #expect(abs(Spin.seated(Double(whole)) - Double(whole)) < 0.001) }
        #expect(Spin.seated(0.25) < 0.2 && Spin.seated(0.75) > 0.8)
        let dial = Dial(value: 3_420, notch: 1, way: .level, words: "", text: "", short: "")
        #expect((0..<5).map { Drums(dial, least: 5).worth(of: $0, on: dial) } == [10_000, 1_000, 100, 10, 1])
    }
}
