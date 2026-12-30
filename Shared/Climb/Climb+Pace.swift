import Foundation

nonisolated extension Climb {
    private var weeksLeft: Double {
        legs.filter { !isSummitLeg($0) }.reduce(0) { $0 + weeksLeft(of: $1) }
    }

    /// A leg that counts is as long as what is left of the count.
    private func weeksLeft(of leg: Leg) -> Double {
        guard leg.adds > 0, let gate = leg.gate, !isDone(leg) else { return (1 - progress(leg)) * leg.weeks }
        let index = legs.firstIndex { $0.id == leg.id } ?? 0
        let floor = legs.prefix(index).last { $0.gate != nil }?.gate ?? numberNow
        let times = Int((max(gate - max(numberNow, floor), 0) / leg.adds).rounded(.up))
        return Leg.weeks(times: times, perWeek: leg.perWeek, everyDays: leg.everyDays)
    }

    /// When the trail runs out at its own pace.
    func arrival(from date: Date, calendar: Calendar = .current) -> Date {
        let from = max(calendar.startOfDay(for: date), calendar.startOfDay(for: startsOn))
        return calendar.date(byAdding: .day, value: Int((weeksLeft * 7).rounded(.up)), to: from) ?? date
    }

    /// More than a week past its day, at this pace. The page then offers to
    /// fit the trail or move the day.
    func isLate(on date: Date, calendar: Calendar = .current) -> Bool {
        // A number alone, or what goes on, has no pace of its own.
        !isSummited && legs.contains { !$0.goesOn } && calendar.days(from: summitOn, to: arrival(from: date, calendar: calendar)) > 7
    }

    /// A slow count that no longer fits comes round sooner.
    private func quickened(in days: Int) -> [Leg] {
        legs.map { leg in
            guard leg.isSlow, leg.adds > 0, let gate = leg.gate, !isDone(leg), days > 0 else { return leg }
            let left = max(Int(((gate - numberNow) / leg.adds).rounded(.up)), 1)
            guard left * leg.everyDays > days else { return leg }
            var leg = leg
            leg.everyDays = days / left > 7 ? days / left : 0
            if leg.everyDays == 0 { leg.perWeek = min(max((left * 7 + days - 1) / days, 1), 7) }
            return leg
        }
    }

    /// The trail with its remaining times scaled to end by its day. Legs
    /// behind you keep theirs, and so do those only the number can end: fewer
    /// of them would not get you there any sooner.
    func fitted(from date: Date, calendar: Calendar = .current) -> [Leg] {
        let from = max(date, startsOn)
        let available = Double(max(calendar.days(from: from, to: summitOn), 0)) / 7
        func canShrink(_ leg: Leg) -> Bool { !leg.isOnce && leg.gate == nil && leg.adds == 0 && !isDone(leg) }
        let loose = legs.filter(canShrink).reduce(0) { $0 + (1 - progress($1)) * $1.weeks }
        let room = available - (weeksLeft - loose)
        let legs = quickened(in: Int(available * 7))
        guard room > 0, room < loose else { return legs }
        let share = room / loose
        return legs.map { leg in
            guard canShrink(leg) else { return leg }
            var leg = leg
            let taken = done(leg)
            leg.times = taken + max(1, Int((Double(max(leg.times - taken, 1)) * share).rounded()))
            return leg
        }
    }
}
