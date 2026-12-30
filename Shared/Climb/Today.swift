import Foundation

/// A day across every goal. However many there are, it asks for a handful and
/// the rest can wait.
nonisolated extension [Climb] {
    /// The most a day asks.
    static var handful: Int { 5 }

    var inPlace: [Climb] { sorted { $0.place < $1.place } }

    /// What a day asks of you, in the order of the goals: what cannot be put
    /// off first, then whatever has been left longest. The choice holds all
    /// day, and anything already done is in it.
    func asks(on date: Date, calendar: Calendar = .current) -> [Ask] {
        split(on: date, calendar: calendar).asks
    }

    /// What was left out to keep the day small.
    func waiting(on date: Date, calendar: Calendar = .current) -> [Ask] {
        split(on: date, calendar: calendar).waiting
    }

    /// Every goal a day does not ask about, so all of them can be reached:
    /// what can wait first, then what rests, then what is reached.
    func others(on date: Date, calendar: Calendar = .current) -> [Ask] {
        let (asks, waiting) = split(on: date, calendar: calendar)
        let seen = Set((asks + waiting).map(\.goalID))
        let resting = inPlace.filter { !seen.contains($0.id) }.compactMap { $0.resting(on: date, calendar: calendar) }
        return waiting + resting.filter { !$0.isDone } + resting.filter(\.isDone)
    }

    /// A row for every goal, today's first. `giving` adds one goal's number on
    /// a day that does not ask for it.
    func rows(on date: Date, giving goal: UUID? = nil, calendar: Calendar = .current) -> [Ask] {
        let rows = asks(on: date, calendar: calendar) + others(on: date, calendar: calendar)
        guard let goal, !rows.contains(where: { $0.goalID == goal && $0.isNumber }),
              let climb = first(where: { $0.id == goal }), let number = climb.number else { return rows }
        let kind = Ask.Kind.number(number, now: climb.numberNow)
        return rows + [Ask(goalID: goal, goalName: climb.name, goalTitle: climb.title, kind: kind, isDone: false,
                           dial: climb.dial(for: kind, on: date, calendar: calendar))]
    }

    private func split(on date: Date, calendar: Calendar) -> (asks: [Ask], waiting: [Ask]) {
        let candidates = inPlace.flatMap { $0.candidates(on: date, calendar: calendar) }
        let first = Set(candidates.sorted { $0.rank < $1.rank }.prefix(Self.handful).map(\.ask.id))
        let asks = candidates.map(\.ask)
        return (asks.filter { first.contains($0.id) || $0.isDone }, asks.filter { !first.contains($0.id) && !$0.isDone })
    }
}

nonisolated extension Climb {
    /// Its rows for a day, and how soon each is needed. A goal that rests,
    /// sleeps or waits has none.
    fileprivate func candidates(on date: Date, calendar: Calendar) -> [Candidate] {
        var found: [Candidate] = []
        func add(_ kind: Ask.Kind, done: Bool, slack: Int) {
            found.append(.init(
                ask: Ask(goalID: id, goalName: name, goalTitle: title, kind: kind, isDone: done,
                         dial: dial(for: kind, on: date, calendar: calendar)),
                rank: (slack, -idleDays(on: date, calendar: calendar), recentSteps(on: date, calendar: calendar), place)
            ))
        }
        switch day(date, calendar: calendar) {
        case .asks(let leg): add(.step(leg), done: false, slack: slack(of: leg, on: date, calendar: calendar))
        case .done(let leg): add(.step(leg), done: true, slack: slack(of: leg, on: date, calendar: calendar))
        default: break
        }
        if let number {
            let isDue = wantsNumber(on: date, calendar: calendar)
            // The reading made with the goal itself is not an answer.
            let isAnswer = calendar.days(from: startsOn, to: date) >= 7
                && readings.contains { calendar.isDate($0.at, inSameDayAs: date) }
            if isDue || isAnswer { add(.number(number, now: numberNow), done: !isDue, slack: 3) }
        }
        return found
    }
}

nonisolated extension Climb {
    /// The goal on a day that asks nothing of it. A step can still be taken,
    /// or its number given, when it only rests.
    fileprivate func resting(on date: Date, calendar: Calendar) -> Ask? {
        guard let leg = currentLeg ?? legs.last else { return nil }
        let dial = dial(on: date, calendar: calendar)
        let isClosed = switch day(date, calendar: calendar) {
        case .asleep, .waits, .summited: true
        default: false
        }
        let kind: Ask.Kind = if dial.way == .level, let number { .number(number, now: numberNow) } else { .step(leg) }
        return Ask(goalID: id, goalName: name, goalTitle: title, kind: kind, isDone: isSummited, dial: dial, isClosed: isClosed)
    }
}

/// A row that could be asked for, sooner the lower its rank.
nonisolated private struct Candidate {
    var ask: Ask
    /// Days it could be put off, then the longest left, then the fewest steps
    /// lately, then its place.
    var rank: (Int, Int, Int, Int)
}
