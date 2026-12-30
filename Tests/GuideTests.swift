import Foundation
import Testing
@testable import Habit_Formed

private let calendar = Calendar.current
private let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 29, hour: 12))!

private func stamp(_ date: Date) -> String {
    let parts = calendar.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
}

private func climb(_ plan: Plan) -> Climb {
    Climb(title: plan.title, name: plan.name, startsOn: start, summitOn: plan.summitOn, number: plan.number, legs: plan.legs)
}

/// What every plan must hold to, whatever wrote it.
func holds(_ plan: Plan, _ label: String, underway: Bool = false) {
    let days = calendar.days(from: start, to: plan.summitOn)
    #expect((1...7).contains(plan.legs.count), "\(label): \(plan.legs.count) legs")
    #expect(!plan.name.isEmpty, "\(label)")
    for leg in plan.legs {
        #expect(!leg.title.isEmpty && leg.title.count <= (leg.title.hasPrefix(Climb.without) ? 29 : 26), "\(label): \(leg.title)")
        #expect(leg.note.count <= 48, "\(label): \(leg.note)")
        #expect(!"\(leg.title)\(leg.note)".contains { "—–".contains($0) }, "\(label): dash in \(leg.title)")
        #expect(!leg.title.hasSuffix("."), "\(label): \(leg.title)")
        #expect(leg.times >= 1 && (0...7).contains(leg.perWeek), "\(label): \(leg.title) x\(leg.times)")
    }
    // A weight starts on the scale, which is quick, whatever its first step is.
    let isWeighed = ["lb", "kg", "%"].contains(plan.number?.unit) && climb(plan).isGivenByHand
    if let first = plan.legs.first, !underway, !isWeighed { #expect(first.perWeek == 0 || first.times <= 30, "\(label): starts long") }
    if days > 7 {
        #expect(!climb(plan).isLate(on: start), "\(label): late at \(days) days")
    }
    if let number = plan.number {
        let gates = plan.legs.compactMap(\.gate)
        #expect(gates == gates.sorted(by: number.goesDown ? (>) : (<)), "\(label): gates \(gates)")
        #expect(gates.last == number.target, "\(label): ends at \(gates.last ?? -1), not \(number.target)")
        #expect(gates.allSatisfy { number.goesDown ? $0 < number.start : $0 > number.start }, "\(label): a camp already passed")
        for leg in plan.legs where leg.adds > 0 && leg.perWeek > 0 {
            let steps = plan.legs.reduce(0) { $0 + $1.adds * Double($1.times) }
            #expect(number.start + steps >= number.target, "\(label): steps add only \(steps)")
        }
    }
}

@Suite struct GuideTests {
    @Test(arguments: GuideCases.all) func reads(_ item: GuideCase) throws {
        #expect(Guide.trail(for: Guide.read(item.text, from: start))?.id == item.trail)
        let plan = try #require(Guide.known(item.text, from: start))
        #expect(stamp(plan.summitOn) == item.day)
        if let number = item.number { #expect(plan.number?.target == number) }
        if let name = item.name { #expect(plan.name == name) }
        holds(plan, item.text)
    }

    @Test(arguments: GuideCases.unknown) func leavesAlone(_ text: String) {
        #expect(Guide.known(text, from: start) == nil)
    }

    @Test(arguments: [3, 7, 10, 21, 42, 90, 180, 368, 730]) func holdsAtEverySpan(days: Int) {
        let day = calendar.date(byAdding: .day, value: days, to: start)!
        for item in GuideCases.all {
            guard let plan = Guide.known(item.text, from: start) else { continue }
            holds(Guide.fit(plan, to: day, from: start), "\(item.text) in \(days)")
        }
    }

    @Test func fittingBringsBackWhatAShortTimeDropped() throws {
        let plan = try #require(Guide.known("run a half marathon in may", from: start))
        let short = Guide.fit(plan, to: calendar.date(byAdding: .day, value: 21, to: start)!, from: start)
        #expect(short.legs.count < plan.legs.count)
        let again = Guide.fit(short, to: plan.summitOn, from: start)
        #expect(again.legs.map(\.title) == plan.legs.map(\.title))
        #expect(again.legs.map(\.times) == plan.legs.map(\.times))
    }

    @Test func aRemovedStepStaysRemoved() throws {
        var plan = try #require(Guide.known("run a half marathon in may", from: start))
        plan.legs.remove(at: 1)
        let later = calendar.date(byAdding: .day, value: 14, to: plan.summitOn)!
        #expect(Guide.fit(plan, to: later, from: start, keepsLegs: true).legs.map(\.title) == plan.legs.map(\.title))
    }

    @Test(arguments: [
        ("post 100 youtube videos", "Post a YouTube video"), ("cook 50 new recipes", "Cook a new recipe"),
        ("bake 20 apple pies", "Bake an apple pie"), ("host 6 dinner parties", "Host a dinner party"),
    ]) func aCountIsOneThingManyTimes(_ text: String, _ step: String) throws {
        let plan = try #require(Guide.known(text, from: start))
        #expect(plan.legs.last?.title == step)
        #expect(plan.legs.last?.adds == 1)
        let rushed = Guide.fit(plan, to: calendar.date(byAdding: .day, value: 10, to: start)!, from: start)
        holds(rushed, "\(text) in 10 days")
        holds(plan, text)
    }

    @Test func savingsFollowTheDay() throws {
        let plan = try #require(Guide.known("save $5k", from: start))
        #expect(plan.legs.last?.title == "Move $100 to savings")
        let half = Guide.fit(plan, to: calendar.date(byAdding: .day, value: 180, to: start)!, from: start)
        #expect(half.legs.last?.title == "Move $200 to savings")
    }

    @Test func aStartingNumberIsUsed() throws {
        let plan = try #require(Guide.known("get to 170 lb", from: start, startingAt: 182))
        #expect(plan.number == .init(unit: "lb", start: 182, target: 170))
        #expect(plan.asksStart)
        let users = try #require(Guide.known("10k users", from: start, startingAt: 340))
        #expect(users.legs.compactMap(\.gate) == [1_000, 10_000])
    }

    @Test(arguments: [0, 1, 169, 170, 171, 10_000, 1e15, -5, .infinity, .nan])
    func anyStartingNumberIsSafe(_ number: Double) {
        for text in ["get to 170 lb", "lose 20 pounds", "bench 225", "10k users", "save $5k", "15% body fat", "read 24 books", "run 500 miles"] {
            guard let plan = Guide.known(text, from: start, startingAt: number) else { continue }
            holds(plan, "\(text) from \(number)", underway: true)
        }
    }

    @Test func everyKeystrokeIsSafe() {
        let odd = ["999999999999999999999 users", "in 999 years", "save $0", "13/45", "february 31", "🏔️", "a a a a", "2027"]
        for text in GuideCases.all.map(\.text) + odd {
            for end in text.indices { _ = Guide.known(String(text[...end]), from: start) }
        }
    }

    @Test func theModelIsNotTrusted() throws {
        let wish = Guide.read("give a talk", from: start)
        let outline = try #require(Guide.outline([
            ("1. Draft the talk — slowly.", 9), ("Draft the talk, slowly", 2), ("", 1),
            (String(repeating: "x", count: 90), 3), ("Choose a topic", 3),
        ], for: wish))
        #expect(outline.legs.map(\.title) == ["Say what done looks like", "Draft the talk, slowly", "Choose a topic"])
        #expect(outline.legs.allSatisfy { $0.perWeek <= 7 && $0.note.isEmpty })
        #expect(Guide.outline([("Only one", 1)], for: wish) == nil)
    }

    @Test(arguments: ["be happier", "fix up the garage", "stop biting my nails", "make 3 quilts", "x", ""])
    func thePlainTrailSuitsAnything(_ text: String) {
        let wish = Guide.read(text, from: start)
        let outline = Guide.plainDrafts(for: wish)
        let legs = Guide.legs(outline.legs, days: 368, style: outline.style)
        holds(Plan(title: wish.title, name: outline.name, summitOn: wish.summitOn, legs: legs), text)
    }

    @Test func anythingGetsAPlanInTime() async {
        let began = Date.now
        let plan = await Guide.plan("Keep a sourdough starter going", from: start)
        #expect(Date.now.timeIntervalSince(began) < 9)
        holds(plan, "model")
    }

    @Test func theEndOfTheMonthIsThisMonth() {
        let calendar = Calendar.current
        func end(_ text: String, _ y: Int, _ m: Int, _ d: Int) -> DateComponents {
            let start = calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 10))!
            return calendar.dateComponents([.year, .month, .day], from: Guide.read(text, from: start).summitOn)
        }
        #expect(end("finish my taxes by the end of the month", 2026, 12, 29) == DateComponents(year: 2026, month: 12, day: 31))
        #expect(end("finish my taxes by the end of the month", 2027, 1, 31) == DateComponents(year: 2027, month: 2, day: 28))
        #expect(end("finish my taxes by the end of next month", 2026, 12, 29) == DateComponents(year: 2027, month: 1, day: 31))
    }

    @Test func aDayMovedAwayAndBackKeepsTheTrail() throws {
        let start = Calendar.current.date(from: DateComponents(year: 2027, month: 1, day: 4))!
        func after(_ days: Int) -> Date { Calendar.current.date(byAdding: .day, value: days, to: start)! }
        let outline = Guide.Outline(name: "Juggling", style: .fills, legs: [
            .once("Find three balls"), .often("Juggle for 5 minutes", 12, 3), .often("Juggle for 10 minutes", 24, 3),
        ])
        var plan = Plan(title: "Juggle zzyx", name: "Juggling", summitOn: after(20), legs: [], outline: outline)
        plan = Guide.fit(plan, to: after(20), from: start)
        plan = Guide.fit(plan, to: after(360), from: start)
        #expect(plan.legs.map(\.title) == outline.legs.map(\.title))
        #expect(plan.legs.reduce(0) { $0 + $1.weeks } > 48)
    }
}
