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

    func isPast(_ gate: Double) -> Bool {
        number?.goesDown == true ? numberBest <= gate : numberBest >= gate
    }

    /// Whether the goal's number has to be given by hand.
    var needsReadings: Bool {
        number != nil && currentLeg.map { $0.gate != nil && $0.adds == 0 } ?? false
    }

    /// Asked for a week after it was last given, never sooner.
    func wantsNumber(on day: Date, calendar: Calendar = .current) -> Bool {
        guard needsReadings, hasStarted(on: day, calendar: calendar) else { return false }
        let last = readings.map(\.at).max() ?? startsOn
        return calendar.days(from: last, to: day) >= 7
    }
}
