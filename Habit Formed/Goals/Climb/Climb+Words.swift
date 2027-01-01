import Foundation

nonisolated extension Climb {
    /// What a step is called when it is a day gone without something.
    static var without: String { "A day without " }

    /// More than what was typed: steps that came with it, in an earlier version.
    var hasPlan: Bool { legs.count > 1 || isGivenByHand && !legs.isEmpty || legs.contains { $0.adds > 1 } }
}

nonisolated extension String {
    /// One of many, by the plain rules of spelling.
    var singular: String {
        let keepsE = ["movies", "cookies", "selfies", "brownies", "smoothies", "hoodies", "pies", "ties"]
        if hasSuffix("people") { return dropLast(6) + "person" }
        if !keepsE.contains(lowercased()) {
            for (end, one) in [("ies", "y"), ("ches", "ch"), ("shes", "sh"), ("sses", "ss"), ("xes", "x")] where hasSuffix(end) {
                return dropLast(end.count) + one
            }
        }
        return hasSuffix("s") && !hasSuffix("ss") ? String(dropLast()) : self
    }
}

nonisolated extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var firstLowercased: String { prefix(1).lowercased() + dropFirst() }
}
