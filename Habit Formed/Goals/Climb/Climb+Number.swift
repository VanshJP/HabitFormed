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

    /// Nobody has said where it stands, and neither has Apple Health.
    var isUnsaid: Bool { number?.isUnsaid == true && readings.isEmpty }

    /// Where it stands is what Apple Health last had, and not what was typed.
    var isReadByItself: Bool { health?.isByItself == true && readings.max { $0.at < $1.at }?.healthID != nil }

    /// The best it has been. A camp once reached stays reached. An average is
    /// only ever what it is now.
    var numberBest: Double {
        guard let number else { return 0 }
        if number.isAverage { return numberNow }
        let all = readings.map(\.value) + [numberNow, number.start]
        return (number.goesDown ? all.min() : all.max()) ?? numberNow
    }

    /// How far it has come, 0 to 1.
    var reach: Double {
        guard let number, number.target != number.start else { return 0 }
        return min(max((numberBest - number.start) / (number.target - number.start), 0), 1)
    }

    /// "6,580 users to go".
    var toGo: String {
        guard let number, !isUnsaid else { return "" }
        return number.isAverage ? standing() : "\(number.text(abs(number.target - numberNow))) to go"
    }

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
        return lifts.contains { name.hasPrefix($0) } || legs.contains { leg in leg.gate != nil && lifts.contains { leg.title.hasPrefix($0) } }
    }

    /// What the number is, in a word: "Weight", "Users", "Saved".
    var numberName: String {
        guard let number else { return "" }
        if number.isMoney { return number.goesDown ? "Owed" : "Saved" }
        if number.isTime { return "Time" }
        switch number.unit {
        case "lb", "kg": return isLift ? name : "Weight"
        case Number.average: return "Sleep"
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
}
