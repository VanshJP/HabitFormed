import SwiftUI

/// The app's colours. Surfaces and text are the system's, so light and dark come
/// with them. The only colours of our own are the ones habits wear.
enum AppColors {
    /// The app's teal, for a colour picker and the cards: controls take it from
    /// the accent colour.
    static let primary = Color(red: 0.051, green: 0.518, blue: 0.533) // #0D8488

    // MARK: - Surfaces

    nonisolated static let page = Color(.systemGroupedBackground)
    nonisolated static let card = Color(.secondarySystemGroupedBackground)
    /// What is left to fill of a ring, a meter or the slide.
    static let track = Color(.tertiarySystemFill)

    // MARK: - State

    static let success = Color(.systemGreen)
    static let warning = Color(.systemOrange)

    /// How much of a day is done, in the week strip and on the cards.
    static func progressColor(for fraction: Double) -> Color {
        switch fraction {
        case ..<0.001: track
        case ..<1: .accentColor
        default: success
        }
    }

    // MARK: - Habits

    /// What a habit can wear. The first is a new habit's. Kept as hex on the habit,
    /// so changing this list never touches what is saved.
    static let tilePalette: [Color] = [
        primary,                                         // teal
        Color(red: 0.169, green: 0.659, blue: 0.659),    // bright teal
        blue,
        Color(red: 0.349, green: 0.400, blue: 0.651),    // indigo
        Color(red: 0.549, green: 0.361, blue: 0.518),    // plum
        rose,
        Color(red: 0.749, green: 0.471, blue: 0.400),    // copper
        amber,
        Color(red: 0.451, green: 0.624, blue: 0.502),    // sage
        Color(red: 0.298, green: 0.388, blue: 0.494),    // slate
    ]

    static let blue = Color(red: 0.357, green: 0.529, blue: 0.761)
    static let rose = Color(red: 0.800, green: 0.420, blue: 0.520)
    static let amber = Color(red: 0.749, green: 0.576, blue: 0.318)
}

extension Color {
    /// "#0D8488", as a habit keeps it.
    var hexString: String {
        var (r, g, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()))
    }
}
