import Foundation

// MARK: - The number

nonisolated extension Climb {
    /// Where the number stands: the last reading, plus what steps added since.
    var numberNow: Double {
        guard let number else { return 0 }
        let last = readings.max { $0.at < $1.at }
        let since = last?.at ?? .distantPast
        return (last?.value ?? number.start) + steps.filter { $0.at > since }.reduce(0) { $0 + $1.adds }
    }

    /// The best it has been. A camp once reached stays reached.
    var numberBest: Double {
        guard let number else { return 0 }
        let all = readings.map(\.value) + [numberNow, number.start]
        return (number.goesDown ? all.min() : all.max()) ?? numberNow
    }

    /// How far it has come, 0 to 1.
    var reach: Double {
        guard let number, number.target != number.start else { return 0 }
        return min(max((numberBest - number.start) / (number.target - number.start), 0), 1)
    }

    /// "6,580 users to go".
    var toGo: String { number.map { "\($0.text(abs($0.target - numberNow))) to go" } ?? "" }

    func isPast(_ gate: Double) -> Bool {
        number?.goesDown == true ? numberBest <= gate : numberBest >= gate
    }

    /// Whether anyone but you can say where the number is: a weight, not a
    /// count of books. It can be given on any day.
    var isGivenByHand: Bool {
        number != nil && legs.last { $0.gate != nil }.map { $0.adds == 0 } ?? !legs.contains { $0.adds != 0 }
    }

    /// "Weigh in and write it down": a step that was only ever the number, and
    /// that was given when the goal was made. Its instrument is the scale.
    func isOnlyTheNumber(_ leg: Leg) -> Bool {
        guard number != nil, leg.isOnce, leg.gate == nil else { return false }
        let title = leg.title.lowercased()
        return ["weigh in", "weigh yourself", "weigh myself", "write down a measure"].contains { title.hasPrefix($0) }
    }

    /// A weight on a bar and not your own.
    var isLift: Bool {
        let lifts = ["Bench", "Squat", "Deadlift", "Press"]
        return legs.contains { leg in leg.gate != nil && lifts.contains { leg.title.hasPrefix($0) } }
    }

    /// What the number is, in a word: "Weight", "Users", "Saved".
    var numberName: String {
        guard let number else { return "" }
        if number.isMoney { return number.goesDown ? "Owed" : "Saved" }
        if number.isTime { return "Time" }
        switch number.unit {
        case "lb", "kg": return isLift ? name : "Weight"
        case "%": return title.lowercased().contains("fat") || name.lowercased().contains("fat") ? "Body fat" : name
        case "", "bpm", "points": return name
        default: return number.unit.firstUppercased
        }
    }

    /// Whether the goal's number has to be given by hand now.
    var needsReadings: Bool {
        if isOnlyNumber { return isGivenByHand && !isSummited }
        return number != nil && currentLeg.map { $0.gate != nil && $0.adds == 0 } ?? false
    }

    /// Asked for a week after it was last given, never sooner.
    func wantsNumber(on day: Date, calendar: Calendar = .current) -> Bool {
        guard needsReadings, hasStarted(on: day, calendar: calendar) else { return false }
        let last = readings.map(\.at).max() ?? startsOn
        return calendar.days(from: last, to: day) >= 7
    }
}
