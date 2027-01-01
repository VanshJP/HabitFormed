import Foundation

/// A goal as a plain value, and the only place its sums are done. Views, the
/// widget, the card and the reminder all read this.
nonisolated struct Climb: Identifiable, Equatable, Sendable {
    struct Leg: Identifiable, Equatable, Sendable {
        var id = UUID()
        var title: String
        var note = ""
        /// How many times it is done, or 0 for what goes on week after week. A
        /// gated leg plans on this many, but ends at its gate.
        var times = 1
        /// Times a week, or 0 for something done once.
        var perWeek = 0
        /// The number the goal has to reach for this leg to end.
        var gate: Double?
        /// What one step adds to the goal's number.
        var adds: Double = 0
        var health: HealthKind?
        /// Days from one time to the next, when it comes round less than once a
        /// week. `perWeek` is then 1.
        var everyDays = 0

        var isOnce: Bool { perWeek == 0 }
        /// "Lift, 2 a week": never finished, only done.
        var goesOn: Bool { times == 0 && perWeek > 0 }
        var isSlow: Bool { perWeek == 1 && everyDays > 7 }
        /// How long it takes at its own pace.
        var weeks: Double { Self.weeks(times: times, perWeek: perWeek, everyDays: everyDays) }

        /// A one-off is a couple of days.
        static func weeks(times: Int, perWeek: Int, everyDays: Int) -> Double {
            if perWeek == 0 { return 0.35 }
            return perWeek == 1 && everyDays > 7 ? Double(times * everyDays) / 7 : Double(times) / Double(perWeek)
        }
    }

    struct Step: Equatable, Sendable {
        var legID: UUID
        /// The start of the day it counts for.
        var day: Date
        var at: Date
        var adds: Double = 0
    }

    struct Reading: Equatable, Sendable {
        var at: Date
        var value: Double
        /// What it is in Apple Health. Nil when it was given by hand.
        var healthID: UUID?
    }

    struct Number: Equatable, Sendable {
        var unit: String
        var start: Double
        var target: Double
        /// Nobody has said where it stands, so `start` only says which way it goes.
        var isUnsaid = false
        var goesDown: Bool { target < start }
    }

    var id = UUID()
    var title: String
    /// Its name in few words, for the mountain and the rows.
    var name: String
    var startsOn: Date
    var summitOn: Date
    /// Nobody said that day: it is only the end of the year.
    var isUndated = false
    var summitedAt: Date?
    var place = 0
    var number: Number?
    /// What of Apple Health its number is read from.
    var health: HealthNumber?
    /// The workouts a habit is logged by, which are also ways to say it.
    var workouts: WorkoutRule?
    var legs: [Leg]
    var steps: [Step] = []
    var readings: [Reading] = []
}

// MARK: - The trail

nonisolated extension Climb {
    func done(_ leg: Leg) -> Int { steps.reduce(0) { $0 + ($1.legID == leg.id ? 1 : 0) } }

    func isDone(_ leg: Leg) -> Bool {
        if summitedAt != nil { return true }
        if let gate = leg.gate { return isPast(gate) }
        return !leg.goesOn && done(leg) >= leg.times || isPassed(leg) || isOnlyTheNumber(leg)
    }

    /// The number is through a camp further on, so all before it is behind you.
    private func isPassed(_ leg: Leg) -> Bool {
        guard number != nil, let index = legs.firstIndex(where: { $0.id == leg.id }) else { return false }
        return legs[(index + 1)...].contains { $0.gate.map(isPast) ?? false }
    }

    var currentLeg: Leg? { summitedAt == nil ? legs.first { !isDone($0) } : nil }
    var isSummited: Bool { summitedAt != nil }

    /// Nothing but a number to reach: no step ends at it.
    var isOnlyNumber: Bool { number != nil && !legs.contains { $0.gate != nil } }

    /// Whether nothing is left of it. A number is reached by the number alone.
    var isReached: Bool {
        if isOnlyNumber, let number { return isPast(number.target) }
        return !legs.isEmpty && currentLeg == nil
    }

    /// The last leg when it is done once: the thing itself.
    func isSummitLeg(_ leg: Leg) -> Bool { leg.isOnce && legs.count > 1 && leg.id == legs.last?.id }

    /// How much of one leg is behind you, 0 to 1. Steps carry you toward a
    /// gate, and only the number takes you through it.
    func progress(_ leg: Leg) -> Double {
        if isDone(leg) { return 1 }
        let bySteps = Double(done(leg)) / Double(max(1, leg.times))
        guard let gate = leg.gate, let number else { return min(bySteps, 1) }
        let floor = legs.prefix { $0.id != leg.id }.last { $0.gate != nil }?.gate ?? number.start
        let byNumber = gate == floor ? 0 : (numberBest - floor) / (gate - floor)
        return max(min(bySteps, 1) * 0.9, min(max(byNumber, 0), 0.97))
    }

    /// How high up the mountain, 0 to 1, each leg as tall as it is long.
    var altitude: Double {
        if isSummited { return 1 }
        if isOnlyNumber { return reach }
        let total = legs.reduce(0) { $0 + $1.weeks }
        guard total > 0 else { return 0 }
        return legs.reduce(0) { $0 + progress($1) * $1.weeks } / total
    }

    var stepsTaken: Int { legs.reduce(0) { $0 + min(done($1), $1.gate == nil ? $1.times : .max) } }
    var stepsPlanned: Int { legs.reduce(0) { $0 + $1.times } }

    /// Where it stands in a few words: what is done, and near the top what is
    /// left. `short` leaves out what stands beside its name and goes without
    /// saying.
    func standing(short: Bool = false) -> String {
        if let summitedAt { return "Done \(summitedAt.formatted(.dateTime.month(short ? .abbreviated : .wide).day()))" }
        let nearTop = altitude >= 0.75
        if let number {
            if isUnsaid { return short ? "" : "Going to \(number.text(number.target))" }
            // It can go either way again, so nothing of it is left to go.
            if number.isAverage { return "\(number.text(numberNow, unit: false)) of \(number.text(number.target, unit: !short))" }
            // "182 of 170" says nothing, so a number coming down is what is left.
            if nearTop || number.goesDown { return toGo }
            return "\(number.text(numberNow, unit: number.isMoney)) of \(number.text(number.target, unit: !short || number.isMoney))"
        }
        if legs.count == 1, let leg = legs.first, leg.goesOn || leg.isOnce {
            // One thing to do, and nothing to count down.
            return leg.isOnce ? "" : "\(steps.count) \(steps.count == 1 ? "time" : "times")"
        }
        let left = stepsPlanned - stepsTaken
        if nearTop { return short ? "\(left) to go" : left == 1 ? "1 step to go" : "\(left) steps to go" }
        return "\(stepsTaken) of \(stepsPlanned)\(short ? "" : " steps")"
    }
}
