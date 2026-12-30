import Foundation

/// A plan in one look: the step it is mostly made of, and how often.
nonisolated struct Glimpse: Equatable, Sendable {
    var step: String
    var amount: String

    init?(_ plan: Plan) {
        guard let leg = plan.legs.first(where: { !$0.isOnce }) ?? plan.legs.first else { return nil }
        step = leg.title
        amount = leg.amount(in: plan.number)
    }
}
