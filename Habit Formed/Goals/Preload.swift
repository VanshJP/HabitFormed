import Foundation
import SwiftData

/// The sheet for 2027, there from the first time the app is opened: the goals on the
/// goals page, and as habits what comes round every week: flossing from it, and cardio
/// and strength training, which workouts log. They are written out, and not read from their words, so that each is just what was
/// meant. Done once: one that is deleted stays deleted.
enum Preload {
    private static let key = "preload.2027"
    static let year = 2027

    static func run() {
        guard !Demo.isOn, !Demo.isTesting, !UserDefaults.standard.bool(forKey: key) else { return }
        fill()
        UserDefaults.standard.set(true, forKey: key)
    }

    /// Adds those that are not there already, after any others.
    static func fill() {
        let there = Store.goals(), titles = Set(there.map { $0.title.lowercased() })
        var place = (there.map(\.place).max() ?? -1) + 1
        for square in sheet where !titles.contains(square.title.lowercased()) {
            guard !there.contains(where: { $0.hasNumber && $0.unit == square.number?.unit && $0.numberTarget == square.number?.target }) else { continue }
            Goal.add(square.plan, startsOn: day(1, 1), place: place, health: square.health, isUnsaid: true)
            place += 1
        }
        Store.didChange()
        if !HabitStore.isBroken { fillHabits() }
    }

    /// What is done every week. Whatever they are called there, one of each is enough.
    private static func fillHabits() {
        if !HabitStore.habits().contains(where: { $0.title.localizedCaseInsensitiveContains("floss") }) { Adding.habit(weekly("Floss", 2)) }
        // "Gym" and "Run" were slid until now.
        for habit in HabitStore.habits() where habit.trackKind == .manual && habit.endedOn == nil { habit.workouts = HabitGuess.read(habit.title).workouts }
        for (title, base) in [("Cardio", WorkoutRule.Base.cardio), ("Strength training", .strength)]
            where !HabitStore.habits().contains(where: { $0.workouts?.base == base }) { Adding.habit(weekly(title, 3)) }
        try? HabitStore.context.save()
    }

    private static func weekly(_ title: String, _ times: Int) -> Plan {
        Plan(title: title, name: title, summitOn: day(12, 31), legs: [.init(title: title, times: 0, perWeek: times)])
    }

    static func day(_ month: Int, _ day: Int) -> Date { DayKey.date(year * 10_000 + month * 100 + day) }

    struct Square {
        var title: String
        /// In few words, as its tile has it.
        var name: String
        var number: Climb.Number?
        var health: HealthNumber?
        /// What is done for it. None for a number, which is given or read.
        var leg: Climb.Leg?
        /// It can only be said on the last day of the year.
        var isLast = false

        var plan: Plan { Plan(title: title, name: name, summitOn: Preload.day(12, 31), saysDay: isLast, number: number, legs: leg.map { [$0] } ?? []) }

        static func once(_ title: String, _ name: String, isLast: Bool = false) -> Square {
            Square(title: title, name: name, leg: .init(title: title), isLast: isLast)
        }

        /// `start` only says which way it goes, until the first number is given.
        static func number(_ title: String, _ name: String, _ unit: String, from start: Double = 0, to target: Double, health: HealthNumber? = nil) -> Square {
            Square(title: title, name: name, number: .init(unit: unit, start: start, target: target), health: health)
        }

        /// Each one is a press, about as often as makes the year.
        static func count(_ title: String, _ name: String, _ unit: String, _ target: Int, each: String) -> Square {
            Square(title: title, name: name, number: .init(unit: unit, start: 0, target: Double(target)),
                   leg: .init(title: each, times: target, perWeek: 1, gate: Double(target), adds: 1, everyDays: 360 / target))
        }
    }

    /// Row by row. The middle one was free.
    static let sheet: [Square] = [
        .once("Build a keyboard", "Keyboard"),
        .once("Keep a plant alive", "Plant", isLast: true),
        .number("VO2 max of 50", "VO2 max", Climb.Number.vo2, from: 40, to: 50, health: .vo2),
        .number("Bench 225 lb", "Bench", "lb", from: 135, to: 225),
        Square(title: "1 month without caffeine", name: "Caffeine", leg: .init(title: "A day without caffeine", times: 30, perWeek: 7)),
        .count("Learn 3 songs on piano", "Piano", "songs", 3, each: "Learn a song on piano"),
        .count("Read 20 books", "20 books", "books", 20, each: "Finish a book"),
        .once("Do a muscle up", "Muscle up"),
        .once("Run a half marathon", "Half marathon"),
        .once("Ride a horse", "Horse"),
        .count("Learn 2 songs on guitar", "Guitar", "songs", 2, each: "Learn a song on guitar"),
        .once("Finish a Hyrox", "Hyrox"),
        .once("Enter a pickleball tournament", "Pickleball"),
        .number("Average 7 hours of sleep", "Sleep", Climb.Number.average, to: 7, health: .sleep),
        .number("Walk 3 million steps", "3 million steps", "steps", to: 3_000_000, health: .steps),
        .number("10,000 users/downloads", "10,000 users", "users", to: 10_000),
        .number("Sharp score of 140", "Sharp score", "", from: 100, to: 140),
        .number("Get to 15% body fat", "15% body fat", "%", from: 22, to: 15, health: .fat),
        .once("Go to a soccer match", "Soccer match"),
        .count("Try 15 new restaurants", "15 restaurants", "restaurants", 15, each: "Try a new restaurant"),
        .once("Hike a mountain", "Hike a mountain"),
        .once("Go to a comedy show", "Comedy show"),
        .once("Visit a new country", "New country"),
    ]
}

#if DEBUG
extension Preload {
    /// For `-demo sheet`. `-lived 1` has numbers given and read, and a little done.
    static func show() {
        fill()
        guard UserDefaults.standard.bool(forKey: "lived") else { return }
        UserDefaults.standard.set(true, forKey: Setting.healthNumbersIsOn)
        let numbers: [String: [Double]] = ["VO2 max of 50": [43.1, 43.6], "Bench 225 lb": [185], "Average 7 hours of sleep": [6.8], "Walk 3 million steps": [3_204, 12_431],
                                           "10,000 users/downloads": [3_380, 3_420], "Sharp score of 140": [121], "Get to 15% body fat": [19.8, 19.4]]
        for goal in Store.goals() {
            for (i, value) in (numbers[goal.title] ?? []).reversed().enumerated() {
                goal.record(value, at: .now.addingTimeInterval(-86_400 * Double(i)), healthID: goal.health == nil ? nil : UUID())
            }
            if ["Read 20 books", "Build a keyboard", "1 month without caffeine"].contains(goal.title), let leg = goal.trail.first { goal.check(leg.id) }
        }
        Store.didChange()
    }
}
#endif
