import Foundation

/// A goal's number that Apple Health has too.
nonisolated enum HealthNumber: String, CaseIterable, Sendable, Codable {
    case weight, fat
}
