import Foundation
import Testing
@testable import Habit_Formed

private let calendar = Calendar.current
private let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 29, hour: 12))!
private func after(_ days: Int) -> Date { calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: start))! }

private func climb(_ plan: Plan) -> Climb {
    Climb(title: plan.title, name: plan.name, startsOn: after(0), summitOn: plan.summitOn, number: plan.number, legs: plan.legs)
}

private func take(_ goal: inout Climb, _ leg: Climb.Leg, on day: Int) {
    goal.steps.append(.init(legID: leg.id, day: after(day), at: after(day).addingTimeInterval(3_600), adds: leg.adds))
}

/// The goal as it stands once everything before a leg is behind it.
private func reach(_ plan: Plan, _ index: Int) -> Climb {
    var goal = climb(plan)
    for leg in goal.legs.prefix(index) { take(&goal, leg, on: 0) }
    return goal
}

/// Each shape of goal: its step, what one sitting adds, where the number goes.
struct Shape: Sendable, CustomStringConvertible {
    var text: String
    var step: String
    var name: String
    var target: Double?
    var from: Double?
    var description: String { text }

    init(_ text: String, _ step: String, _ name: String, _ target: Double? = nil, from: Double? = nil) {
        (self.text, self.step, self.name, self.target, self.from) = (text, step, name, target, from)
    }
}

private nonisolated let shapes: [Shape] = [
    .init("read 15 books", "Finish a book", "15 books", 15),
    .init("read 2 books a month", "Finish a book", "24 books", 24),
    .init("visit 10 countries", "Visit a new country", "10 countries", 10),
    .init("go on 52 dates with my wife", "Go on a date", "52 dates", 52),
    .init("post 100 videos", "Post a video", "100 videos", 100),
    .init("delete 5,000 old photos", "Delete 100 old photos", "5,000 photos", 5_000),
    .init("get rid of 100 things", "Get rid of a thing", "100 things", 100),
    .init("watch 50 movies", "Watch a movie", "50 movies", 50),
    .init("meet 100 new people", "Meet a new person", "100 people", 100),
    .init("run 3 marathons", "Run a marathon", "3 marathons", 3),
    .init("meditate for 100 hours", "Meditate for 30 minutes", "100 hours", 100),
    .init("read 10,000 pages", "Read 50 pages", "10,000 pages", 10_000),
    .init("do 10,000 pushups", "Do 50 push-ups", "10,000 push ups", 10_000),
    .init("save $500 a month", "Move $120 to savings", "$6,000", 6_000),
    .init("reduce my body fat from 22% to 15%", "Be in bed by 11", "15% body fat", 15, from: 22),
    .init("from 180 to 160 lb", "Be in bed by 11", "160 lb", 160, from: 180),
    .init("go from 0 to 1000 followers", "Reply to bigger accounts", "1,000 followers", 1_000, from: 0),
    .init("improve my typing speed from 60 to 90", "Check what is working", "Typing speed 90", 90, from: 60),
    .init("lower my resting heart rate to 55", "Be in bed by 11", "Resting 55", 55),
    .init("raise my credit score to 760", "Check your score", "Credit 760", 760),
    .init("get my screen time down to 2 hours a day", "Set a limit for one app", "Less screen", 2),
    .init("run a 5k in 25 minutes", "Run 3 miles, end fast", "5k 25:00", 1_500),
    .init("sub 4 hour marathon", "Run 8 miles, end fast", "Marathon 4:00", 14_400),
    .init("run a mile in under 7 minutes", "Run 3 miles, end fast", "Mile 7:00", 420),
    .init("no sugar", "A day without sugar", "Less sugar"),
    .init("quit smoking", "A day without smoking", "Smoke free"),
    .init("stop biting my nails", "A day without biting", "No nail biting"),
    .init("drink less", "A day without alcohol", "Alcohol free"),
    .init("no phone in bed", "A day without phone in bed", "Phone free bed"),
    .init("no spend month", "A day without spending", "No spending"),
    .init("dry january", "A day without alcohol", "Dry January"),
]

