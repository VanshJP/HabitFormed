import Foundation

nonisolated extension Guide {
    enum Style: Sendable {
        /// Training for something: stops at what a person needs.
        case ends
        /// The same, but when time is short the hardest legs go first, so
        /// nothing jumps.
        case gentle
        /// A habit or a total: runs to the day.
        case fills
    }
}
