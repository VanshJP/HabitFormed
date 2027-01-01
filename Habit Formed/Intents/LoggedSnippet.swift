import AppIntents
import SwiftUI

/// What was logged, with one button to take it back. Run again after every
/// tap, so it only reads.
struct LoggedSnippet: SnippetIntent {
    static let title: LocalizedStringResource = "Logged"
    static let isDiscoverable = false

    @Parameter(title: "Log") var receipt: String

    init() {}

    init(receipt: UUID?) { self.receipt = receipt?.uuidString ?? "" }

    @MainActor func perform() async throws -> some IntentResult & ShowsSnippetView {
        .result(view: LoggedView(receipt: UUID(uuidString: receipt).flatMap(Receipts.find)))
    }
}

struct UndoLogIntent: AppIntent {
    static let title: LocalizedStringResource = "Undo"
    static let isDiscoverable = false

    @Parameter(title: "Log") var receipt: String

    init() {}

    init(receipt: UUID) { self.receipt = receipt.uuidString }

    @MainActor func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: receipt), Logbook.undo(id) { await AfterWrite.finish() }
        return .result()
    }
}
