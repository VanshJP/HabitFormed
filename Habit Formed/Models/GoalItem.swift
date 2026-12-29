import SwiftUI

/// A goal or a habit of one year, as a plain value: what the Goals page, a
/// goal's sheet and the card you send all draw.
nonisolated struct GoalItem: Identifiable, Hashable, Sendable {
    let id: UUID
    let isHabit: Bool
    let title: String
    let symbol: String
    let colorHex: String
    let kind: GoalKind
    let current: Double
    let target: Double
    let start: Double?
    /// The first day that counts.
    let from: Date
    let unit: String
    let health: GoalHealthSource
    /// The day it is for, when it has one of its own.
    let date: Date?
    /// The steps under it, then the habits that feed it.
    let children: [UUID]
    let isDone: Bool
    var fill: Double
    /// Where the fill would be today if it went evenly.
    let expected: Double?
    let pace: GoalPace
    /// How many of its steps are done, once it is on a tree (`YearPlan`).
    var stepsDone = 0
    var stepCount = 0

    var color: Color { Color(hex: colorHex) }

    /// Done, or how it stands: "On pace", "0.4% behind", "Any time this year".
    func status(today: Date) -> String {
        if isDone { return "Done" }
        if kind == .reach, start == nil { return "Where are you now?" }
        if kind != .once, from > today, current == 0 || pace == .open {
            let days = GoalMath.days(from: today.startOfDay, to: from)
            if days <= 31 { return days == 1 ? "Starts tomorrow" : "Starts in \(days) days" }
            return "Starts " + from.formatted(.dateTime.month(.abbreviated).day())
        }
        if kind == .once {
            guard let date else { return stepCount > 0 ? stepsText : "Any time this year" }
            let days = GoalMath.days(from: today.startOfDay, to: date)
            switch days {
            case 0: return "Today"
            case 1: return "Tomorrow"
            case 2...: return "In \(days) days"
            default: return "Was " + date.formatted(.dateTime.month(.abbreviated).day())
            }
        }
        switch pace {
        case .open:
            if kind == .run { return current > 0 ? "Keep going" : "Starts today" }
            return health != .none && current == 0 ? "Waiting for Apple Health" : "Starts today"
        case .onPace: return "On pace"
        case .ahead(let by): return "\(by) ahead"
        case .behind(let by): return "\(by) behind"
        }
    }

    /// The number it is about, and what that is out of.
    var value: (number: String, of: String) {
        let span = abs(target - (start ?? 0))
        func short(_ value: Double) -> String {
            if unit == "hours" { return (value * 60).minutesAsDuration }
            return GoalMath.number(value, span: span) + (unit == "%" ? "%" : "")
        }
        let noun = unit == "%" || unit == "hours" || unit.isEmpty ? "" : " " + unit
        switch kind {
        case .once: return ("", "")
        case .count: return (short(current), "of \(short(target))\(noun)")
        case .run: return (short(current), "of \(short(target)) days in a row")
        case .average: return current > 0 ? (short(current), "holding \(short(target))\(noun)") : (short(target), "\(noun) to hold".trimmingCharacters(in: .whitespaces))
        case .reach: return start == nil ? (short(target), "\(noun) to reach".trimmingCharacters(in: .whitespaces)) : (short(current), "going to \(short(target))\(noun)")
        }
    }

    /// "2 of 5 steps".
    var stepsText: String { "\(stepsDone) of \(stepCount) \(stepCount == 1 ? "step" : "steps")" }

    /// One line under its name on a tree: the number and, when it is worth a
    /// look, the pace; the day for something that happens once. Nil when the
    /// name says it all.
    func line(today: Date, isNext: Bool) -> String? {
        if isDone { return "Done" }
        if kind == .once {
            let fact = date == nil && stepCount == 0 ? nil : status(today: today)
            guard isNext else { return fact }
            return fact.map { "Next, " + $0.prefix(1).lowercased() + $0.dropFirst() } ?? "Next"
        }
        // The name has said the number; what is missing is where it starts.
        if kind == .reach, start == nil { return isNext ? "Next, where are you now?" : status(today: today) }
        let number = (isNext ? "Next, " : "") + "\(value.number) \(value.of)"
        switch pace {
        case .behind(let by): return "\(number), \(by) behind"
        case .ahead(let by): return "\(number), \(by) ahead"
        default: return number
        }
    }

    /// The number on the card at the top of a tree: its own, or its steps.
    /// Empty for a number to reach whose start is not known yet: the name has
    /// said the rest.
    var headline: (number: String, of: String) {
        if kind == .once { return ("\(stepsDone)", "of \(stepCount) \(stepCount == 1 ? "step" : "steps")") }
        let value = value
        guard kind == .reach else { return value }
        guard let start else { return ("", "") }
        // The name over it has already said what is being counted.
        let isUp = target > start
        let named = !unit.isEmpty && title.localizedStandardContains(unit) ? value.of.replacingOccurrences(of: " " + unit, with: "") : value.of
        return (value.number, isUp ? named.replacingOccurrences(of: "going to", with: "of") : named)
    }

    /// How it stands, beside that number.
    func standing(today: Date) -> String? {
        kind == .once && date == nil && !isDone ? nil : status(today: today)
    }

    /// For VoiceOver: name, number, then how it stands.
    func spoken(today: Date) -> String {
        let value = value
        let number = kind == .once ? "" : ", \(value.number) \(value.of)"
        let status = status(today: today)
        return title + number + ", " + status.prefix(1).lowercased() + status.dropFirst()
    }
}
