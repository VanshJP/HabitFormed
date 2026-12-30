import AppIntents
import Foundation

nonisolated enum ListenTarget: String, AppEnum {
    case microphone

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Screen"
    static let caseDisplayRepresentations: [ListenTarget: DisplayRepresentation] = [.microphone: "Listening"]
}

/// Opens the app straight into listening. In both targets, for the control.
struct ListenIntent: OpenIntent {
    static let title: LocalizedStringResource = "Speak a log"
    /// Set here; the app reads it, listens, and sets it back to false.
    static let requestKey = "voice.listen"
    /// The App Group's, so it arrives whichever process this ran in.
    static var defaults: UserDefaults { UserDefaults(suiteName: "group.com.vansh.Habit-Formed") ?? .standard }

    @Parameter(title: "Screen") var target: ListenTarget

    init() { target = .microphone }

    @MainActor func perform() async throws -> some IntentResult {
        Self.defaults.set(true, forKey: Self.requestKey)
        return .result()
    }
}
