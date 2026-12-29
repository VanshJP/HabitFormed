import Foundation

/// What the year page says under the board: the next key date and how the
/// squares that lead to it are doing, or the board as a whole. Pure words,
/// worked out from the squares.
nonisolated struct YearFocus: Equatable, Sendable {
    /// The big number: days to go, or squares done.
    var number: String?
    /// What it counts: "days to Kilimanjaro".
    var caption: String
    /// How the squares behind it stand, in one sentence.
    var detail: String?
    /// The squares it is about.
    var ids: Set<UUID> = []

    static func make(items: [BoardItem], month: Int?, today: Date, calendar: Calendar = .current) -> YearFocus {
        let day = today.startOfDay
        let dated = items.compactMap { item in item.date.map { (date: $0, item: item) } }.sorted { $0.date < $1.date }
        if let month {
            let inMonth = dated.filter { calendar.component(.month, from: $0.date) == month }.map(\.item)
            guard let goal = inMonth.first(where: { !$0.isDone }) ?? inMonth.first else {
                return YearFocus(caption: "Nothing dated in \(calendar.standaloneMonthSymbols[month - 1])",
                                 detail: "Give a goal a day and it counts down here")
            }
            var focus = about(goal, items: items, day: day)
            focus.ids.formUnion(inMonth.map(\.id))
            return focus
        }
        if let next = dated.first(where: { !$0.item.isDone && $0.date >= day }) {
            return about(next.item, items: items, day: day)
        }
        // A year still ahead, with nothing done or dated: count down to it.
        if let from = items.map(\.from).min(), from > day, !items.contains(where: \.isDone) {
            let days = GoalMath.days(from: day, to: from)
            return YearFocus(number: "\(days)", caption: "\(days == 1 ? "day" : "days") to \(calendar.component(.year, from: from))")
        }
        return YearFocus(number: "\(items.filter(\.isDone).count)", caption: "of \(items.count) done", detail: standing(items))
    }

    /// One key date: how long until it, and how the squares stacked under it
    /// are doing.
    private static func about(_ goal: BoardItem, items: [BoardItem], day: Date) -> YearFocus {
        let stack = items.filter { goal.stack.contains($0.id) }
        let days = goal.date.map { GoalMath.days(from: day, to: $0) } ?? 0
        var focus = YearFocus(caption: "\(goal.title), done", detail: standing(stack), ids: Set(stack.map(\.id) + [goal.id]))
        if goal.isDone { return focus }
        if days > 0 {
            focus.number = "\(days)"
            focus.caption = "\(days == 1 ? "day" : "days") to \(goal.title)"
        } else {
            focus.caption = days == 0 ? "\(goal.title) is today" : "\(goal.title) was \(-days) \(days == -1 ? "day" : "days") ago"
        }
        return focus
    }

    /// Up to three squares by name ("Body fat is 0.4% behind. VO2 max is on
    /// pace"), more as a count ("9 behind, 1 on pace").
    static func standing(_ items: [BoardItem]) -> String? {
        let open = items.filter { !$0.isDone }
        guard !open.isEmpty else { return items.isEmpty ? nil : "All done" }
        let measured = open.filter { $0.pace != .open }
        let behind = measured.filter { if case .behind = $0.pace { true } else { false } }
        let going = measured.count - behind.count
        guard measured.count > 3 else {
            let words = measured.map { item in
                switch item.pace {
                case .behind(let by): "\(item.title) is \(by) behind"
                case .ahead(let by): "\(item.title) is \(by) ahead"
                default: "\(item.title) is on pace"
                }
            }
            return words.isEmpty ? nil : words.joined(separator: ". ")
        }
        return [behind.isEmpty ? nil : "\(behind.count) behind", going == 0 ? nil : "\(going) on pace"]
            .compactMap { $0 }.joined(separator: ", ")
    }
}
