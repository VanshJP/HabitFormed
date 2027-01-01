import FoundationModels

/// What the on-device model is told, and the shape its answer must take. The
/// sentence reaches it whole and cut into parts, so it can skip none.
nonisolated struct ModelPrompt {
    static let instructions = """
    A person tells you what they did. Their sentence is cut into numbered parts. For each part, pick the one goal of theirs it counts toward.
    Think about what the activity is: walking or cooking counts toward a body weight goal, putting money away toward a saving goal, a book toward a reading goal. Use none when nothing fits.
    happened: "did" if they really did it, "did not" if not, "plans to" if only planned, "someone else did" if another person.
    Saying where a number stands now is "did". Going without something they are quitting is "did".
    """

    /// Longer than any breath, and few enough to answer in time.
    static let mostParts = 10

    var goals: [Climb]

    /// Everything before the sentence, the same each time, so it can be warmed.
    var prefix: String {
        "Their goals:\n" + goals.indices.map { "- \(names[$0]): \(steps(goals[$0]))" }.joined(separator: "\n") + "\nThey said: "
    }

    func text(_ said: String, parts: [String]) -> String {
        prefix + said + "\nParts:\n" + parts.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
    }

    /// Two goals may share a title, and the choices may not.
    var names: [String] {
        var seen: [String: Int] = [:]
        return goals.map { climb in
            seen[climb.title, default: 0] += 1
            return seen[climb.title]! == 1 ? climb.title : "\(climb.title) (\(seen[climb.title]!))"
        }
    }

    private func steps(_ climb: Climb) -> String {
        if let workouts = climb.workouts { return workouts.examples }
        return climb.legs.isEmpty ? climb.numberName.lowercased() : climb.legs.filter { !climb.isDone($0) }.map(\.title).joined(separator: ", ")
    }

    func schema(hasNumber: [Bool]) throws -> GenerationSchema {
        func choice(_ name: String, _ choices: [String]) -> DynamicGenerationSchema { .init(name: name, anyOf: choices) }
        let goal = choice("Goal", names + ["none"])
        let happened = choice("Happened", ModelItem.Happened.allCases.map(\.rawValue))
        let parts = hasNumber.enumerated().map { i, hasNumber in
            var fields: [DynamicGenerationSchema.Property] = [
                .init(name: "goal", schema: goal),
                .init(name: "happened", schema: happened),
            ]
            if hasNumber {
                fields.append(.init(name: "means", description: "What the number is",
                                    schema: choice("Means\(i)", ModelItem.Amount.allCases.map(\.rawValue))))
            }
            return DynamicGenerationSchema.Property(name: "part\(i + 1)",
                                                    schema: DynamicGenerationSchema(name: "Part\(i + 1)", properties: fields))
        }
        return try GenerationSchema(root: DynamicGenerationSchema(name: "Log", properties: parts), dependencies: [])
    }
}
