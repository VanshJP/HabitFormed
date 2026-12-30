import Foundation

/// One row of Home: a step to take, or a number to give.
nonisolated struct Ask: Identifiable, Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case step(Climb.Leg)
        case number(Climb.Number, now: Double)
    }

    var goalID: UUID
    var goalName: String
    /// What you wanted, as you put it.
    var goalTitle: String
    var kind: Kind
    var isDone: Bool
    /// What its instrument shows.
    var dial: Dial
    /// Nothing to do on it yet, or any more: it starts later, waits for its
    /// day, or is reached.
    var isClosed = false

    var id: String {
        switch kind {
        case .step: "\(goalID)-step"
        case .number: "\(goalID)-number"
        }
    }

    var isNumber: Bool { if case .number = kind { true } else { false } }

    var title: String {
        switch kind {
        case .step(let leg): leg.title
        case .number(let number, _): dial.isWeighed && number.unit != "%" ? "Weigh in" : number.question
        }
    }
}
