import SwiftUI

/// The one thing to press on a screen. Never two at once.
struct SolidButtonStyle: ButtonStyle {
    /// As wide as its words, or as wide as the page.
    var isWide = true

    @Environment(\.palette) private var palette
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.face(.body)).fontWeight(.semibold)
            .monospacedDigit()
            .foregroundStyle(isEnabled ? palette.panel : palette.quiet)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .frame(maxWidth: isWide ? .infinity : nil, minHeight: isWide ? 54 : Metrics.touch)
            .background(palette.ink.opacity(isEnabled ? 1 : 0.1), in: .capsule)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .motion(Motion.quick, value: configuration.isPressed)
    }
}

/// Everything else you can press: words.
struct WordsButtonStyle: ButtonStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.face(.small))
            .foregroundStyle(palette.quiet)
            .frame(minHeight: Metrics.touch)
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

extension ButtonStyle where Self == SolidButtonStyle {
    static var solid: SolidButtonStyle { .init() }
    static var smallSolid: SolidButtonStyle { .init(isWide: false) }
}

extension ButtonStyle where Self == WordsButtonStyle {
    static var words: WordsButtonStyle { .init() }
}
