import WidgetKit

/// A day as the widget shows it.
nonisolated struct TodayEntry: TimelineEntry, Sendable {
    let date: Date
    /// The day's handful, worked out once.
    let asks: [Ask]
    /// What each step's instrument shows once it is pressed.
    let pressed: [Ask.ID: Dial]
    let year: Year
    let isEmpty: Bool

    init(date: Date, climbs: [Climb]) {
        self.date = date
        asks = climbs.asks(on: date)
        year = climbs.year(on: date)
        isEmpty = climbs.isEmpty
        let today = Calendar.current.startOfDay(for: date)
        pressed = asks.reduce(into: [:]) { found, ask in
            guard case .step(let leg) = ask.kind, var climb = climbs.first(where: { $0.id == ask.goalID }) else { return }
            if ask.isDone {
                climb.steps.removeAll { $0.legID == leg.id && $0.day == today }
            } else {
                climb.steps.append(.init(legID: leg.id, day: today, at: date))
            }
            found[ask.id] = climb.dial(for: ask.kind, on: date)
        }
    }

    var isDone: Bool { !asks.isEmpty && asks.allSatisfy(\.isDone) }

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
