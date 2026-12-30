import Foundation

/// What the model found, turned into entries by the same sums the rules use.
nonisolated extension HeardParser {
    /// The sentence as the rules cut it, less the words that only say the last
    /// thing was wrong.
    func parts(of text: String) -> [(clause: Clause, day: Date)] {
        let clauses = Clause.split(String(text.prefix(400))).joined().map(Clause.init)
        return zip(clauses, days(of: clauses)).filter { !isTakingItBack($0.0) && !$0.0.words.isEmpty }.map { ($0.0, $0.1) }
    }

    struct ModelEntry: Equatable, Sendable {
        var entry: Heard.Entry
        var part: Int
        var kind: ModelItem.Amount?
    }

    func heard(_ items: [ModelItem], of parts: [(clause: Clause, day: Date)]) -> [ModelEntry] {
        items.flatMap { item -> [ModelEntry] in
            guard item.happened == .did, parts.indices.contains(item.part), let id = item.goalID,
                  let goal = matcher.profile(id) else { return [] }
            let part = parts[item.part]
            guard case .found(let found) = entry(goal, part.clause, part.day) else { return [] }
            return found.map { .init(entry: $0, part: item.part, kind: item.amount) }
        }
    }
}
