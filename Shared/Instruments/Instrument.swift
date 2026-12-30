import Foundation

/// The one thing on the screen you can touch, as plain values ready to draw.
/// The app picks it for the step in front of you; nobody chooses or names one.
nonisolated enum Instrument: Equatable, Sendable {
    /// Number drums: counting down, and any number with nothing better.
    case wheel(Drums)
    /// Something done once.
    case key(isDown: Bool)
    /// Something done every day.
    case week(WeekKeys)
    /// Weight and body fat.
    case scale(Tape)
}

nonisolated struct WeekKeys: Equatable, Sendable {
    /// Seven, in the calendar's order.
    var isDown: [Bool]
    var today: Int
    /// "M", "T", and so on.
    var letters: [String]
}

nonisolated struct Tape: Equatable, Sendable {
    var value: Double
    /// Where it stood before today.
    var morning: Double?
    /// One line on it is a tenth.
    static let line = 0.1
}

nonisolated extension Dial {
    var instrument: Instrument {
        if way == .once { return .key(isDown: value > 0) }
        if let week { return .week(week) }
        if way == .level, isWeighed { return .scale(.init(value: value, morning: morning)) }
        return .wheel(Drums(self))
    }

    /// The words under it. A week and a tape do not spell their number out.
    var caption: String {
        switch instrument {
        case .wheel: unit == 1_000 ? "thousand \(words)" : words
        case .key: value > 0 ? words.firstUppercased : ""
        case .week: way == .done ? "\(text) \(words)" : "\(short)"
        case .scale: "\(text) \(words)"
        }
    }

    /// The least that has to be said under a small one, beside its name.
    var tag: String {
        switch instrument {
        case .wheel: way == .level ? (unit == 1_000 ? "thousand \(plain)" : plain) : caption
        case .scale: short
        case .key, .week: ""
        }
    }

    /// Given by hand.
    var isMeasured: Bool { way == .level }

    /// The same dial a little further on, as a finger moves it.
    func at(_ value: Double) -> Dial {
        var dial = self
        dial.value = max(0, value)
        dial.text = isTime ? Climb.Number.clock(dial.value) : dial.value.formatted(.number.precision(.fractionLength(unit < 1 ? 1 : 0)))
        dial.short = short.replacing(text, with: dial.text)
        return dial
    }
}
