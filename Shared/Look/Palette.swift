import SwiftUI

/// The only colours there are: one flat panel, ink on it, and orange, which is
/// you.
nonisolated struct Palette: Equatable, Sendable {
    /// Every page, and what the instruments were baked to sit on.
    var panel: Color
    var ink: Color
    var quiet: Color
    var hairline: Color
    /// What you did, and the one thing to press.
    var flag: Color
    /// Words on `flag`.
    var onFlag = Color.white
    var isWarm = false

    static let day = Palette(
        panel: Color(214, 212, 208), ink: Color(23, 23, 23), quiet: Color(82, 83, 84), hairline: Color(23, 23, 23, 0.13), flag: Color(238, 101, 49)
    )
    static let night = Palette(
        panel: Color(44, 44, 45), ink: Color(237, 237, 237), quiet: Color(173, 174, 176), hairline: Color(237, 237, 237, 0.13), flag: Color(238, 101, 49)
    )
    /// Once the day is done, by day or by night.
    static let warm = Palette(
        panel: Color(230, 107, 63), ink: .white, quiet: Color(255, 255, 255, 0.86), hairline: Color(255, 255, 255, 0.26),
        flag: .white, onFlag: Color(190, 66, 22), isWarm: true
    )

    static func of(_ scheme: ColorScheme) -> Palette { scheme == .dark ? night : day }
}

nonisolated private extension Color {
    init(_ red: Double, _ green: Double, _ blue: Double, _ opacity: Double = 1) {
        self.init(.sRGB, red: red / 255, green: green / 255, blue: blue / 255, opacity: opacity)
    }
}

extension EnvironmentValues {
    /// Set by `.panel()` at the root of each window, sheet, widget and card.
    @Entry var palette: Palette = .day
}

/// Gives everything inside it its colours, following light and dark.
private struct Panel: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var isWarm: Bool

    func body(content: Content) -> some View {
        let palette = isWarm ? .warm : Palette.of(scheme)
        content
            .environment(\.palette, palette)
            .foregroundStyle(palette.ink)
            .tint(palette.flag)
    }
}

extension View {
    func panel(warm: Bool = false) -> some View { modifier(Panel(isWarm: warm)) }
}

extension Palette {
    /// The panel, from edge to edge.
    struct Ground: View {
        @Environment(\.palette) private var palette
        var body: some View { palette.panel.ignoresSafeArea() }
    }
}
