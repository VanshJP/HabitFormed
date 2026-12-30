import Foundation

/// Home as plain values: what the year has come to, what today asks, and every
/// goal.
nonisolated struct Board: Equatable, Sendable {
    struct Row: Identifiable, Equatable, Sendable {
        var id: UUID
        /// What you wanted, as you put it.
        var title: String
        /// "23 of 53", "12.4 lb to go".
        var standing: String
        /// All that can be logged on it: where its number stands, when that is
        /// given by hand, then its step.
        var asks: [Ask]
        /// How much of the goal is behind you, 0 to 1.
        var progress: Double
    }

    /// Weight and body fat, asked for or not.
    var scales: [Ask] = []
    /// What the day asks, a key each. The same keys from morning to night,
    /// whatever is done.
    var today: [Ask] = []
    /// What can wait, and can be done all the same.
    var waiting: [Ask] = []
    /// Every goal still open, in its own order.
    var rows: [Row] = []
    /// Reached before today, so there is nothing left to log.
    var reached: [Row] = []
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
            rows: open, reached: rows.filter { isOver[$0.id] == true }
        )
    }
}

nonisolated extension Climb {
    fileprivate func row(on date: Date, calendar: Calendar) -> Board.Row {
        var row = Board.Row(id: id, title: title, standing: standing(short: true), asks: [], progress: altitude)
        if let number, isGivenByHand {
            let isDone = readings.contains { calendar.isDate($0.at, inSameDayAs: date) }
            row.asks.append(ask(.number(number, now: numberNow), isDone: isDone, on: date, calendar: calendar))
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
            row.standing = ask.dial.short
        case .rests, .asleep:
            // Nothing stops anyone from starting early, or doing one more.
            if let leg = currentLeg { row.asks.append(ask(.step(leg), isDone: false, on: date, calendar: calendar)) }
            if !hasStarted(on: date, calendar: calendar) { row.standing = "starts \(startsOn.dayName)" }
        case .summited: break
        }
        return row
    }

    func ask(_ kind: Ask.Kind, isDone: Bool, on date: Date, calendar: Calendar = .current) -> Ask {
        Ask(goalID: id, goalName: name, goalTitle: title, kind: kind, isDone: isDone,
            dial: dial(for: kind, on: date, calendar: calendar), numberName: numberName)
    }

    /// As it stood when a day began.
    func before(_ today: Date, calendar: Calendar) -> Climb {
        var before = self
        before.steps.removeAll { $0.day == today }
        before.readings.removeAll { calendar.isDate($0.at, inSameDayAs: today) }
        if let done = summitedAt, calendar.isDate(done, inSameDayAs: today) { before.summitedAt = nil }
        return before
    }
}
