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
    /// The most single goals to swipe to.
    static let pages = 5

    static let everyID = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
    var id: UUID { goalID ?? Self.everyID }

    var goal: Climb? { climbs.first { $0.id == goalID } }
    var year: Year { (goal.map { [$0] } ?? climbs).year(on: now, calendar: calendar) }

    var title: String { goal?.title ?? (year.total == 1 ? "1 step so far" : "\(year.total.formatted()) steps so far") }

    /// Orange once today's steps are done, or the goal is reached.
    var isWarm: Bool {
        if let goal { return goal.isSummited }
        let asks = climbs.asks(on: now, calendar: calendar)
        return !asks.isEmpty && asks.allSatisfy(\.isDone)
    }

    /// Where a goal stands, on its instrument: its number when that is given by
    /// hand, or else the step it is on.
    var dial: Dial? {
        guard let goal, !goal.isSummited else { return nil }
        guard goal.needsReadings, let number = goal.number else { return goal.dial(on: now, calendar: calendar) }
        return goal.dial(for: .number(number, now: goal.numberNow), on: now, calendar: calendar)
    }

    /// The step, when the instrument does not say what it counts.
    var step: String? {
        guard let goal, let dial, dial.way == .once || dial.way == .left && ["left", "more"].contains(where: dial.words.hasPrefix) else { return nil }
        return goal.currentLeg?.title
    }

    /// "340 of 10,000 users, for October 5".
    var standing: String? {
        guard let goal else { return nil }
        return goal.isSummited ? goal.headline : "\(goal.headline), for \(monthDay(goal.summitOn))"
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
            let times = climb.timesInWeek(of: now, calendar: calendar)
            return climb.legs.compactMap { leg in
                times[leg.id].map { Line(id: leg.id, title: leg.title, count: Self.count($0, once: leg.isOnce)) }
            }
        }
    }

    var shownWeek: [Line] { Array(week.prefix(week.count == Self.lines + 1 ? Self.lines + 1 : Self.lines)) }
    var moreLines: Int { week.count - shownWeek.count }

    /// What there is to swipe through: all of it, then the goals with a step
    /// this week, and the one asked for.
    static func pages(of climbs: [Climb], opened: UUID?, on now: Date, calendar: Calendar = .current) -> [Card] {
        let all = Card(climbs: climbs, now: now, calendar: calendar)
        let active = climbs.filter { !$0.timesInWeek(of: now, calendar: calendar).isEmpty }
        let chosen = Set(active.prefix(Self.pages).map(\.id))
        return [all] + climbs.filter { chosen.contains($0.id) || $0.id == opened }.map {
            Card(climbs: climbs, goalID: $0.id, now: now, calendar: calendar)
        }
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
