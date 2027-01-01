import Foundation

/// What a goal's number is, going by what Apple Health has.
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

    /// Where it stands when nobody said, from however long ago.
    static func start(_ sample: Sample, for climb: Climb) -> Sample? { climb.number.map { isLikely(sample.value, $0) } == true ? sample : nil }

    // MARK: - What adds up

    /// What a reading that adds up goes by: it is no one sample in Health.
    static let totalID = UUID(uuidString: "00000000-0000-0000-0000-00000000007A")!
    /// A night begins at six, this many hours before the day it is counted for.
    static let evening = 6
    /// Less than this is a nap on a day when nothing saw the night.
    private static let least = 2.0

    /// The hours slept a night, on average, to the tenth. A night is of the day it
    /// ends on, what a watch and a phone both saw counts once, and one that nothing
    /// saw is left out.
    static func night(of asleep: [DateInterval], since first: Date, now: Date, calendar: Calendar = .current) -> Double? {
        let first = calendar.startOfDay(for: first), last = calendar.startOfDay(for: now)
        var nights: [Date: Double] = [:], end = Date.distantPast
        for part in asleep.sorted(by: { $0.start < $1.start }) where part.end > end {
            let start = max(part.start, end)
            let night = calendar.startOfDay(for: calendar.date(byAdding: .hour, value: evening, to: start) ?? start)
            if night >= first, night <= last { nights[night, default: 0] += part.end.timeIntervalSince(start) / 3_600 }
            end = part.end
        }
        let slept = nights.values.filter { $0 >= least }
        return slept.isEmpty ? nil : (slept.reduce(0, +) / Double(slept.count) * 10).rounded() / 10
    }

    /// Someone else on the scale, half as heavy, would have a goal reached for
    /// good.
    private static func isLikely(_ value: Double, _ number: Climb.Number) -> Bool {
        value >= min(number.start, number.target) / 2 && value <= max(number.start, number.target) * 2
    }
}
