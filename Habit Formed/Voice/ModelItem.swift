import Foundation

/// What the on-device model made of one part of a sentence, in the choices it
/// was given.
nonisolated struct ModelItem: Equatable, Sendable {
    enum Happened: String, CaseIterable, Sendable {
        case did, not = "did not", planned = "plans to", other = "someone else did"
        case wish = "wants a new goal", undo = "take back"
    }

    /// What a number in the part is.
    enum Amount: String, CaseIterable, Sendable {
        case count, added, taken = "taken away", total = "total now"
    }

    /// Which part, from 0.
    var part: Int
    var goalID: UUID?
    var happened: Happened
    var amount: Amount?
}
