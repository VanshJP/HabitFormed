import Foundation

/// What Apple Health can check off by itself.
nonisolated enum HealthKind: String, CaseIterable, Sendable, Codable {
    case run, walk, hike, ride, swim, strength, yoga, mindful
}
