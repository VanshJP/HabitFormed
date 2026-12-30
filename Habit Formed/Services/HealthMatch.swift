import Foundation

/// Which steps the things Apple Health saw should check off.
nonisolated enum HealthMatch {
    struct Activity: Equatable, Sendable {
        var kind: HealthKind
        var end: Date
    }

    struct Check: Equatable, Sendable {
        var goalID: UUID
        var legID: UUID
        var day: Date
        var at: Date
    }

    /// A week back, today included.
    static let days = 7

    static func checks(
        for activities: [Activity], in climbs: [Climb], takenBack: Set<String>, now: Date, calendar: Calendar = .current
    ) -> [Check] {
        let today = calendar.startOfDay(for: now)
        guard let first = calendar.date(byAdding: .day, value: 1 - days, to: today) else { return [] }
        let recent = activities
            .filter { $0.end >= first && calendar.startOfDay(for: $0.end) <= today }
            .sorted { $0.end < $1.end }

        return climbs.flatMap { climb in
            var climb = climb
            var checks: [Check] = []
            for activity in recent {
                let day = calendar.startOfDay(for: activity.end)
                guard climb.hasStarted(on: day, calendar: calendar),
                      !takenBack.contains(TakenBack.mark(climb.id, day, calendar: calendar)),
                      !climb.steps.contains(where: { calendar.isDate($0.day, inSameDayAs: day) }),
                      let leg = climb.currentLeg, leg.health == activity.kind,
                      leg.id == current(in: climb, on: day, calendar: calendar)?.id else { continue }
                climb.steps.append(.init(legID: leg.id, day: day, at: activity.end, adds: leg.adds))
                checks.append(Check(goalID: climb.id, legID: leg.id, day: day, at: activity.end))
            }
            return checks
        }
    }

    /// The leg the goal was on that day, going by what had happened by then.
    private static func current(in climb: Climb, on day: Date, calendar: Calendar) -> Climb.Leg? {
        var then = climb
        then.steps = climb.steps.filter { $0.day <= day }
        then.readings = climb.readings.filter { calendar.startOfDay(for: $0.at) <= day }
        return then.currentLeg
    }
}
