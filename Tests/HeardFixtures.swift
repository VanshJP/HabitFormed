import Foundation
@testable import Habit_Formed

/// Goals to speak about, and a short way to write what was heard. Every case
/// is read on Tuesday, December 29, 2026.
nonisolated enum HeardFixtures {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }

    static var today: Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: 29, hour: 12))! }

    static func leg(_ title: String, _ times: Int = 1, _ perWeek: Int = 0, gate: Double? = nil, adds: Double = 0,
                    _ health: HealthKind? = nil) -> Climb.Leg {
        .init(title: title, times: times, perWeek: perWeek, gate: gate, adds: adds, health: health)
    }

    /// `past` is how many of its first legs are behind it.
    static func goal(_ title: String, _ name: String, _ place: Int, unit: String? = nil, start: Double = 0, target: Double = 0,
                     now: Double? = nil, past: Int = 0, _ legs: [Climb.Leg]) -> Climb {
        let from = calendar.date(byAdding: .day, value: -30, to: today)!
        var climb = Climb(title: title, name: name, startsOn: from, summitOn: calendar.date(byAdding: .day, value: 200, to: today)!,
                          place: place, number: unit.map { .init(unit: $0, start: start, target: target) }, legs: legs)
        for leg in legs.prefix(past) {
            climb.steps += (0..<leg.times).map { .init(legID: leg.id, day: from, at: from.addingTimeInterval(Double($0))) }
        }
        if let now { climb.readings = [.init(at: from.addingTimeInterval(86_400), value: now)] }
        return climb
    }

    static let half = goal("Run a half marathon", "Half marathon", 0, past: 1, [
        leg("Pick your race"), leg("Run 2 miles", 12, 3, .run), leg("Run 4 miles", 15, 3, .run), leg("Run the half marathon"),
    ])
    static let books = goal("Read 24 books", "24 books", 1, unit: "books", target: 24, now: 9, past: 1, [
        leg("Pick your first book"), leg("Read for 20 minutes", 300, 7, gate: 24),
    ])
    static let weight = goal("Weigh 170 lb", "170 lb", 2, unit: "lb", start: 188, target: 170, now: 180, [
        leg("Walk for 30 minutes", 60, 5, gate: 175, .walk), leg("Cook dinner at home", 60, 5, gate: 170),
    ])
    static let savings = goal("Save $5,000", "$5,000", 3, unit: "$", target: 5_000, now: 1_200, [
        leg("Move $100 to savings", 50, 1, gate: 5_000, adds: 100),
    ])

    static let four = [half, books, weight, savings]

    static let many = four + [
        goal("Get my app to 10,000 users", "10,000 users", 4, unit: "users", target: 10_000, now: 340, [
            leg("Ask one person to try it", 10, 5, gate: 10), leg("Post where your users are", 24, 3, gate: 1_000),
        ]),
        goal("Climb Mount Rainier", "Mount Rainier", 5, [
            leg("Book a guide"), leg("Walk uphill for 30 minutes", 12, 3, .walk), leg("Hike with a 20 lb pack", 16, 2, .hike),
            leg("Climb Mount Rainier"),
        ]),
        goal("Learn Spanish", "Spanish", 6, [leg("Learn 10 words", 60, 5), leg("Talk with someone for 10 minutes", 60, 3)]),
        goal("Meditate every day", "Meditate", 7, [leg("Meditate for 5 minutes", 60, 7, .mindful)]),
        goal("Get my passport", "Passport", 8, [leg("Take the photo"), leg("Fill in the form"), leg("Mail it")]),
        goal("Do 10 pull-ups", "10 pull-ups", 9, [leg("Hang for 30 seconds", 9, 3, .strength), leg("Do 10 pull-ups")]),
        goal("Write a novel", "Novel", 10, unit: "words", target: 60_000, now: 17_500, [leg("Write 300 words", 200, 5, gate: 60_000)]),
        goal("Call my parents every week", "Call home", 11, [leg("Call home", 52, 1)]),
        goal("Quit sugar", "Less sugar", 12, [leg("Go one day without sugar", 30, 7)]),
        goal("Quit drinking", "Alcohol free", 13, [leg("Have an evening without a drink", 30, 7)]),
        goal("Go to the gym 3 times a week", "The gym", 14, [leg("Lift weights", 100, 3, .strength)]),
        goal("Learn to swim", "Swim", 15, [leg("Book a swim lesson"), leg("Swim laps", 20, 2, .swim)]),
        goal("Play guitar", "Guitar", 16, [leg("Practice chords for 15 minutes", 80, 4)]),
        goal("Cook more at home", "Cooking", 17, [leg("Cook a new recipe", 40, 2)]),
        goal("Post 100 videos", "100 videos", 18, unit: "videos", target: 100, now: 12, [leg("Post a video", 100, 3, gate: 100, adds: 1)]),
        goal("Journal every day", "Journal", 19, [leg("Write three lines about today", 100, 7)]),
        goal("Do yoga", "Yoga", 20, [leg("Stretch for 10 minutes", 60, 3, .yoga)]),
        goal("15% body fat", "15% body fat", 21, unit: "%", start: 24, target: 15, now: 22, [leg("Lift for 30 minutes", 80, 3, gate: 15)]),
        goal("Run 500 miles", "500 miles", 22, unit: "miles", target: 500, now: 40, [leg("Run 3 miles", 160, 3, gate: 500, .run)]),
        goal("Drink more water", "More water", 23, [leg("Finish a bottle of water", 100, 7)]),
        goal("Less time on my phone", "Less scrolling", 24, [leg("Leave your phone out of the bedroom", 60, 7)]),
    ]

    /// A lift and a body weight, both in pounds, and nothing to tell them apart but words.
    static let bench = goal("Bench 225", "Bench 225", 25, unit: "lb", start: 135, target: 225, now: 185, [
        leg("Bench three sets of five", 60, 2, gate: 225, .strength),
    ])
    static let lifter = [weight, bench, half, goal("Meditate every day", "Meditate", 7, [leg("Meditate for 5 minutes", 60, 7, .mindful)])]

    /// As goals are made now: a number with no steps, and one thing to do.
    static let plain = [
        goal("Lose 20 pounds", "170 lb", 0, unit: "lb", start: 190, target: 170, now: 180, []),
        goal("Get 10,000 users on my app", "10,000 users", 1, unit: "users", target: 10_000, now: 340, []),
        goal("Save $5,000", "$5,000", 2, unit: "$", target: 5_000, now: 1_200, []),
        goal("Write 60,000 words", "Novel", 3, unit: "words", target: 60_000, now: 17_500, []),
        goal("Lift for 30 minutes", "The gym", 4, [leg("Lift for 30 minutes", 0, 2, .strength)]),
        goal("Create a TikTok", "TikTok", 5, [leg("Create a TikTok", 0, 5)]),
    ]

    private static let keys = [
        "bench 225": "bench",
        "half marathon": "half", "24 books": "books", "170 lb": "weight", "$5,000": "savings", "10,000 users": "users",
        "mount rainier": "rainier", "call home": "call", "less sugar": "sugar", "alcohol free": "alcohol", "the gym": "gym",
        "10 pull-ups": "pullups", "100 videos": "videos", "15% body fat": "fat", "500 miles": "miles", "more water": "water",
        "less scrolling": "phone",
    ]

    static func key(_ climb: Climb) -> String { keys[climb.name.lowercased()] ?? climb.name.lowercased() }

    /// "books+1 half*2@1 weight=178", "-" for nothing, "?" when words were left over.
    static func render(_ heard: Heard, _ climbs: [Climb]) -> String {
        func name(_ id: UUID) -> String { climbs.first { $0.id == id }.map(key) ?? "?" }
        if let back = heard.takeBack { return back.goalID.map { "undo:" + name($0) } ?? "undo" }
        var parts = heard.entries.map { entry in
            let climb = climbs.first { $0.id == entry.goalID }!
            var text = name(entry.goalID)
            switch entry.what {
            case .step(let legID, let count, let amount):
                if legID != climb.currentLeg?.id { text += "/" + climb.legs.first { $0.id == legID }!.title.split(separator: " ").first!.lowercased() }
                if count > 1 { text += "*\(count)" }
                if let amount { text += (amount < 0 ? "" : "+") + Spoken.format(amount) }
            case .reading(let value):
                text += "=" + Spoken.format(value)
            }
            let ago = calendar.days(from: entry.day, to: today)
            return ago == 0 ? text : text + "@\(ago)"
        }.sorted()
        if heard.wish != nil { parts.append("wish") }
        let said = parts.isEmpty ? "-" : parts.joined(separator: " ")
        return heard.unplaced.isEmpty ? said : said + " ?"
    }

    /// `focus` and `last` are keys, as in `key`.
    static func read(_ text: String, _ climbs: [Climb], focus: String? = nil, last: String? = nil,
                     mode: HeardParser.Mode = .log) -> String {
        func id(_ wanted: String?) -> UUID? { climbs.first { key($0) == wanted }?.id }
        let heard = HeardParser.read(text, climbs: climbs, date: today, focus: id(focus), lastNumber: id(last), mode: mode, calendar: calendar)
        return render(heard, climbs)
    }
}
