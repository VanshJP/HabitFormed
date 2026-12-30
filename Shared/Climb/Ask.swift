import Foundation

/// One thing to log: a step to take, or a number to give.
nonisolated struct Ask: Identifiable, Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case step(Climb.Leg)
        case number(Climb.Number, now: Double)

        var isStep: Bool { if case .step = self { true } else { false } }
    }

    var goalID: UUID
    var goalName: String
    /// What you wanted, as you put it.
    var goalTitle: String
    var kind: Kind
    var isDone: Bool
    /// What its instrument shows.
    var dial: Dial
    /// "1 of 2 this week", for a goal that is only this.
    var detail: String?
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

    var isNumber: Bool { !kind.isStep }

    /// As many drums as the number it is going to has digits.
    var drums: Int {
        guard case .number(let number, _) = kind else { return Drums(max(dial.all ?? 0, dial.value), unit: dial.unit, step: dial.notch).count }
        return Drums(max(number.target, number.start), unit: dial.unit, step: dial.notch, isTime: dial.isTime).count
    }

    var title: String {
        switch kind {
        case .step(let leg): leg.title
        case .number: numberName
        }
    }
    /// On its key when the goal's name is over it already: that it was done, and
    /// never that it is to be.
    var did: String {
        guard case .step(let leg) = kind, title.localizedCaseInsensitiveCompare(goalTitle) == .orderedSame else { return title }
        return leg.isOnce ? "Did it" : "Did it today"
    }
    /// The goal it is a step of, away from Home, unless it is said already.
    var goalLine: String? { title.localizedCaseInsensitiveContains(goalName) ? nil : goalName }
    /// The same, as a reminder asks it.
    var prompt: String {
        guard case .number(let number, _) = kind else { return title }
        return numberName == "Weight" ? "Weigh in" : number.question
    }
}
