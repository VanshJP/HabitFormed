import Foundation

extension Habit {
    /// The habit as the voice logger reads everything: one step that goes on, with
    /// the last two months of it.
    var climb: Climb {
        let pace = switch frequency {
        case .daily: (7, 0)
        case .weekly: (max(weeklyTarget, 1), 0)
        case .interval: intervalDays > 7 ? (1, intervalDays) : (max(7 / max(intervalDays, 1), 1), 0)
        }
        let since = Date().startOfDay.adding(days: -60)
        let days = completionDates.filter { $0 >= since }.sorted()
        return Climb(id: id, title: title, name: title, startsOn: min(createdAt, .now).startOfDay, summitOn: .distantFuture, isUndated: true, place: sortOrder,
                     workouts: workouts, legs: [.init(id: id, title: title, times: 0, perWeek: pace.0, everyDays: pace.1)],
                     steps: days.map { .init(legID: id, day: $0.startOfDay, at: $0) })
    }

    /// Only the person can say that it was done.
    var isLoggedByHand: Bool { trackKind != .health }

    /// "1 of 2 this week", "again in 3 days".
    func standing(on day: Date) -> String {
        if frequency == .interval { return "again in \(intervalDays) \(intervalDays == 1 ? "day" : "days")" }
        let done = completionsInWeek(of: day).count, asked = frequency == .daily ? 7 : weeklyTarget
        return done > asked ? "\(done) this week" : "\(done) of \(asked) this week"
    }
}
