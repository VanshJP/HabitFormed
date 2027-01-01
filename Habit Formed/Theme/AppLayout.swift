import SwiftUI

enum AppLayout {
    /// From the edge of the screen to what is on it.
    static let margin: CGFloat = 16
    /// Between two tiles.
    static let gap: CGFloat = 10
    /// Inside a tile or a card.
    static let padding: CGFloat = 14
    static let radius: CGFloat = 16
    static let minHitTarget: CGFloat = 44
    /// The widest a page grows, on an iPad.
    static let readableWidth: CGFloat = 700
}

extension View {
    func readableColumn() -> some View {
        frame(maxWidth: AppLayout.readableWidth).frame(maxWidth: .infinity)
    }
}

/// A tile or a tool under a finger.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1)
            .motion(AppMotion.snap, value: configuration.isPressed)
    }
}
