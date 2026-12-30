import Foundation

nonisolated extension Guide {
    /// What was read out of the typed words.
    struct Wish: Sendable {
        /// What they typed, tidied, without its day.
        var title: String
        /// The same, lower case and bare of punctuation, for matching.
        var words: String
        var summitOn: Date
        /// Whether they named the day.
        var saidDay = false
        var amount: Amount?
        /// Where they said the number is now: "from 22% to 15%".
        var from: Double?
        /// A time to reach, in seconds.
        var clock: Double?
        /// Times a week, when they said.
        var perWeek: Int?

        struct Amount: Equatable, Sendable {
            var value: Double
            /// "users", "lb", "%", "$", or empty when none was said.
            var unit: String
        }
    }
}
