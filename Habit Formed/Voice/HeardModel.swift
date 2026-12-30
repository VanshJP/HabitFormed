import Foundation
import FoundationModels

/// The on-device model reading a whole sentence. It chooses from what it is
/// given, and never says a number: those are read from the sentence.
enum HeardModel {
    private static var warm: (prefix: String, session: LanguageModelSession)?

    static var isThere: Bool { SystemLanguageModel.default.availability == .available }

    /// Call when the microphone opens, so the answer is not waited for.
    static func prewarm(_ climbs: [Climb]) {
        guard isThere else { return }
        let prompt = ModelPrompt(goals: climbs.filter { !$0.isSummited })
        let session = LanguageModelSession(instructions: ModelPrompt.instructions)
        session.prewarm(promptPrefix: Prompt(prompt.prefix))
        warm = (prompt.prefix, session)
    }

    /// Nil when there is no model, it fails, or `seconds` pass first.
    static func read(_ said: String, parts: [String], among climbs: [Climb], within seconds: Double = 4) async -> [ModelItem]? {
        let prompt = ModelPrompt(goals: climbs.filter { !$0.isSummited })
        let parts = Array(parts.prefix(ModelPrompt.mostParts))
        guard isThere, !parts.isEmpty, !prompt.goals.isEmpty else { return nil }
        return await first(within: seconds) { try await ask(String(said.prefix(400)), parts, prompt) }
    }

    private static func ask(_ said: String, _ parts: [String], _ prompt: ModelPrompt) async throws -> [ModelItem] {
        let ready = warm?.prefix == prompt.prefix ? warm?.session : nil
        warm = nil
        let session = ready ?? LanguageModelSession(instructions: ModelPrompt.instructions)
        let hasNumber = parts.map { part in
            part.localizedCaseInsensitiveContains("twice") || Words.of(part).contains { $0.value != nil }
        }
        let content = try await session.respond(
            to: prompt.text(said, parts: parts),
            schema: prompt.schema(hasNumber: hasNumber),
            options: GenerationOptions(samplingMode: .greedy)
        ).content
        let names = prompt.names
        return try parts.indices.map { i in
            let thing = try content.value(GeneratedContent.self, forProperty: "part\(i + 1)")
            func text(_ key: String) throws -> String { try thing.value(String.self, forProperty: key) }
            let goal = names.firstIndex(of: try text("goal")).map { prompt.goals[$0] }
            return ModelItem(
                part: i, goalID: goal?.id,
                happened: ModelItem.Happened(rawValue: try text("happened")) ?? .not,
                amount: hasNumber[i] ? ModelItem.Amount(rawValue: try text("means")) : nil)
        }
    }

    /// The answer, or nothing once the time is up, whether or not the model
    /// stops when told to.
    private static func first(within seconds: Double, _ work: @escaping () async throws -> [ModelItem]) async -> [ModelItem]? {
        await withCheckedContinuation { continuation in
            var isAnswered = false
            func answer(_ items: [ModelItem]?) {
                guard !isAnswered else { return }
                isAnswered = true
                continuation.resume(returning: items)
            }
            let asking = Task { answer(try? await work()) }
            Task {
                try? await Task.sleep(for: .seconds(seconds))
                asking.cancel()
                answer(nil)
            }
        }
    }
}
