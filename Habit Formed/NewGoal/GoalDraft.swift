import SwiftUI

/// A goal while it is being typed and looked over.
@Observable
final class GoalDraft {
    var text = ""
    private(set) var plan: Plan?
    private(set) var isThinking = false
    /// Where the number starts, once given. Asked for only when it cannot be
    /// worked out, or to correct it.
    private(set) var start: Double?
    private var asksAgain = false
    /// The number to reach is being given instead.
    private(set) var asksTarget = false
    /// The trail as the person last corrected it. It is never written over,
    /// and every other day is sized from it, so moving one back loses nothing.
    private var corrected: [Climb.Leg]?
    var isCorrected: Bool { corrected != nil }

    /// What the plan would be, when it is known without thinking.
    private(set) var glimpse: Glimpse?
    private var thinking: Task<Void, Never>?

    var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    var needsStart: Bool { plan?.asksStart == true && start == nil || asksAgain || asksTarget }

    /// Reads the words as they are typed.
    func look() {
        let words = trimmed
        glimpse = words.count > 2 ? Guide.known(words, from: .now, startingAt: start).flatMap { Glimpse($0) } : nil
    }

    func think() {
        guard !trimmed.isEmpty, !isThinking else { return }
        let words = trimmed
        if let known = Guide.known(words, from: .now, startingAt: start) {
            plan = known
            return
        }
        isThinking = true
        thinking = Task {
            let found = await Guide.plan(words, from: .now, startingAt: start)
            guard !Task.isCancelled else { return }
            withMotion(Motion.quick) {
                plan = found
                isThinking = false
            }
        }
    }

    /// Back to the words, which are kept.
    func rethink() {
        thinking?.cancel()
        isThinking = false
        plan = nil
        start = nil
        (asksAgain, asksTarget) = (false, false)
        corrected = nil
    }

    func move(to day: Date) {
        guard var plan else { return }
        if let corrected { plan.legs = corrected }
        self.plan = Guide.fit(plan, to: Calendar.current.startOfDay(for: day), from: .now, keepsLegs: isCorrected)
    }

    /// The plan as it stands when begun on a day.
    func plan(from day: Date) -> Plan? {
        guard let plan, day > .now, !isCorrected else { return plan }
        return Guide.fit(plan, to: plan.summitOn, from: day)
    }

    func askStart() { asksAgain = true }
    func askTarget() { asksTarget = true }

    /// The last camp is the number itself, and the others make room for it.
    func aim(at value: Double) {
        asksTarget = false
        guard var plan, let number = plan.number, value != number.start, value != number.target else { return }
        plan.aim(at: value)
        self.plan = plan
        corrected = plan.legs
    }

    /// The trail depends on where it starts, so it is planned again from
    /// there. One that was corrected keeps its legs.
    func begin(at value: Double) {
        guard let day = plan?.summitOn else { return }
        start = value
        asksAgain = false
        if !isCorrected, let again = Guide.known(trimmed, from: .now, startingAt: value) {
            plan = again.summitOn == day ? again : Guide.fit(again, to: day, from: .now)
        } else {
            plan?.start(from: value)
            if isCorrected { corrected = plan?.legs }
        }
    }

    func change(_ leg: Climb.Leg) {
        guard var plan else { return }
        plan.legs.put(leg, number: &plan.number)
        self.plan = plan
        corrected = plan.legs
    }

    /// A step left without words gets back the ones it had.
    func name(_ old: Climb.Leg) {
        guard var leg = plan?.legs.first(where: { $0.id == old.id }), leg.title.trimmed.isEmpty else { return }
        leg.title = old.title
        change(leg)
    }

    func remove(_ leg: Climb.Leg) {
        guard var plan else { return }
        plan.legs.take(off: leg, number: plan.number)
        self.plan = plan
        corrected = plan.legs
    }
}
