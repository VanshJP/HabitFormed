import Foundation

nonisolated extension Climb.Number {
    /// A time to reach, held in seconds.
    static let time = "time"
    /// Read as Apple Health has it, to the tenth. Its real unit says nothing to anyone.
    static let vo2 = "VO2 max"
    /// A night as it is on average. It goes up and down, and is there on its last
    /// day or not at all.
    static let average = "hours a night"

    var isAverage: Bool { unit == Self.average }
    /// Read to the tenth.
    var isFine: Bool { ["lb", "kg", "%", "hours", Self.average, Self.vo2].contains(unit) }
    var isMoney: Bool { ["$", "€", "£"].contains(unit) }
    var isTime: Bool { unit == Self.time }
    /// Written with its sign, or it is only a number: "$500", "18%".
    var isOfItself: Bool { isMoney || unit == "%" }

    /// Asks where it is now.
    var question: String {
        if isTime { return "What\u{2019}s your time now?" }
        if isMoney || ["lb", "kg"].contains(unit) { return "How much now?" }
        if unit == "hours" { return "How many hours now?" }
        if unit == Self.vo2 { return "What\u{2019}s your VO2 max now?" }
        return unit.isEmpty || ["%", "bpm", "points"].contains(unit) ? "What\u{2019}s the number now?" : "How many \(unit) now?"
    }

    /// "340", "10,000 users", "$5,000", "170 lb", "31:20".
    func text(_ value: Double, unit showsUnit: Bool = true) -> String {
        if isTime { return Self.clock(value) }
        let isFine = abs(value) < 100 || ["lb", "kg"].contains(unit)
        let digits = value.formatted(.number.precision(.fractionLength(0...(isFine ? 1 : 0))))
        guard showsUnit, !unit.isEmpty, unit != Self.vo2 else { return digits }
        if isMoney { return unit + digits }
        return unit == "%" ? digits + "%" : "\(digits) \(digits == "1" ? unit.singular : unit)"
    }

    static func clock(_ seconds: Double) -> String {
        let all = Int(max(seconds, 0).rounded())
        let (hours, minutes, rest) = (all / 3_600, all / 60 % 60, all % 60)
        let tail = rest < 10 ? "0\(rest)" : "\(rest)"
        return hours > 0 ? "\(hours):\(minutes < 10 ? "0" : "")\(minutes):\(tail)" : "\(minutes):\(tail)"
    }

    /// What someone typed for this number. A time reads as "31:20", or "4:15"
    /// for hours and minutes when it is that long, with the colons or without.
    func value(typed: String) -> Double? {
        guard isTime else { return try? Double(typed, format: .number) }
        var typed = typed
        if typed.count > 2, typed.count <= 6, typed.allSatisfy(\.isNumber) {
            for i in [2, 5] where typed.count > i { typed.insert(":", at: typed.index(typed.endIndex, offsetBy: -i)) }
        }
        let parts = typed.split(separator: ":", omittingEmptySubsequences: false).map { Double($0) }
        let values = parts.compactMap { $0 }
        guard !values.isEmpty, values.count == parts.count, values.count <= 3 else { return nil }
        let isLong = target >= 3_600
        switch values.count {
        case 3: return values[0] * 3_600 + values[1] * 60 + values[2]
        case 2: return isLong ? values[0] * 3_600 + values[1] * 60 : values[0] * 60 + values[1]
        default: return values[0] * (isLong ? 3_600 : 60)
        }
    }

    /// The value as it would be typed, to start a field with.
    func typed(_ value: Double) -> String {
        isTime ? Self.clock(value) : value.formatted(.number.grouping(.never).precision(.fractionLength(0...1)))
    }
}
