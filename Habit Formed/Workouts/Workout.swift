import Foundation

/// One workout as Apple Health has it, as plain values.
nonisolated struct Workout: Identifiable, Equatable, Sendable {
    var id = UUID()
    var kind: WorkoutKind
    var start: Date
    var end: Date
    /// Without its pauses.
    var minutes: Double
}

/// What the workouts change in a habit's logs. It has one log a day, and a workout is
/// that log when there is none.
nonisolated enum WorkoutLogs {
    struct Log: Equatable, Sendable {
        /// The start of its day.
        var day: Date
        var workout: UUID?
    }

    enum Change: Equatable, Sendable {
        case add(Workout, day: Date)
        /// Its workout was deleted, and there is another that day.
        case move(day: Date, to: Workout)
        case remove(day: Date)
    }

    /// `off` is when a day's log was taken back: what had ended by then stays off.
    /// `deleted` is only what Health says was deleted. What is merely not among
    /// `workouts` may be from a locked phone, and changes nothing.
    static func changes(_ rule: WorkoutRule, since: Date, off: [Date: Date], logs: [Log], workouts: [Workout], deleted: Set<UUID> = [],
                        calendar: Calendar = .current) -> [Change] {
        let held = Set(logs.compactMap(\.workout))
        var open: [Date: Workout] = [:]
        for workout in workouts where workout.start >= since && rule.counts(workout) && !held.contains(workout.id) && !deleted.contains(workout.id) {
            let day = calendar.startOfDay(for: workout.start)
            if let taken = off[day], workout.end <= taken { continue }
            // Of two in a day, the longer.
            if let other = open[day], other.minutes >= workout.minutes { continue }
            open[day] = workout
        }
        var changes: [Change] = []
        for log in logs where log.workout.map(deleted.contains) ?? false {
            changes.append(open[log.day].map { .move(day: log.day, to: $0) } ?? .remove(day: log.day))
        }
        let logged = Set(logs.map(\.day))
        return changes + open.filter { !logged.contains($0.key) }.sorted { $0.key < $1.key }.map { .add($0.value, day: $0.key) }
    }
}
