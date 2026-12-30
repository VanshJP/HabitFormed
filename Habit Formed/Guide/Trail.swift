import Foundation

nonisolated extension Guide {
    /// A goal the library knows by heart.
    struct Trail: Sendable {
        /// What it is, for the tests and nobody else.
        var id: String
        private var match: Pattern
        private var veto: Pattern?
        var write: @Sendable (Order) -> Outline

        /// `match` and `veto` are regular expressions over the bare words.
        init(_ id: String, _ match: String, veto: String? = nil, write: @escaping @Sendable (Order) -> Outline) {
            self.id = id
            self.match = Pattern(match)
            self.veto = veto.map(Pattern.init)
            self.write = write
        }

        func suits(_ words: String) -> Bool { match.matches(words) && veto?.matches(words) != true }
    }

    static func trail(for wish: Wish) -> Trail? {
        wish.words.isEmpty ? nil : library.first { $0.suits(wish.words) }
    }

    static func plan(_ trail: Trail, for wish: Wish, from start: Date, startingAt number: Double?) -> Plan {
        let days = Calendar.current.days(from: start, to: wish.summitOn)
        let start = (number ?? wish.from).flatMap { $0.isFinite && $0 >= 0 && $0 < 1e11 ? $0 : nil }
        let outline = trail.write(Order(wish: wish, days: days, startingAt: start))
        return Plan(title: wish.title, name: outline.name, summitOn: wish.summitOn, number: outline.number,
                    asksStart: outline.asksStart && wish.from == nil, legs: legs(outline.legs, days: days, style: outline.style), outline: outline)
    }
}
