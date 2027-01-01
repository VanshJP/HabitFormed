import SwiftUI

/// One line of what someone wants, while it is being typed. What it comes to is
/// read as the words go in.
@Observable
final class GoalDraft: Identifiable {
    let id = UUID()
    var text: String { didSet { if text != oldValue { look() } } }
    private(set) var plan: Plan?
    /// Where its number stands, for "lose 20 pounds", which goes nowhere until it is
    /// known from where.
    var now = ""
    private(set) var isFromNow = false
    /// What Apple Health has of its number: your weight, and never a bar's.
    private(set) var health: HealthNumber?

    init(_ text: String = "") {
        self.text = text
        look()
    }

    private func look() {
        let words = text.trimmed
        plan = words.count > 2 ? Guide.goal(words) : nil
        health = plan.flatMap { plan in plan.legs.isEmpty ? plan.number.flatMap { Guide.health(in: plan.title, unit: $0.unit) } : nil }
        // From somewhere else it goes somewhere else.
        isFromNow = plan?.asksStart == true && plan?.number.map { number in Guide.goal(words, startingAt: number.start * 1.1)?.number?.target != number.target } == true
    }

    /// Something to do week after week is a habit, and its place is on Today.
    var isHabit: Bool { plan?.number == nil && plan?.legs.count == 1 && plan?.legs[0].goesOn == true }

    /// The goal as it is made, and where its number has come to.
    var begun: (plan: Plan, reading: Double?)? {
        guard let plan, !isHabit else { return nil }
        guard isFromNow else { return (plan, nil) }
        guard let value = plan.number?.value(typed: now.trimmed), value > 0, let from = Guide.goal(text.trimmed, startingAt: value) else { return nil }
        return (from, value)
    }

    var isReady: Bool { isHabit || begun != nil }

    /// Where it goes and what it will be, under its own words.
    var fact: String {
        guard let plan else { return "" }
        if isHabit { return "Habit, \(plan.legs[0].amount(in: nil).firstLowercased)" }
        guard let leg = plan.legs.first else { return health == nil ? "Goal, you enter the number" : "Goal, read from Apple Health" }
        return leg.isOnce ? plan.saysDay ? "Goal, by \(plan.summitOn.dayName)" : "Goal, done once" : "Goal, \(leg.times) times"
    }
}
