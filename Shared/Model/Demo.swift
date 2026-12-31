import Foundation
import SwiftData

/// Sample years for looking at the app, kept in memory so the real store is
/// never touched. Launch with `-demo year` (eight goals), `new` (one, day one),
/// `plans` (fourteen from when a goal came with steps), `many` (all of those),
/// `crowd` (twice that), a number for that many, `done` (today's steps taken)
/// or `empty`. Add `-open new`, `share`, `goal`, `number`,
/// `reached` or `listen` to start on that screen, with `-goal 2` for the third. Debug
/// builds only.
enum Demo {
    static var opens: String? { isOn ? UserDefaults.standard.string(forKey: "open") : nil }
    /// `-words "run a half marathon"` types a new goal, `-plan 1` goes on from it,
    /// and `-speak "I want to run a half marathon"` says it.
    static var words: String? { isOn ? UserDefaults.standard.string(forKey: "words") : nil }
    static var goalIndex: Int { UserDefaults.standard.integer(forKey: "goal") }

    static let name: String? = {
        #if DEBUG
        UserDefaults.standard.string(forKey: "demo")
        #else
        nil
        #endif
    }()

    static var isOn: Bool { name != nil }

    /// Tests run inside the app, and write to memory too.
    static var isTesting: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        #else
        false
        #endif
    }

    static func fill(_ context: ModelContext) {
        guard let name, name != "empty" else { return }
        let chosen = switch name {
        case "new": Array(samples.prefix(1))
        case "plans": plans
        case "many": samples + plans
        case "crowd": samples + plans + samples + plans
        default: Array((samples + plans + samples + plans).prefix(Int(name) ?? samples.count))
        }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        var ids: [String: UUID] = [:]
        for (i, sample) in chosen.enumerated() {
            let ago = name == "new" ? 0 : sample.weeksAgo * 7
            let start = calendar.date(byAdding: .day, value: -ago, to: today) ?? today
            let end = calendar.date(byAdding: .day, value: sample.weeksLeft * 7, to: today) ?? today
            let goal = Goal(title: sample.title, name: sample.name, startsOn: start, summitOn: end)
            goal.place = i
            ids[sample.title] = goal.id
            goal.partOf = sample.partOf.flatMap { ids[$0] }
            if let number = sample.number {
                goal.hasNumber = true
                goal.unit = number.unit
                goal.numberStart = number.start
                goal.numberTarget = number.target
            }
            context.insert(goal)
            for (order, value) in sample.legs.enumerated() {
                let leg = Leg(value, order: order)
                context.insert(leg)
                leg.goal = goal
            }
            guard ago > 0 else { continue }
            if let reading = sample.reading, let number = sample.number {
                // With no steps it was given every week, on its way to where it is.
                for week in 1..<(sample.legs.isEmpty ? max(sample.weeksAgo, 1) : 1) {
                    let way = pow(Double(week) / Double(sample.weeksAgo), number.goesDown ? 1 : 1.6)
                    let at = calendar.date(byAdding: .day, value: week * 7 - sample.readAgo - ago, to: today) ?? today
                    goal.record(((number.start + (reading - number.start) * way) * 10).rounded() / 10, at: at)
                }
                goal.record(reading, at: calendar.date(byAdding: .day, value: -sample.readAgo, to: today) ?? today)
            }
            // Lived through a day at a time. What is done three times a week
            // falls on any of its days.
            var dice = Dice(seed: i + 3)
            for day in 0..<ago {
                guard let date = calendar.date(byAdding: .day, value: day, to: start),
                      case .asks(let leg) = goal.climb.day(date),
                      dice.roll() < (leg.isOnce || leg.isSlow ? 0.83 : min(0.83, Double(leg.perWeek) / 5)) else { continue }
                goal.check(leg.id, on: date, at: date.addingTimeInterval(36_000))
            }
        }
        if name == "done" { finishDay(context) }
        try? context.save()
    }

    private static func finishDay(_ context: ModelContext) {
        let goals = (try? context.fetch(FetchDescriptor<Goal>())) ?? []
        for ask in goals.map(\.climb).asks(on: .now) where !ask.isDone {
            guard let goal = goals.first(where: { $0.id == ask.goalID }) else { continue }
            switch ask.kind {
            case .step(let leg): goal.check(leg.id)
            case .number(_, let now): goal.record(now)
            }
        }
    }

    private struct Sample {
        var title: String
        var name: String
        var weeksAgo: Int
        var weeksLeft: Int
        var number: Climb.Number?
        var reading: Double?
        /// Days since. A week is long enough to be asked again.
        var readAgo = 3
        var legs: [Climb.Leg] = []
        /// The title of the goal it is for, which is before it.
        var partOf: String?
    }

    /// As they are made today: a number, or one thing to do.
    private static let samples: [Sample] = [
        Sample(title: "Lose 20 pounds", name: "20 pounds", weeksAgo: 8, weeksLeft: 20,
               number: .init(unit: "lb", start: 192, target: 172), reading: 182.4, readAgo: 2),
        Sample(title: "Lift for 30 minutes", name: "Lift for 30 minutes", weeksAgo: 8, weeksLeft: 52, legs: [
            .init(title: "Lift for 30 minutes", times: 0, perWeek: 2, health: .strength),
        ], partOf: "Lose 20 pounds"),
        Sample(title: "Get 10,000 users on my app", name: "10,000 users", weeksAgo: 9, weeksLeft: 40,
               number: .init(unit: "users", start: 0, target: 10_000), reading: 3_420),
        Sample(title: "Create a TikTok", name: "Create a TikTok", weeksAgo: 6, weeksLeft: 52, legs: [
            .init(title: "Create a TikTok", times: 0, perWeek: 5),
        ], partOf: "Get 10,000 users on my app"),
        Sample(title: "Meditate", name: "Meditate", weeksAgo: 12, weeksLeft: 52, legs: [
            .init(title: "Meditate", times: 0, perWeek: 7, health: .mindful),
        ]),
        Sample(title: "Run a half marathon", name: "Half marathon", weeksAgo: 7, weeksLeft: 19, legs: [.init(title: "Run a half marathon")]),
        Sample(title: "Run 4 miles", name: "Run 4 miles", weeksAgo: 7, weeksLeft: 52, legs: [
            .init(title: "Run 4 miles", times: 0, perWeek: 3, health: .run),
        ], partOf: "Run a half marathon"),
        Sample(title: "Read 24 books", name: "24 books", weeksAgo: 20, weeksLeft: 30,
               number: .init(unit: "books", start: 0, target: 24), reading: 9, legs: [
            .init(title: "Finish a book", times: 24, perWeek: 1, gate: 24, adds: 1, everyDays: 14),
        ]),
    ]

    /// As they were when a goal came with steps.
    private static let plans: [Sample] = [
        Sample(title: "Run a half marathon", name: "Half marathon", weeksAgo: 7, weeksLeft: 14, legs: [
            .init(title: "Pick your race"),
            .init(title: "Run 2 miles", note: "Slow enough to talk", times: 12, perWeek: 3, health: .run),
            .init(title: "Run 4 miles", note: "One a week can be longer", times: 15, perWeek: 3, health: .run),
            .init(title: "Run 6 miles", times: 15, perWeek: 3, health: .run),
            .init(title: "Run 9 miles", times: 9, perWeek: 3, health: .run),
            .init(title: "Run the half marathon"),
        ]),
        Sample(title: "Meditate every day", name: "Meditate", weeksAgo: 12, weeksLeft: 30, legs: [
            .init(title: "Meditate for 5 minutes", times: 60, perWeek: 7, health: .mindful),
            .init(title: "Meditate for 10 minutes", times: 200, perWeek: 7, health: .mindful),
        ]),
        Sample(title: "Weigh 170 lb", name: "170 lb", weeksAgo: 8, weeksLeft: 20,
               number: .init(unit: "lb", start: 188, target: 170), reading: 182.4, readAgo: 8, legs: [
            .init(title: "Walk for 30 minutes", times: 60, perWeek: 5, gate: 179, health: .walk),
            .init(title: "Cook dinner at home", times: 60, perWeek: 5, gate: 170),
        ]),
        Sample(title: "Climb Mount Rainier", name: "Mount Rainier", weeksAgo: 0, weeksLeft: 26, legs: [
            .init(title: "Book a guide"),
            .init(title: "Walk uphill for 30 minutes", times: 12, perWeek: 3, health: .walk),
            .init(title: "Hike with a 20 lb pack", times: 16, perWeek: 2, health: .hike),
            .init(title: "Hike with a 40 lb pack", times: 16, perWeek: 2, health: .hike),
            .init(title: "Climb Mount Rainier"),
        ]),
        Sample(title: "Get my app to 10,000 users", name: "10,000 users", weeksAgo: 9, weeksLeft: 40,
               number: .init(unit: "users", start: 0, target: 10_000), reading: 340, legs: [
            .init(title: "Ask one person to try it", times: 10, perWeek: 5, gate: 10),
            .init(title: "Post where your users are", times: 24, perWeek: 3, gate: 100),
            .init(title: "Ship one thing users asked for", times: 30, perWeek: 2, gate: 1_000),
            .init(title: "Tell one story about it", times: 45, perWeek: 3, gate: 10_000),
        ]),
        Sample(title: "Read 24 books", name: "24 books", weeksAgo: 20, weeksLeft: 30,
               number: .init(unit: "books", start: 0, target: 24), reading: 9, legs: [
            .init(title: "Finish a book", note: "About 20 pages a day", times: 24, perWeek: 1, gate: 24, adds: 1, everyDays: 14),
        ]),
        Sample(title: "Save $5,000", name: "$5,000", weeksAgo: 30, weeksLeft: 20,
               number: .init(unit: "$", start: 0, target: 5_000), legs: [
            .init(title: "Move $100 to savings", times: 50, perWeek: 1, gate: 5_000, adds: 100),
        ]),
        Sample(title: "Learn Spanish", name: "Spanish", weeksAgo: 5, weeksLeft: 45, legs: [
            .init(title: "Learn 10 words", times: 60, perWeek: 5),
            .init(title: "Talk with someone for 10 minutes", times: 60, perWeek: 3),
        ]),
        Sample(title: "Get my passport", name: "Passport", weeksAgo: 1, weeksLeft: 6, legs: [
            .init(title: "Take the photo"),
            .init(title: "Fill in the form"),
            .init(title: "Mail it"),
        ]),
        Sample(title: "Do 10 pull-ups", name: "10 pull-ups", weeksAgo: 6, weeksLeft: 12, legs: [
            .init(title: "Hang for 30 seconds", times: 9, perWeek: 3, health: .strength),
            .init(title: "Lower yourself slowly 5 times", times: 12, perWeek: 3, health: .strength),
            .init(title: "Do pull-ups in sets of 3", times: 18, perWeek: 3, health: .strength),
            .init(title: "Do 10 pull-ups"),
        ]),
        Sample(title: "Write a novel", name: "Novel", weeksAgo: 11, weeksLeft: 30,
               number: .init(unit: "words", start: 0, target: 60_000), reading: 17_500, legs: [
            .init(title: "Write 300 words", times: 200, perWeek: 5, gate: 60_000),
        ]),
        Sample(title: "Call my parents every week", name: "Call home", weeksAgo: 16, weeksLeft: 36, legs: [
            .init(title: "Call home", times: 52, perWeek: 1),
        ]),
        Sample(title: "Quit sugar", name: "Sugar", weeksAgo: 4, weeksLeft: 20, legs: [
            .init(title: "A day without sugar", times: 30, perWeek: 7),
            .init(title: "A day without sugar or alcohol", times: 60, perWeek: 7),
        ]),
        Sample(title: "Get to 15% body fat", name: "15% body fat", weeksAgo: 6, weeksLeft: 24,
               number: .init(unit: "%", start: 24, target: 15), reading: 21.4, legs: [
            .init(title: "Lift weights", times: 60, perWeek: 3, gate: 19, health: .strength),
            .init(title: "Cook dinner at home", times: 60, perWeek: 5, gate: 15),
        ]),
    ]
}

/// The same throws every time.
nonisolated private struct Dice {
    private var state: UInt64
    init(seed: Int) { state = UInt64(truncatingIfNeeded: seed) &* 0x9E37_79B9_7F4A_7C15 }

    mutating func roll() -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(state >> 40) / Double(1 << 24)
    }
}
