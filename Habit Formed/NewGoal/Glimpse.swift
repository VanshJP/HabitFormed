import Foundation

/// A plan in one look: the step it is mostly made of, and its instrument.
nonisolated struct Glimpse: Equatable, Sendable {
    var instrument: Instrument
    var step: String
    var amount: String

    init?(_ plan: Plan, on date: Date = .now) {
        guard let leg = plan.legs.first(where: { !$0.isOnce }) ?? plan.legs.first else { return nil }
        let climb = Climb(title: plan.title, name: plan.name, startsOn: date, summitOn: plan.summitOn, number: plan.number, legs: plan.legs)
        var dial = climb.dial(for: .step(leg), on: date)
        // Nothing has been done, so nothing in it is orange.
        dial.morning = nil
        instrument = dial.instrument
        step = leg.title
        amount = leg.amount(in: plan.number)
    }
}
