import Foundation

nonisolated extension Guide {
    /// Sizes drafts to the days there are, ending on or a little before the
    /// last of them.
    static func legs(_ drafts: [Draft], days: Int, style: Style) -> [Climb.Leg] {
        var drafts = drafts
        let weeks = Double(max(days, 0)) / 7
        let once = Climb.Leg(title: "").weeks
        var hasAct: Bool { drafts.count > 1 && drafts.last?.perWeek == 0 }
        func isScaled(_ draft: Draft) -> Bool { draft.perWeek > 0 && !draft.isSized }
        /// Time for the repeated legs, after everything else.
        var room: Double {
            let ones = drafts.filter { $0.perWeek == 0 }.count - (hasAct ? 1 : 0)
            let sized = drafts.filter { $0.perWeek > 0 && $0.isSized }.reduce(0) { $0 + $1.weeks }
            return weeks - Double(ones) * once - sized
        }
        var natural: Double {
            drafts.filter(isScaled).reduce(0) { $0 + $1.weeks }
        }

        // Too little time: drop legs rather than leave ones done once or twice.
        while natural > room {
            let share = max(room, 0) / natural
            let scaled = drafts.indices.filter { isScaled(drafts[$0]) }
            let isThin = scaled.contains { i in
                let floor = drafts[i].gate == nil ? min(drafts[i].times, max(3, drafts[i].perWeek)) : min(drafts[i].times, 2)
                return Int(Double(drafts[i].times) * share) < floor
            }
            guard isThin, scaled.count > 1 else { break }
            drafts.remove(at: style == .gentle ? scaled[scaled.count - 1] : scaled[0])
        }

        let share = natural > 0 ? max(room, 0) / natural : 0
        let lastScaled = drafts.lastIndex(where: isScaled)
        var left = max(room, 0)
        for i in drafts.indices where isScaled(drafts[i]) {
            var times = Int(Double(drafts[i].times) * share)
            if share > 1, style != .fills {
                times = min(times, max(drafts[i].most ?? drafts[i].times * 4 / 3, drafts[i].times))
            }
            drafts[i].times = min(max(times, 1), 2_000)
            left -= drafts[i].weeks
        }
        if style == .fills, let i = lastScaled, left > 0 {
            drafts[i].times = min(drafts[i].times + Int(left * Double(drafts[i].perWeek)), 2_000)
        }
        // Errands alone can outlast a few days: the middle ones give way.
        while drafts.count > 2, drafts.dropLast(hasAct ? 1 : 0).reduce(0, { $0 + $1.weeks }) > weeks {
            let middle = drafts.indices.dropFirst().dropLast()
            guard let i = middle.first(where: { drafts[$0].perWeek == 0 }) ?? (style == .gentle ? middle.last : middle.first) else { break }
            drafts.remove(at: i)
        }
        return drafts.prefix(7).map {
            .init(title: $0.title, note: $0.note, times: $0.perWeek == 0 ? 1 : $0.times, perWeek: $0.perWeek,
                  gate: $0.gate, adds: $0.adds, health: $0.health, everyDays: $0.everyDays)
        }
    }

    /// The same legs with their times scaled to end by the day. One-offs and
    /// legs that add up to an amount are what they are.
    static func resized(_ legs: [Climb.Leg], days: Int, style: Style) -> [Climb.Leg] {
        func isScaled(_ leg: Climb.Leg) -> Bool { !leg.isOnce && leg.adds == 0 }
        let steady = (legs.last?.isOnce == true ? legs.dropLast() : legs[...]).filter { !isScaled($0) }.reduce(0) { $0 + $1.weeks }
        let scaled = legs.filter(isScaled).reduce(0) { $0 + $1.weeks }
        // A slow count keeps its times and comes round sooner or later instead.
        let legs = legs.map { leg in
            guard leg.adds > 0, leg.everyDays > 0 else { return leg }
            var leg = leg
            let every = max(days - 3, 0) / max(leg.times, 1)
            leg.everyDays = every > 7 ? every : 0
            return leg
        }
        guard scaled > 0 else { return legs }
        let share = min(max(Double(days) / 7 - steady, 0) / scaled, style == .fills ? .infinity : 3)
        return legs.map { leg in
            guard isScaled(leg) else { return leg }
            var leg = leg
            leg.times = min(max(Int(Double(leg.times) * share + 0.001), 1), 2_000)
            return leg
        }
    }
}
