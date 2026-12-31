import Foundation

/// Which weigh-ins in Apple Health a goal's number is read from.
nonisolated enum HealthReadings {
    struct Sample: Equatable, Sendable {
        var id: UUID
        var at: Date
        /// In the goal's own unit.
        var value: Double
    }

    /// The last of each day since the goal was made. A day given by hand stays as
    /// it was given, and nothing is written twice.
    static func due(_ samples: [Sample], for climb: Climb, since made: Date, now: Date, calendar: Calendar = .current) -> [Sample] {
        guard let number = climb.number, !climb.isSummited else { return [] }
        let from = max(made, climb.startsOn)
        let theirs = samples.filter { $0.at >= from && $0.at <= now && isLikely($0.value, number) }
        return Dictionary(grouping: theirs) { calendar.startOfDay(for: $0.at) }.compactMap { day, samples in
            guard let last = samples.max(by: { $0.at < $1.at }) else { return nil }
            let held = climb.readings.filter { calendar.isDate($0.at, inSameDayAs: day) }
            return held.contains { $0.healthID == nil || $0.at >= last.at } ? nil : last
        }
        .sorted { $0.at < $1.at }
    }

    /// Someone else on the scale, half as heavy, would have a goal reached for
    /// good.
    private static func isLikely(_ value: Double, _ number: Climb.Number) -> Bool {
        value >= min(number.start, number.target) / 2 && value <= max(number.start, number.target) * 2
    }
}
