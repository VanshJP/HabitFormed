import Foundation

/// One thing to log: a step to take, or a number to give.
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
    /// "Weight", "Users".
    var numberName = ""
    /// It waits for its day, so there is nothing to press.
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
        case .number: numberName
        }
    }
    /// What its key says: the step, or where the number stands.
    var label: String { isNumber ? dial.short : title }
    /// The goal it is for, under that, unless it is said already.
    var goalLine: String? { label.localizedCaseInsensitiveContains(goalName) ? nil : goalName }
    /// The same, as a reminder asks it.
    var prompt: String {
        guard case .number(let number, _) = kind else { return title }
        return numberName == "Weight" ? "Weigh in" : number.question
    }
}
