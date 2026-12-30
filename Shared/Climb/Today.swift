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
                ask: ask(kind, isDone: done, on: date, calendar: calendar),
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

/// A row that could be asked for, sooner the lower its rank.
nonisolated private struct Candidate {
    var ask: Ask
    /// Days it could be put off, then the longest left, then the fewest steps
    /// lately, then its place.
    var rank: (Int, Int, Int, Int)
}
