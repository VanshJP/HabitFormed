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

    @Test(arguments: [
        ("post 100 youtube videos", "Post a YouTube video"), ("cook 50 new recipes", "Cook a new recipe"),
        ("bake 20 apple pies", "Bake an apple pie"), ("host 6 dinner parties", "Host a dinner party"),
    ]) func aCountIsOneThingManyTimes(_ text: String, _ step: String) throws {
        let plan = try #require(Guide.known(text, from: start))
        #expect(plan.legs.last?.title == step)
        #expect(plan.legs.last?.adds == 1)
        holds(plan, text)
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
}
