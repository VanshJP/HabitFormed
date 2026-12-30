import Foundation

nonisolated extension Guide {
    /// What a trail is asked for.
    struct Order: Sendable {
        var wish: Wish
        var days: Int
        var startingAt: Double?

        var words: String { wish.words }
        var weeks: Double { Double(days) / 7 }
        var amount: Double? { wish.amount?.value }
        var unit: String { wish.amount?.unit ?? "" }
        /// Their pace if they said one.
        func pace(_ usual: Int) -> Int { wish.perWeek ?? usual }
        func says(_ pattern: String) -> Bool { Pattern(pattern).matches(wish.words) }
    }
}
