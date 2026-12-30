import Foundation

nonisolated extension Guide {
    /// How what is left of a count is shared over the days there are.
    struct Spread {
        var each: Double
        var times: Int
        var perWeek: Int
        var everyDays = 0
    }

    /// Less than once a week when that is enough, and more than one at a sitting
    /// only when there is no other way. `usual` is how much one sitting holds.
    static func spread(_ left: Double, over o: Order, usual: Double) -> Spread {
        // A couple of days are for the first errand.
        let days = max(o.days - 3, 1)
        let weeks = Double(days) / 7
        var each = usual
        var times = max(Int((left / each).rounded(.up)), 1)
        // "Read 15 books, a bit every day" is not a book a day.
        let said = o.wish.perWeek.flatMap { Double(times) >= Double($0) * weeks / 2 ? $0 : nil }
        if said == nil, times <= days / 7 {
            let every = days / times
            return Spread(each: each, times: times, perWeek: 1, everyDays: every > 7 ? every : 0)
        }
        let pace = said ?? min(max(Int((Double(times) / weeks).rounded(.up)), 1), 7)
        let slots = max((Double(pace) * weeks).rounded(.down), 1)
        if Double(times) > slots {
            let needed = (left / slots).rounded(.up)
            each = [1, 2, 3, 4, 5, 10, 15, 20, 25, 30, 40, 50, 100, 200, 250, 500].first { $0 >= max(needed, usual) } ?? needed
            times = max(Int((left / each).rounded(.up)), 1)
        }
        return Spread(each: each, times: times, perWeek: pace)
    }

    /// A first errand, then the thing itself, each time moving the number.
    static func tally(_ o: Order, unit: String, target: Double, name: String? = nil, first: Draft, usual: Double = 1,
                      note: (Double) -> String = { _ in "" }, title: (Int) -> String) -> Outline {
        let start = Camps.start(o.startingAt, toward: target)
        let share = spread(target - start, over: o, usual: usual)
        var leg = Draft.often(title(Int(share.each)), share.times, share.perWeek, note(target - start))
        (leg.gate, leg.adds, leg.isSized, leg.everyDays) = (target, share.each, true, share.everyDays)
        let number = Climb.Number(unit: unit, start: start, target: target)
        return Outline(name: name ?? number.text(target), style: .fills, legs: [first, leg], number: number)
    }

    /// "Read 2 books a month" is as many as there are months.
    static func monthly(_ o: Order, _ count: Double) -> Double {
        o.says(#"\b(a|per|each|every) month\b|\bmonthly\b"#) ? count * max((Double(o.days) / 30.4).rounded(), 1) : count
    }
}
