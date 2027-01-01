import Foundation

/// A goal's number that Apple Health has too.
nonisolated enum HealthNumber: String, CaseIterable, Sendable, Codable {
    case weight, fat, vo2, steps, sleep

    /// A watch or a phone keeps it up to date, so nobody is ever asked for it.
    var isByItself: Bool { self != .weight && self != .fat }
}
