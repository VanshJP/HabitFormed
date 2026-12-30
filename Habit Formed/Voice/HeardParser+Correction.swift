import Foundation

/// "weighed 178, no, 185" and "I meant 179.2".
nonisolated extension HeardParser {
    private static let marker = #"(?:(?:just|only|no|sorry|actually|wait|oops|i mean|i meant|make (?:that|it)|that should be|correction|it was|its|more like|not) )"#
    private static let onlyMarkers = Pattern("^" + marker + #"*(no|sorry|actually|wait|oops|i mean|correction|not [\d.]+( lb| kg| percent)?)$"#)
    private static let fix = Pattern("^" + marker + #"+([a-z0-9. ]+)$"#)

    /// Words that only say the last thing was wrong.
    func isTakingItBack(_ clause: Clause) -> Bool {
        Self.onlyMarkers.matches(clause.words.map(\.text).joined(separator: " "))
    }

    /// A number that puts an earlier one right: in this sentence, else the
    /// last one written, else the goal on screen.
    func correction(_ clause: Clause, on day: Date, after pending: UUID?, correcting: Bool, last: Heard.Entry?) -> Heard.Entry? {
        let numbers = clause.words.compactMap(\.value)
        guard numbers.count == 1 else { return nil }
        let said = clause.words.map(\.text).joined(separator: " ")
        let rest = Self.fix.first(in: said)?[1]
        let isBare = (rest ?? said).split(separator: " ").allSatisfy { Double($0) != nil || ["lb", "kg", "percent", "pounds", "on", "the", "scale", "today", "this", "morning"].contains($0) }
        guard isBare, correcting || rest != nil else { return nil }
        // "Two books, no wait, just one" puts the count right.
        if var entry = last, case .step(let leg, let count, let amount?) = entry.what {
            entry.what = .step(legID: leg, count: count, amount: amount < 0 ? -numbers[0] : numbers[0])
            return entry
        }
        for id in [pending, lastNumber, matcher.focus].compactMap({ $0 }) {
            if let goal = matcher.profile(id), goal.climb.number != nil { return reading(numbers[0], goal, clause, day) }
        }
        return nil
    }
}
