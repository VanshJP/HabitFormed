import Foundation

nonisolated extension Climb {
    enum Day: Equatable, Sendable {
        /// It starts later.
        case asleep(until: Date)
        /// This leg, today.
        case asks(Leg)
        /// A step was taken today, of this leg.
        case done(Leg)
        /// Nothing until this day.
        case rests(until: Date)
        /// Only the summit is left, and it has a day.
        case waits(for: Date)
        case summited
    }

    func hasStarted(on day: Date, calendar: Calendar = .current) -> Bool {
        calendar.startOfDay(for: day) >= calendar.startOfDay(for: startsOn)
    }

    func day(_ date: Date, calendar: Calendar = .current) -> Day {
        let today = calendar.startOfDay(for: date)
        // A one-off ticked ahead of its turn does not use up the day.
        let reached = legs.prefix((currentLeg.flatMap { now in legs.firstIndex { $0.id == now.id } } ?? legs.count) + 1)
        if let taken = steps.last(where: { step in
            step.day == today && reached.contains { $0.id == step.legID && !isOnlyTheNumber($0) }
        }), let leg = reached.first(where: { $0.id == taken.legID }) { return .done(leg) }
        guard let leg = currentLeg else { return .summited }
        guard hasStarted(on: today, calendar: calendar) else { return .asleep(until: startsOn) }
        if leg.isOnce {
            return isSummitLeg(leg) && today < calendar.startOfDay(for: summitOn) ? .waits(for: summitOn) : .asks(leg)
        }
        if leg.isSlow { return slow(leg, on: today, calendar: calendar) }
        guard leg.perWeek < 7, let week = calendar.dateInterval(of: .weekOfYear, for: today) else { return .asks(leg) }

        let (left, days) = left(of: leg, in: week, before: today)
        if left <= 0 { return .rests(until: week.end) }

        let gap = [7, 4, 3, 2][safe: leg.perWeek] ?? 1
        if left < calendar.days(from: today, to: week.end), let last = days.max(),
           calendar.days(from: last, to: today) < gap, let next = calendar.date(byAdding: .day, value: gap, to: last) {
            return .rests(until: next)
        }
        return .asks(leg)
    }

    /// A slow leg falls due a round at a time, counted from when it was
    /// reached, so three logged at once rest three rounds. Once due it is asked
    /// three days of each week, not every day.
    private func slow(_ leg: Leg, on today: Date, calendar: Calendar) -> Day {
        func after(_ days: Int, _ date: Date) -> Date { calendar.date(byAdding: .day, value: days, to: date) ?? date }
        let index = legs.firstIndex { $0.id == leg.id } ?? 0
        let earlier = Set(legs.prefix(index).map(\.id))
        let reached = steps.filter { earlier.contains($0.legID) && $0.day < today }.map(\.day).max()
        let taken = steps.filter { $0.legID == leg.id && $0.day < today }
        var due = after(leg.everyDays * (taken.count + 1), calendar.startOfDay(for: max(reached ?? startsOn, startsOn)))
        // Behind its rounds, the next still waits a while after the last.
        if let last = taken.map(\.day).max() { due = max(due, after(min(leg.everyDays / 2, 7), last)) }
        let waited = calendar.days(from: due, to: today)
        if waited < 0 { return .rests(until: due) }
        return waited % 7 < 3 ? .asks(leg) : .rests(until: after(7 - waited % 7, today))
    }

    /// How many of the week's times are left, and the days already taken.
    /// Counted over the whole goal, so a new leg mid-week does not start the
    /// week again.
    private func left(of leg: Leg, in week: DateInterval, before today: Date) -> (left: Int, days: [Date]) {
        let paced = Set(legs.filter { !$0.isOnce }.map(\.id))
        let days = steps.filter { paced.contains($0.legID) && $0.day < today }.map(\.day)
        return (leg.perWeek - days.filter { $0 >= week.start }.count, days)
    }

    /// How many days a leg could be put off and still make its week. Steps of
    /// the day itself are left out, so a day's choice holds as it is lived.
    func slack(of leg: Leg, on date: Date, calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: date)
        guard !leg.isOnce, !leg.isSlow, let week = calendar.dateInterval(of: .weekOfYear, for: today) else { return isSummitLeg(leg) ? 0 : 2 }
        return max(0, calendar.days(from: today, to: week.end) - left(of: leg, in: week, before: today).left)
    }

    /// Days since a step was last taken, not counting the day itself. A goal
    /// never stepped on has waited a day longer than one begun with it.
    func idleDays(on date: Date, calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: date)
        guard let last = steps.map(\.day).filter({ $0 < today }).max() else { return calendar.days(from: startsOn, to: today) + 1 }
        return calendar.days(from: last, to: today)
    }

    /// Steps in the two weeks before a day.
    func recentSteps(on date: Date, calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: date)
        let since = calendar.date(byAdding: .day, value: -14, to: today) ?? today
        return steps.count { $0.day >= since && $0.day < today }
    }

    /// Steps in the week of `date`, and how many it asked for: the pace of
    /// what was done in it, so a faster leg later on does not shrink it.
    func week(of date: Date, calendar: Calendar = .current) -> (done: Int, asked: Int) {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: date) else { return (0, 0) }
        let inWeek = steps.filter { $0.day >= week.start && $0.day < week.end }
        let paces = inWeek.compactMap { step in legs.first { $0.id == step.legID }?.perWeek }
        return (inWeek.count, max(paces.max() ?? 0, 1))
    }

    struct Week: Identifiable, Equatable, Sendable {
        var start: Date
        var done: Int
        /// Done against asked, 0 to 1.
        var share: Double
        var id: Date { start }
    }

    /// How often each leg was done in the week around a day.
    func timesInWeek(of date: Date, calendar: Calendar = .current) -> [UUID: Int] {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: date) else { return [:] }
        return steps.reduce(into: [:]) { times, step in
            if step.day >= week.start, step.day < week.end { times[step.legID, default: 0] += 1 }
        }
    }

    /// Every week from its start to this one, oldest first.
    func weeks(through date: Date, calendar: Calendar = .current) -> [Week] {
        let first = min(startsOn, steps.map(\.day).min() ?? startsOn)
        guard var start = calendar.dateInterval(of: .weekOfYear, for: first)?.start else { return [] }
        let end = min(date, summitedAt ?? date)
        var weeks: [Week] = []
        while start <= end, weeks.count < 520 {
            let count = week(of: start, calendar: calendar)
            weeks.append(Week(start: start, done: count.done, share: min(1, Double(count.done) / Double(count.asked))))
            guard let next = calendar.date(byAdding: .weekOfYear, value: 1, to: start) else { break }
            start = next
        }
        return weeks
    }
}
