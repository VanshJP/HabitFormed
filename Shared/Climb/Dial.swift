import Foundation

/// What the instrument in front of you shows.
nonisolated struct Dial: Equatable, Sendable {
    enum Way: Equatable, Sendable {
        /// Counts down: the days until something, or what is still owed.
        case left
        /// Counts up: what has been done.
        case done
        /// Goes either way: where a number stands.
        case level
        /// Done one time, so there is no number.
        case once
    }

    var value: Double
    /// What one notch changes.
    var notch: Double
    var way: Way
    /// The few words after the number: "of 24 books".
    var words: String
    /// The value written out: "3,800", "21.4", "31:20". Empty for `.once`.
    var text: String
    /// For a plain list row: "1 of 3 this week", "182.0 lb", "12 days".
    var short: String
    /// The unit by itself, for a number given by hand: "users".
    var plain = ""
    /// How much of the whole goal is behind you, 0 to 1.
    var progress = 0.0
    /// Held in seconds and read as a clock.
    var isTime = false
    /// Read off a scale: weight, body fat.
    var isWeighed = false
    /// How many there are to do, for what counts up to it.
    var all: Double?
    /// They are this week's, and more than that can be done.
    var isByWeek = false
    /// What it stood at before today. Only what today can change has one.
    var morning: Double?
    /// The days of this week, for a step of every day.
    var week: WeekKeys?

    /// How many more notches bring it to all there is to do.
    var room: Int? {
        guard way == .done, !isByWeek, let all, value < all else { return nil }
        return Int(((all - value) / notch - 0.000_1).rounded(.up))
    }

    static func once(isDone: Bool) -> Dial {
        let words = isDone ? "done" : "to do"
        return Dial(value: isDone ? 1 : 0, notch: 1, way: .once, words: words, text: "", short: words)
    }

    /// "1 of 3 this week", "9 of 24 books", "$1,200 of $5,000". Past what was
    /// meant it only says how many.
    static func done(_ value: Double, of all: Double, _ words: String, whole: String? = nil, notch: Double = 1, money: String = "") -> Dial {
        let text = value.formatted(.number.precision(.fractionLength(0...1)))
        let words = value > all ? words : "of \(whole ?? "\(all.formatted()) \(words)")"
        return Dial(value: max(value, 0), notch: notch, way: .done, words: words, text: text, short: "\(money)\(text) \(words)", all: all)
    }

    /// "$3,800 left".
    static func left(_ value: Double, notch: Double = 1, _ words: String, money: String = "") -> Dial {
        let value = max(value, 0)
        let text = value.formatted(.number.precision(.fractionLength(0...1)))
        return Dial(value: value, notch: notch, way: .left, words: words, text: text, short: "\(money)\(text) left")
    }

    /// "3 days until it starts".
    static func days(_ count: Int, _ tail: String) -> Dial {
        let count = max(count, 0)
        let days = count == 1 ? "day" : "days"
        return Dial(value: Double(count), notch: 1, way: .left, words: "\(days) \(tail)", text: "\(count)", short: "\(count) \(days)")
    }

    /// One of many, by the plain rules of spelling.
    static func single(_ many: String) -> String {
        let keepsE = ["movies", "cookies", "selfies", "brownies", "smoothies", "hoodies", "pies", "ties"]
        if many.hasSuffix("people") { return many.dropLast(6) + "person" }
        if !keepsE.contains(many.lowercased()) {
            for (end, one) in [("ies", "y"), ("ches", "ch"), ("shes", "sh"), ("sses", "ss"), ("xes", "x")] where many.hasSuffix(end) {
                return many.dropLast(end.count) + one
            }
        }
        return many.hasSuffix("s") && !many.hasSuffix("ss") ? String(many.dropLast()) : many
    }
}
