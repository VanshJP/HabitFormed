import WidgetKit

/// A day as the widget shows it.
nonisolated struct TodayEntry: TimelineEntry, Sendable {
    let date: Date
    /// The day's handful, worked out once.
    let asks: [Ask]
    let year: Year
    let isEmpty: Bool

    init(date: Date, climbs: [Climb]) {
        self.date = date
        asks = climbs.asks(on: date)
        year = climbs.year(on: date)
        isEmpty = climbs.isEmpty
    }

    var isDone: Bool { !asks.isEmpty && asks.allSatisfy(\.isDone) }

    /// No more keys than there is room for. Past a handful, the extra ones are
    /// done.
    var keys: [Ask] {
        var keys = asks
        while keys.count > [Climb].handful, let extra = keys.lastIndex(where: \.isDone) { keys.remove(at: extra) }
        return keys
    }

    /// What to do next: steps before numbers.
    var next: [Ask] {
        let open = asks.filter { !$0.isDone }
        return open.filter { !$0.isNumber } + open.filter(\.isNumber)
    }

    /// Said when there is nothing to press.
    var word: String? {
        if isEmpty { "Add a goal" } else if isDone { "Done for today" } else if asks.isEmpty { "Nothing today" } else { nil }
    }
}
