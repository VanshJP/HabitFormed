import Foundation

/// What the numbers in a clause are counting.
nonisolated struct Amounts: Sendable {
    /// How many times it was done.
    var times: Int?
    /// A number that could move a goal's own, with the word after it.
    var values: [(value: Double, unit: String, isMoney: Bool)] = []

    private static let others: Set<String> = ["minute", "minutes", "min", "mins", "hour", "hours", "second", "seconds", "rep", "reps",
                                              "set", "sets", "am", "pm", "day", "days", "week", "weeks", "oclock"]
    /// What there can be thousands of.
    private static let thousands: Set<String> = ["users", "customers", "clients", "subscribers", "followers", "downloads", "signups", "members", "views", "visitors", "sales", "orders", "words", "steps"]
    private static let activities: Set<String> = ["run", "workout", "walk", "hik", "swim", "rid", "call", "session", "lesson", "clas",
                                                  "set", "lap", "time"]

    init(_ clause: Clause, unit: String) {
        let words = clause.words
        for (i, word) in words.enumerated() {
            if word.text == "twice" { times = 2 }
            if word.text == "thrice" { times = 3 }
            guard let value = word.value else { continue }
            let next = i + 1 < words.count ? words[i + 1] : nil
            // "4k users", and never "ran 5k".
            if next?.text == "k", Self.thousands.contains(unit) {
                values.append((value * 1_000, i + 2 < words.count ? words[i + 2].text : "", word.isMoney))
                continue
            }
            let after = next?.text ?? ""
            let isDistance = ["mile", "miles", "mi", "km", "k"].contains(after)
            let isOther = isDistance || Self.others.contains(after)
            // "Two runs", "two quick runs", not "two mile run".
            let counted = [next, isOther || i + 2 >= words.count ? nil : words[i + 2]]
            if counted.contains(where: { $0?.text == "times" }) || counted.contains(where: { $0.map { Self.activities.contains($0.stem) } ?? false }) && value <= 10 && !word.isMoney {
                times = Int(value)
            } else if (Self.others.contains(after) && unit != after) || (isDistance && unit != "miles" && unit != "km") {
                continue
            } else {
                values.append((value, after, word.isMoney))
            }
        }
    }

    /// The number meant for this unit: one that names it, else a bare one.
    func value(for unit: String) -> Double? {
        let named = ["$": ["dollar", "dollars", "bucks"], "%": ["percent"], "lb": ["lb", "lbs", "pounds", "pound"], "kg": ["kg", "kilos"]][unit]
            ?? [unit, String(unit.dropLast())]
        if let found = values.first(where: { named.contains($0.unit) || ($0.isMoney && unit == "$") }) { return found.value }
        let foreign: Set<String> = ["percent", "lb", "lbs", "pounds", "kg", "pages", "page", "books", "users", "words"]
        return values.first { !foreign.contains($0.unit) && (!$0.isMoney || ["$", "€", "£"].contains(unit)) }?.value
    }
}
