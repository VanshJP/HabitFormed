import Foundation
import SwiftData

/// A habit that workouts log.
extension Habit {
    /// Which ones, or nil when none do. They count from the week it was said or changed
    /// in, and never fill in the past.
    var workouts: WorkoutRule? {
        get { WorkoutRule(raw: workoutsRaw) }
        set {
            guard newValue != workouts else { return }
            workoutsRaw = newValue?.raw ?? ""
            workoutsSince = newValue == nil ? nil : Date.startOfWeek(for: .now)
        }
    }

    /// When the log of a day was taken back, by its day. What had ended by then does not
    /// log it again.
    var workoutsOff: [Int: Date] {
        get {
            workoutsOffRaw.split(separator: ",").reduce(into: [:]) { off, part in
                let pair = part.split(separator: "@")
                if pair.count == 2, let day = Int(pair[0]), let at = Double(pair[1]) { off[day] = Date(timeIntervalSinceReferenceDate: at) }
            }
        }
        set { workoutsOffRaw = newValue.sorted { $0.key < $1.key }.map { "\($0.key)@\($0.value.timeIntervalSinceReferenceDate)" }.joined(separator: ",") }
    }

    /// Writes what the workouts change. Whether anything did.
    @discardableResult
    func take(_ workouts: [Workout], deleted: Set<UUID> = [], in context: ModelContext) -> Bool {
        guard let rule = self.workouts, let since = workoutsSince else { return false }
        let off = Dictionary(workoutsOff.map { (DayKey.date($0.key), $0.value) }, uniquingKeysWith: max)
        let logs = (completions ?? []).map { WorkoutLogs.Log(day: $0.date.startOfDay, workout: $0.workoutID) }
        var changed = false
        for change in WorkoutLogs.changes(rule, since: since, off: off, logs: logs, workouts: workouts, deleted: deleted) {
            switch change {
            case .add(let workout, let day):
                guard isActive(on: day), let log = log(on: day, at: workout.end, in: context) else { continue }
                log.says(workout)
            case .move(let day, let workout):
                guard let log = completion(on: day) else { continue }
                log.says(workout)
                log.loggedAt = workout.end
            case .remove(let day): dropLog(on: day, in: context)
            }
            changed = true
        }
        if changed { try? context.save() }
        return changed
    }
}

extension HabitCompletion {
    func says(_ workout: Workout) { (workoutID, workoutName, workoutMinutes) = (workout.id, workout.kind.short, workout.minutes) }

    /// "Pickleball, 1h 12m", when a workout logged it.
    var workoutText: String? { workoutID == nil ? nil : "\(workoutName), \(workoutMinutes.minutesAsDuration)" }
}
