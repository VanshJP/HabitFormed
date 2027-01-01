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
        #expect(Guide.goal(text, from: start)?.legs.last?.title == step)
    }

    @Test func quittingAJobIsNotDaysWithout() {
        let wish = Guide.read("quit my job", from: start)
        #expect(!Guide.isWithout(wish.words))
        #expect(Guide.goal("quit my job", from: start)?.legs.contains { $0.title.hasPrefix(Climb.without) } == false)
    }
}
