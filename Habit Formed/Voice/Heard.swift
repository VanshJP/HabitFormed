import Foundation

/// What a sentence asks for. It can log and wish in the same breath.
nonisolated struct Heard: Equatable, Sendable {
    /// Things done, in the order said.
    var entries: [Entry] = []
    /// Not something done but something wanted, in the words said.
    var wish: String?
    /// The words that fit no goal.
    var unplaced: [String] = []
    /// Goals said to have risen or fallen, when nobody has said where they stand.
    var unsaid: [UUID] = []
    /// Entries the two readers did not agree on: not written until someone says yes.
    var guesses: [Entry] = []
    /// Take the last sentence back, or the last of one goal.
    var takeBack: TakeBack?

    struct TakeBack: Equatable, Sendable {
        var goalID: UUID?
        var words: String
    }

    enum What: Equatable, Sendable {
        /// `amount` is how much each time moved the goal's number, when said.
        case step(legID: UUID, count: Int, amount: Double?)
        /// Where the goal's number stands now.
        case reading(Double)
    }

    struct Entry: Equatable, Sendable {
        var goalID: UUID
        var what: What
        /// The part of what was said that this came from.
        var words: String
        /// The start of the day it counts for.
        var day: Date
        /// Set when a reading was said as a rise or fall, so it can be added to
        /// wherever the number stands when it is written.
        var change: Double?
        /// Its day was said with the rest of the sentence, and not understood.
        var isAdrift = false
    }
}

nonisolated extension Heard.Entry {
    var isReading: Bool {
        if case .reading = what { true } else { false }
    }
}
