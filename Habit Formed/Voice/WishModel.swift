import Foundation
import FoundationModels
import os

/// The on-device model writing down the goals in what was said. It answers in
/// plain lines, since answers in a set shape are refused for a weight or for
/// sugar, and `Wishes` keeps only what is theirs.
enum WishModel {
    static let instructions = """
    A person said something out loud. Write each thing they want to do or reach on its own line, as a short command that starts with its verb.
    Copy their words, in the order they said them. Leave out "I want to", filler, and why they want it.
    Keep every amount, how often, by when, and what it is for. If they change their mind, write only what they changed it to.
    Two different things are two lines.
    Write NONE if they only say what they already did, ask something, or talk about someone else.
    """

    private static let model = SystemLanguageModel(guardrails: .permissiveContentTransformations)
    private static var warm: LanguageModelSession?

    /// Call when the microphone opens, so the answer is not waited for.
    static func prewarm() {
        guard HeardModel.isThere else { return }
        let session = LanguageModelSession(model: model, instructions: instructions)
        session.prewarm()
        warm = session
    }

    /// Its lines as they came. Nil when there is no model, it fails, or
    /// `seconds` pass first.
    static func answer(to said: String, within seconds: Double = 2.5) async -> String? {
        guard HeardModel.isThere else { return nil }
        let session = warm ?? LanguageModelSession(model: model, instructions: instructions)
        warm = nil
        return await inTime(seconds) {
            do {
                return try await session.respond(to: String(said.prefix(400)), options: GenerationOptions(samplingMode: .greedy)).content
            } catch {
                Logger(subsystem: "com.vansh.Habit-Formed", category: "voice").error("No answer: \(error, privacy: .public)")
                throw error
            }
        }
    }
}
