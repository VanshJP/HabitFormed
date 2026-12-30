import Foundation

/// Everything a card says, as a plain value. The preview and the picture that
/// is sent are drawn from the same one.
nonisolated struct Card: Identifiable, Equatable, Sendable {
    /// Every goal, in order.
    var climbs: [Climb]
    /// One goal, or all of them when nil.
    var goalID: UUID?
    var now: Date
    var calendar: Calendar = .current

    /// The most lines of the week, before "and 3 more".
    static let lines = 4

    static let everyID = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
    var id: UUID { goalID ?? Self.everyID }

    var goal: Climb? { climbs.first { $0.id == goalID } }
    /// One goal's is of all that is for it as well.
    var year: Year { goal.map { climbs.year(of: $0, on: now, calendar: calendar) } ?? climbs.year(on: now, calendar: calendar) }

    var title: String { goal?.title ?? "\(year.total.formatted()) \(year.total == 1 ? "step" : "steps") toward \(climbs.count) \(climbs.count == 1 ? "goal" : "goals")" }

    var isReached: Bool { goal?.isSummited == true }

    /// Where a goal stands, on its instrument: its number when that is given by
    /// hand, or else the step it is on.
    var dial: Dial? {
        guard let goal, !goal.isSummited else { return nil }
        guard goal.needsReadings, let number = goal.number else { return goal.dial(on: now, calendar: calendar) }
        return goal.dial(for: .number(number, now: goal.numberNow), on: now, calendar: calendar)
    }

    /// The step, when the instrument does not say what it counts.
    var step: String? {
        guard let goal, let dial, dial.way == .once || dial.way == .done && ["times", "time", "this week"].contains(where: dial.words.hasSuffix) else { return nil }
        return goal.currentLeg.flatMap { $0.title == goal.title ? nil : $0.title }
    }

    /// "340 of 10,000 users, for October 5". What the drums over it say already
    /// is left out.
    var standing: String? {
        guard let goal else { return nil }
        if goal.isSummited || goal.currentLeg?.goesOn == true { return goal.headline }
        return goal.headline.isEmpty || goal.number != nil && dial?.way == .done ? "For \(monthDay(goal.summitOn))" : "\(goal.headline), for \(monthDay(goal.summitOn))"
    }

    struct Line: Identifiable, Equatable, Sendable {
        var id: UUID
        var title: String
        /// ", 3 times". Empty for something done once.
        var count: String
        var text: String { title + count }
    }

    /// What was done this week, a line for each step of each goal.
    var week: [Line] {
        climbs.filter { goalID == nil || $0.id == goalID }.flatMap { climb in
            var times = climb.timesInWeek(of: now, calendar: calendar)
            let lines = climb.legs.compactMap { leg in
                times.removeValue(forKey: leg.id).map { Line(id: leg.id, title: leg.title, count: Self.count($0, once: leg.isOnce)) }
            }
            // Steps since taken off its plan still count, and go by its name.
            let others = times.values.reduce(0, +)
            return lines + (others > 0 ? [Line(id: climb.id, title: climb.title, count: Self.count(others, once: false))] : [])
        }
    }

    var shownWeek: [Line] { Array(week.prefix(week.count == Self.lines + 1 ? Self.lines + 1 : Self.lines)) }
    var moreLines: Int { week.count - shownWeek.count }

    /// What there is to swipe through: all of it, then every goal in its order.
    static func pages(of climbs: [Climb], on now: Date, calendar: Calendar = .current) -> [Card] {
        [Card(climbs: climbs, now: now, calendar: calendar)] + climbs.map { Card(climbs: climbs, goalID: $0.id, now: now, calendar: calendar) }
    }

    static func count(_ times: Int, once: Bool) -> String {
        if once { return "" }
        return switch times {
        case 1: ", once"
        case 2: ", twice"
        default: ", \(times) times"
        }
    }

    /// The card read aloud.
    var spoken: String {
        if goal != nil { return [title, standing].compactMap(\.self).joined(separator: ". ") }
        var parts = [title]
        if !week.isEmpty { parts.append("This week") }
        parts += shownWeek.map(\.text)
        if moreLines > 0 { parts.append("and \(moreLines) more") }
        return parts.joined(separator: ". ")
    }

    private func monthDay(_ date: Date) -> String {
        var style = Date.FormatStyle.dateTime.month(.wide).day()
        style.timeZone = calendar.timeZone
        return date.formatted(style)
    }
}
