import Foundation

/// Which of the coming days get a reminder, and what each one says.
nonisolated struct ReminderPlan: Equatable, Sendable {
    struct Target: Equatable, Sendable {
        var goalID: UUID
        var legID: UUID
    }

    var id: String
    var fireDate: Date
    var title: String
    var body: String
    /// The one step a "Done" button would check, when there is just one.
    var target: Target?
    /// The goal whose number is asked first, to be typed into the reminder.
    var number: UUID?
    /// That goal's name, since "How much now?" does not say which.
    var subtitle = ""

    /// Works each day out as if nothing more gets done before it. They are
    /// planned again with every step, so only someone gone for four weeks
    /// stops hearing from them. `sentToday` keeps a day to one reminder when
    /// its time is moved later.
    static func ahead(
        for climbs: [Climb], minute: Int, now: Date, sentToday: Bool = false, days: Int = 28, calendar: Calendar = .current
    ) -> [ReminderPlan] {
        let today = calendar.startOfDay(for: now)
        return (0..<days).compactMap { ahead in
            guard !(ahead == 0 && sentToday),
                  let day = calendar.date(byAdding: .day, value: ahead, to: today),
                  let fire = calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day),
                  fire > now else { return nil }
            let asks = climbs.asks(on: day, calendar: calendar).filter { ask in
                !ask.isDone && isDue(ask, among: climbs, on: day, calendar: calendar)
            }
            guard let first = asks.first else { return nil }
            var target: Target?
            if asks.count == 1, case .step(let leg) = first.kind { target = Target(goalID: first.goalID, legID: leg.id) }
            var plan = ReminderPlan(
                id: id(of: day, calendar: calendar), fireDate: fire, title: first.prompt,
                body: asks.dropFirst().map(\.prompt).joined(separator: ", "), target: target
            )
            if case .number = first.kind { (plan.number, plan.subtitle) = (first.goalID, first.goalName) }
            return plan
        }
    }

    static func id(of day: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        return "day-\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    /// A number left ungiven stays on Home, but is only said once a week.
    private static func isDue(_ ask: Ask, among climbs: [Climb], on day: Date, calendar: Calendar) -> Bool {
        guard case .number = ask.kind, let climb = climbs.first(where: { $0.id == ask.goalID }) else { return true }
        let last = climb.readings.map(\.at).max() ?? climb.startsOn
        return calendar.days(from: last, to: day) % 7 == 0
    }
}
