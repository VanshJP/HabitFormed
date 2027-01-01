import AppIntents
import CoreSpotlight

/// A goal as Siri and Shortcuts know it.
nonisolated struct GoalEntity: AppEntity, IndexedEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Goal"
    static let defaultQuery = GoalQuery()

    var id: UUID
    var title: String
    /// "my run", "a book", "my weight".
    var nicknames: [String]

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)", subtitle: nil, image: nil,
                              synonyms: nicknames.map { LocalizedStringResource(stringLiteral: $0) })
    }

    init(_ climb: Climb) {
        id = climb.id
        title = climb.title
        var names = [climb.name]
        let tags = Lexicon.tags(of: Words.of(climb.title))
        if let unit = climb.number?.unit, unit.count > 3, unit.hasSuffix("s") { names += ["a \(unit.dropLast())", unit] }
        if ["lb", "kg"].contains(climb.number?.unit ?? ""), !tags.contains("gym") { names += ["my weight", "weight"] }
        if climb.number?.isMoney == true { names += ["savings", "money saved"] }
        for (tag, said) in [("run", "my run"), ("gym", "a workout"), ("meditate", "meditation"), ("walk", "a walk")] where tags.contains(tag) {
            names.append(said)
        }
        nicknames = names
    }

    @MainActor static func all() -> [GoalEntity] { Store.goals().map(\.climb).filter { !$0.isSummited }.map(GoalEntity.init) }
}

nonisolated struct GoalQuery: EntityStringQuery {
    func entities(for identifiers: [UUID]) async throws -> [GoalEntity] {
        await GoalEntity.all().filter { identifiers.contains($0.id) }
    }

    func entities(matching string: String) async throws -> [GoalEntity] {
        await GoalEntity.all().filter { goal in
            ([goal.title] + goal.nicknames).contains { $0.localizedCaseInsensitiveContains(string) || string.localizedCaseInsensitiveContains($0) }
        }
    }

    func suggestedEntities() async throws -> [GoalEntity] { await GoalEntity.all() }
}
