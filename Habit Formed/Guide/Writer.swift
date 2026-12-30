import Foundation
import FoundationModels

/// Asks the model on the device for a trail, and trusts none of it.
nonisolated extension Guide {
    private static let instructions = """
    You are a practical coach. Turn a goal into three to five steps, done in order.
    Each step is one concrete action for a single sitting, at most 24 characters, starting with a verb, sentence case, no period, no dashes.
    The first step takes a few minutes, is done once and can be done today.
    Later steps repeat, usually 2 to 4 times a week, and get harder or closer to the goal.
    If the goal is one event, the last step is that event, done once.
    If the goal has a number, the app keeps count of it: write the actions that move the number, never "track" or "measure" steps.
    Say what to do, never what to avoid. Nothing motivational, never "repeat" or "continue". No diets, calorie counting or medical advice.

    Goal: Keep houseplants alive
    Steps: Check which pots are dry (0 a week). Water the dry pots (2 a week). Wipe the leaves (1 a week).

    Goal: Hold a yard sale
    Steps: Pick the sale day (0 a week). Price one box of things (3 a week). Tell neighbors about it (2 a week). Run the yard sale (0 a week).
    """

    static func written(for wish: Wish, timeout: Duration = .seconds(6.5)) async -> Outline? {
        guard case .available = SystemLanguageModel.default.availability,
              wish.words.filter(\.isLetter).count >= 3 else { return nil }
        let prompt = "Goal: \(wish.title)"

        let (replies, reply) = AsyncStream<ModelTrail?>.makeStream()
        // Off the main actor, so loading the model cannot hold up the clock.
        let request = Task.detached {
            let session = LanguageModelSession(instructions: instructions)
            let response = try? await session.respond(to: prompt, generating: ModelTrail.self,
                                                      options: GenerationOptions(temperature: 0.3, maximumResponseTokens: 600))
            reply.yield(response?.content)
        }
        // Answering on time matters more than waiting for the model to stop.
        let clock = Task.detached {
            try? await Task.sleep(for: timeout)
            reply.yield(nil)
        }
        defer {
            request.cancel()
            clock.cancel()
        }
        var first: ModelTrail?
        for await answer in replies {
            first = answer
            break
        }
        guard !Task.isCancelled, let trail = first else { return nil }
        return outline(trail.steps.map { ($0.title, $0.timesPerWeek) }, for: wish)
    }

    /// The reply made safe: short, clean, in range, none twice.
    static func outline(_ steps: [(title: String, perWeek: Int)], for wish: Wish) -> Outline? {
        var seen: Set<String> = []
        var drafts: [Draft] = []
        // Once a week, ahead of something more frequent, is nearly always an
        // errand it forgot to mark as done once.
        for (index, step) in steps.enumerated() {
            guard let title = clean(step.title, limit: 28), seen.insert(title.lowercased()).inserted else { continue }
            // It likes to repeat what is done once.
            var perWeek = min(max(step.perWeek, 0), 7)
            if perWeek == 1, steps.dropFirst(index + 1).contains(where: { $0.perWeek > 1 }) { perWeek = 0 }
            if perWeek == 1, index == steps.count - 1, finale.matches(title) { perWeek = 0 }
            if title.lowercased().hasSuffix("daily") { perWeek = 7 }
            if errand.matches(title) { perWeek = 0 }
            drafts.append(perWeek == 0 ? .once(title) : .often(title, perWeek * 8, perWeek, most: perWeek * 16))
            if drafts.count == 6 { break }
        }
        guard drafts.count >= 2, drafts.contains(where: { $0.perWeek > 0 }) else { return nil }
        // The first is something for today.
        if drafts[0].perWeek > 0 { drafts.insert(.once("Say what done looks like"), at: 0) }
        let isEvent = drafts.count > 2 && drafts.last?.perWeek == 0
        return Outline(name: shortName(wish.title), style: isEvent ? .ends : .fills, legs: drafts)
    }

    private static let errand = Pattern(#"^(choose|pick|decide|buy|book|gather|register|sign up|enroll|set (a |the |your )?(\w+ )?date|take (the |your )?(\w+ )?(test|exam)|finish the|submit|research|schedule the)\b"#)
    private static let finale = Pattern(#"^(give|run|take|host|hold|perform|present|submit|display|finish|finalize|deliver|celebrate)\b"#)
    private static let dashes = Pattern(#"\s*[—–]\s*|\s+-\s+"#)
    private static let edges = CharacterSet(charactersIn: " .!;:,\"'*•\n\t-")
    private static let numbering = Pattern(#"^\s*(step\s*)?\d+\s*[.):]\s*"#)

    /// Nil when nothing is left, or too much to keep.
    private static func clean(_ text: String, limit: Int) -> String? {
        var clean = dashes.replacing(in: numbering.replacing(in: text, with: ""), with: ", ")
            .trimmingCharacters(in: edges)
            .replacingOccurrences(of: "\n", with: " ")
        guard !clean.isEmpty, clean.count <= limit * 2, !["none", "empty", "n/a"].contains(clean.lowercased()) else { return nil }
        while clean.count > limit, let space = clean.lastIndex(of: " ") { clean = String(clean[..<space]) }
        clean = dangling.replacing(in: clean, with: "").trimmingCharacters(in: edges)
        guard clean.count <= limit, !clean.isEmpty else { return nil }
        return clean.prefix(1).uppercased() + clean.dropFirst()
    }

    private static let dangling = Pattern(#"(\s+(a|an|the|to|and|or|of|for|with|in|on|at|your))+$"#)
}
