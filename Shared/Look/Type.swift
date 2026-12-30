import SwiftUI

/// The system's letters in a few sizes, all growing with Dynamic Type.
nonisolated enum Face: Sendable {
    /// A question, and today's step.
    case title
    /// A row's own words.
    case step
    /// The same, under its goal's name.
    case part
    case body
    case small
    case tiny
}

extension Font {
    static func face(_ style: Face) -> Font {
        switch style {
        case .title: .system(.title, weight: .semibold)
        case .step: .system(.title3, weight: .semibold)
        case .part: .system(.body, weight: .semibold)
        case .body: .system(.body, weight: .medium)
        case .small: .system(.subheadline, weight: .medium)
        case .tiny: .system(.footnote, weight: .medium)
        }
    }

    /// For the card and the widget, whose size never follows the reader.
    static func faceFixed(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font { .system(size: size, weight: weight) }
}
