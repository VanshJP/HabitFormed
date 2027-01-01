import Foundation

/// What one sentence changed, in words a view can show, and enough to take it
/// all back.
nonisolated struct Receipt: Codable, Identifiable, Equatable, Sendable {
    struct Mark: Codable, Equatable, Sendable {
        var at: Date
        var value: Double
        var healthID: UUID?
    }

    struct Taken: Codable, Equatable, Sendable {
        var legID: UUID
        var at: Date

        func isSame(_ other: Taken) -> Bool { legID == other.legID && abs(at.timeIntervalSince(other.at)) < 0.000_5 }
    }

    struct Change: Codable, Identifiable, Equatable, Sendable {
        var id = UUID()
        var goalID: UUID
        /// "Weight", "Books", or the step's own title.
        var label: String
        /// The step that was done, whatever number it moved.
        var step: String?
        var from: String
        var to: String
        /// "13 books left".
        var left: String
        var isUndone = false
        /// The day it counts for.
        var day: Date?

        var steps: [Taken] = []
        var written: Mark?
        /// The same day's reading that `written` replaced.
        var replaced: [Mark] = []

        func holds(_ step: Taken) -> Bool { !isUndone && steps.contains { $0.isSame(step) } }

        /// "Weight 182 to 190", "Weight 181" for a number said again, or for
        /// a day gone by.
        var line: String { from.isEmpty || from == to ? "\(label) \(to)" : "\(label) \(from) to \(to)" }
    }

    var id = UUID()
    var at = Date.now
    var changes: [Change]

    var isUndone: Bool { changes.allSatisfy(\.isUndone) }
}