@Suite struct GuideShapeTests {
    @Test(arguments: shapes) func makes(_ shape: Shape) throws {
        let plan = try #require(Guide.known(shape.text, from: start))
        #expect(plan.legs.last?.title == shape.step)
        #expect(plan.name == shape.name)
        if let target = shape.target { #expect(plan.number?.target == target) }
        if let from = shape.from {
            #expect(plan.number?.start == from)
            #expect(!plan.asksStart)
        }
        holds(plan, shape.text)
        for days in [3, 21, 90, 730] { holds(Guide.fit(plan, to: after(days), from: start), "\(shape.text) in \(days)") }
    }

    @Test func aTimeIsNotADeadline() throws {
        let weeks = try #require(Guide.known("run a 5k in 12 weeks", from: start))
        #expect(weeks.number == nil)
        #expect(calendar.days(from: start, to: weeks.summitOn) == 84)
        let time = try #require(Guide.known("run a 5k in 31:20", from: start))
        #expect(time.number?.target == 1_880)
        #expect(time.asksStart)
        #expect(Guide.read("sub-20 5k", from: start).clock == 1_200)
        #expect(Guide.read("half marathon under 2 hours", from: start).clock == 7_200)
        #expect(Guide.read("run a marathon in 3:45", from: start).clock == 13_500)
        #expect(Guide.read("sleep 8 hours a night", from: start).clock == nil)
    }

    @Test func aTimeIsTypedAndShownAsOne() {
        let short = Climb.Number(unit: Climb.Number.time, start: 1_880, target: 1_500)
        #expect(short.value(typed: "31:20") == 1_880)
        #expect(short.value(typed: "3120") == 1_880)
        #expect(short.value(typed: "31") == 1_860)
        #expect(short.value(typed: "10405") == 3_845)
        #expect(short.typed(1_880) == "31:20")
        let long = Climb.Number(unit: Climb.Number.time, start: 16_000, target: 14_400)
        #expect(long.value(typed: "4:15") == 15_300)
        #expect(long.value(typed: "415") == 15_300)
        #expect(long.value(typed: "four") == nil)
    }

    @Test(arguments: ["read for 20 minutes", "meditate for 10 minutes", "walk 30 minutes", "study for 2 hours", "write 500 words"])
    func aSittingIsNotATotal(_ text: String) {
        #expect(Guide.trail(for: Guide.read(text, from: start))?.id != "total")
    }

    @Test(arguments: [
        ("stop interrupting people", "A day without interrupting"), ("stop procrastinating", "A day without procrastinating"),
        ("stop eating after 8pm", "A day without giving in"), ("stop being so hard on myself", "A day without giving in"),
    ]) func plainDaysWithout(_ text: String, _ step: String) {
        #expect(Guide.plainDrafts(for: Guide.read(text, from: start)).legs.last?.title == step)
    }

    @Test func quittingAJobIsNotDaysWithout() {
        let wish = Guide.read("quit my job", from: start)
        #expect(!Guide.isWithout(wish.words))
        #expect(!Guide.plainDrafts(for: wish).legs.contains { $0.title.hasPrefix(Climb.without) })
    }

    @Test func twoPullsInADayAreOneDayWithout() throws {
        let plan = try #require(Guide.known("no sugar", from: start))
        var goal = reach(plan, 1)
        take(&goal, goal.legs[1], on: 1)
        take(&goal, goal.legs[1], on: 1)
        #expect(goal.dial(on: after(1), calendar: calendar).value == 1)
    }

    /// Real counts, lived a day at a time beside each other.
    @Test func realCountsEndByTheirDay() throws {
        var goals = try ["read 15 books", "make 3 quilts", "volunteer 50 hours"].map { climb(try #require(Guide.known($0, from: start))) }
        for day in 0...calendar.days(from: start, to: goals[0].summitOn) {
            for ask in goals.asks(on: after(day), calendar: calendar) where !ask.isDone {
                guard case .step(let leg) = ask.kind, let i = goals.firstIndex(where: { $0.id == ask.goalID }) else { continue }
                take(&goals[i], leg, on: day)
            }
        }
        for goal in goals { #expect(goal.currentLeg == nil, "\(goal.title): \(goal.numberNow)") }
    }

    @Test func aLateSlowCountCanBeFitted() throws {
        var goal = climb(try #require(Guide.known("read 15 books", from: start)))
        #expect(goal.fitted(from: after(0), calendar: calendar) == goal.legs)
        #expect(goal.isLate(on: after(250), calendar: calendar))
        goal.legs = goal.fitted(from: after(250), calendar: calendar)
        #expect(!goal.isLate(on: after(250), calendar: calendar))
    }

    @Test func aCountsDial() throws {
        let plan = try #require(Guide.known("read 15 books", from: start))
        var goal = climb(plan)
        #expect(goal.dial(on: after(0), calendar: calendar).way == .once)
        take(&goal, goal.legs[0], on: 0)
        take(&goal, goal.legs[1], on: 1)
        let dial = goal.dial(on: after(2), calendar: calendar)
        #expect((dial.value, dial.notch, dial.way) == (14, 1, .left))
        #expect((dial.words, dial.short) == ("books left", "14 left"))
    }

    @Test func aTotalsDialFollowsTheRealAmount() throws {
        var goal = climb(try #require(Guide.known("save $5,000", from: start)))
        take(&goal, goal.legs[0], on: 0)
        goal.steps.append(.init(legID: goal.legs[1].id, day: after(1), at: after(1).addingTimeInterval(60), adds: 1_200))
        let dial = goal.dial(on: after(1), calendar: calendar)
        #expect((dial.value, dial.notch) == (3_800, 100))
        #expect((dial.words, dial.text, dial.short) == ("dollars left", "3,800", "$3,800 left"))
    }

    @Test func aPlanCountsItsStretchAndProgressHoldsTheRest() throws {
        let plan = try #require(Guide.known("run a half marathon in may", from: start))
        var goal = reach(plan, 1)
        let first = goal.dial(on: after(1), calendar: calendar)
        #expect((first.value, first.words) == (Double(plan.legs[1].times), "more times"))
        take(&goal, goal.legs[1], on: 1)
        let next = goal.dial(on: after(1), calendar: calendar)
        #expect(next.value == first.value - 1)
        #expect(next.progress > first.progress)
    }

    @Test func daysWithoutCountUpAndAreNeverReset() throws {
        let plan = try #require(Guide.known("no sugar", from: start))
        var goal = reach(plan, 1)
        for day in [1, 2, 9] { take(&goal, goal.legs[1], on: day) }
        let dial = goal.dial(on: after(30), calendar: calendar)
        #expect((dial.value, dial.way, dial.notch) == (3, .done, 1))
        #expect((dial.words, dial.short) == ("days without sugar", "3 days"))
    }

    @Test func aLevelsStepDayCountsTheWeekAndItsNumberReads() throws {
        var goal = reach(try #require(Guide.known("get to 10,000 users", from: start)), 1)
        let step = goal.dial(on: after(7), calendar: calendar)
        #expect((step.words, step.way) == ("left this week", .left))
        #expect(step.value <= 5)
        goal.readings = [.init(at: after(8), value: 340)]
        let number = try #require(goal.number)
        let dial = goal.dial(for: .number(number, now: goal.numberNow), on: after(8), calendar: calendar)
        #expect((dial.value, dial.notch, dial.way) == (340, 1, .level))
        #expect((dial.words, dial.short) == ("users, going to 10,000", "340 users"))
    }

    @Test(arguments: [
        ("lose 20 pounds", 182.0, "182.0 lb", "pounds, going to 162"),
        ("get to 15% body fat", 21.4, "21.4%", "percent, going to 15"),
        ("run a 5k in 25 minutes", 1_880, "31:20", "Going to 25:00"),
    ]) func aReading(_ text: String, _ now: Double, _ short: String, _ words: String) throws {
        let goal = climb(try #require(Guide.known(text, from: start, startingAt: now)))
        let dial = goal.dial(for: .number(try #require(goal.number), now: now), on: after(0), calendar: calendar)
        #expect((dial.short, dial.words) == (short, words))
    }

    /// Every plan, at every stretch of itself.
    @Test func everyDialIsFit() {
        for text in GuideCases.all.map(\.text) + shapes.map(\.text) {
            guard let plan = Guide.known(text, from: start) else { continue }
            var goal = climb(plan)
            var before = 0.0
            for day in 0..<60 {
                if case .asks(let leg) = goal.day(after(day), calendar: calendar) { take(&goal, leg, on: day) }
                for date in [after(day), after(day + 400), after(-3)] {
                    let dial = goal.dial(on: date, calendar: calendar)
                    #expect(dial.value >= 0 && !dial.words.isEmpty && !dial.short.isEmpty, "\(text) day \(day)")
                    #expect(["behind", "overdue", " late"].allSatisfy { !dial.words.contains($0) })
                }
                let progress = goal.dial(on: after(day), calendar: calendar).progress
                #expect(progress >= before && progress <= 1, "\(text) day \(day)")
                before = progress
            }
        }
    }
}
