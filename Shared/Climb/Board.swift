import Foundation

/// Home as plain values: what the year has come to, what today asks, and every
/// goal.
nonisolated struct Board: Equatable, Sendable {
    struct Row: Identifiable, Equatable, Sendable {
        var id: UUID
        /// What you wanted, as you put it.
        var title: String
        /// "3 of 7 this week", "23 of 53", "182.4 lb".
        var standing: String
        /// All that can be logged on it: where its number stands, when that is
        /// given by hand, then its step.
        var asks: [Ask]
        /// How far its number has come, 0 to 1, now and as the day began.
        var reach = 0.0, began = 0.0
    }

    /// A goal and everything for it, in one place.
    struct Group: Identifiable, Equatable, Sendable {
        var row: Row
        /// Given on the scale, or on its line.
        var number: Ask?
        /// Its own, then one for each goal that is for it.
        var keys: [Ask] = []

        var id: UUID { row.id }
        var isWeighed: Bool { number?.dial.isWeighed == true }
    }

    /// Weight and body fat, asked for or not.
    var scales: [Ask] = []
    /// What the day asks, a key each. The same keys from morning to night,
    /// whatever is done.
    var today: [Ask] = []
    /// What can wait, and can be done all the same.
    var waiting: [Ask] = []
    /// What Home shows, from the top: what is weighed, then every other goal in
    /// its own order.
    var groups: [Group] = []
    /// Every goal still open, in its own order.
    var rows: [Row] = []
    /// Reached before today, so there is nothing left to log.
    var reached: [Row] = []

    /// Where a goal is on the page: its own place, or the one it is for.
    func group(of goal: UUID?) -> Group? { groups.first { $0.id == goal || $0.keys.contains { $0.goalID == goal } } }
}

nonisolated extension [Climb] {
    func board(on date: Date, calendar: Calendar = .current) -> Board {
        let day = calendar.startOfDay(for: date)
        let asked = Set(map { $0.before(day, calendar: calendar) }.asks(on: date, calendar: calendar).map(\.id))
        let isOver = Dictionary(uniqueKeysWithValues: map { climb in
            (climb.id, climb.summitedAt.map { !calendar.isDate($0, inSameDayAs: date) } ?? false)
        })
        let rows = inPlace.map { $0.row(on: date, calendar: calendar) }
        let open = rows.filter { isOver[$0.id] == false }
        let asks = open.flatMap(\.asks), keys = asks.filter { !$0.dial.isWeighed && !$0.isClosed }
        return Board(
            scales: asks.filter(\.dial.isWeighed), today: keys.filter { asked.contains($0.id) }, waiting: keys.filter { !asked.contains($0.id) },
            groups: groups(of: open, asked: asked), rows: open, reached: rows.filter { isOver[$0.id] == true }
        )
    }

    /// The goals that are for one, in their own order.
    func parts(of goal: UUID) -> [Climb] { inPlace.filter { $0.partOf == goal && $0.id != goal } }

    /// Those another goal can be for: not something only done, and not itself
    /// for another.
    var wholes: [Climb] { inPlace.filter { $0.canHaveParts && !$0.isSummited } }

    private func groups(of rows: [Board.Row], asked: Set<Ask.ID>) -> [Board.Group] {
        let climbs = Dictionary(uniqueKeysWithValues: map { ($0.id, $0) }), open = Set(rows.map(\.id))
        // One whose goal is gone, or reached, stands by itself.
        func whole(of id: UUID) -> UUID? {
            guard let climb = climbs[id], let whole = climb.partOf, whole != id, open.contains(whole), climbs[whole]?.partOf == nil else { return nil }
            return whole
        }
        let parts = Dictionary(grouping: rows.filter { whole(of: $0.id) != nil }) { whole(of: $0.id) }
        let groups = rows.filter { whole(of: $0.id) == nil }.map { row in
            let parts = parts[row.id] ?? []
            return Board.Group(row: row, number: row.asks.first(where: \.isNumber),
                               keys: (row.asks + parts.flatMap(\.asks)).filter { !$0.isNumber && !$0.isClosed })
        }
        // With more goals than a day has room for, today's come first.
        let isMany = groups.count > Self.handful
        func rank(_ group: Board.Group) -> Int { group.isWeighed ? 0 : isMany && !group.keys.contains { asked.contains($0.id) } ? 2 : 1 }
        return (0...2).flatMap { place in groups.filter { rank($0) == place } }
    }
}

nonisolated extension Climb {
    fileprivate func row(on date: Date, calendar: Calendar) -> Board.Row {
        var row = Board.Row(id: id, title: title, standing: line(on: date, calendar: calendar) ?? standing(short: true), asks: [], reach: reach,
                            began: before(calendar.startOfDay(for: date), calendar: calendar).reach)
        if let number, isGivenByHand {
            let isDone = readings.contains { calendar.isDate($0.at, inSameDayAs: date) }
            let ask = ask(.number(number, now: numberNow), isDone: isDone, on: date, calendar: calendar)
            row.asks.append(ask)
            // A scale is read to the nearest line. This says which.
            if ask.dial.isWeighed { row.standing = ask.dial.short }
        }
        switch day(date, calendar: calendar) {
        case .asks(let leg): row.asks.append(ask(.step(leg), isDone: false, on: date, calendar: calendar))
        case .done(let leg): row.asks.append(ask(.step(leg), isDone: true, on: date, calendar: calendar))
        case .waits:
            guard let leg = currentLeg else { break }
            var ask = ask(.step(leg), isDone: false, on: date, calendar: calendar)
            // Counts down to its day, and there is nothing to press until then.
            (ask.dial, ask.isClosed) = (dial(on: date, calendar: calendar), true)
            row.asks.append(ask)
            if legs.count > 1 { row.standing = ask.dial.short }
        case .rests, .asleep:
            // Nothing stops anyone from starting early, or doing one more.
            if let leg = currentLeg { row.asks.append(ask(.step(leg), isDone: false, on: date, calendar: calendar)) }
            if !hasStarted(on: date, calendar: calendar) { row.standing = "starts \(startsOn.dayName)" }
        case .summited, .measured: break
        }
        return row
    }

    func ask(_ kind: Ask.Kind, isDone: Bool, on date: Date, calendar: Calendar = .current) -> Ask {
        Ask(goalID: id, goalName: name, goalTitle: title, kind: kind, isDone: isDone,
            dial: dial(for: kind, on: date, calendar: calendar), detail: kind.isStep ? line(on: date, calendar: calendar) : nil, numberName: numberName)
    }

    /// Something to get to, and not only something to do.
    var canHaveParts: Bool { partOf == nil && !(number == nil && legs.count == 1 && !legs[0].isOnce) }
    /// One thing to do, so it can be for another goal.
    var canBePart: Bool { !isGivenByHand && legs.count == 1 }
    /// More than what was typed: steps that came with it.
    var hasPlan: Bool { legs.count > 1 || isGivenByHand && !legs.isEmpty || legs.contains { $0.adds > 1 } }

    /// As it stood when a day began.
    func before(_ today: Date, calendar: Calendar) -> Climb {
        var before = self
        before.steps.removeAll { $0.day == today }
        before.readings.removeAll { calendar.isDate($0.at, inSameDayAs: today) }
        if let done = summitedAt, calendar.isDate(done, inSameDayAs: today) { before.summitedAt = nil }
        return before
    }
}
