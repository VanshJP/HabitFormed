import SwiftUI

extension View {
    /// Keeps a field that grows by a few lines in view while it is typed in,
    /// on any `PageScrollView`. The system scrolls to it only once, when it is
    /// picked, so what it gains after that would sit behind the keyboard.
    func keepsInView(typing text: String, isFocused: Bool) -> some View {
        modifier(KeepsInView(text: text, isFocused: isFocused))
    }
}

private struct KeepsInView: ViewModifier {
    let text: String
    let isFocused: Bool

    @Namespace private var id

    func body(content: Content) -> some View {
        content
            .id(id)
            .preference(key: TypingField.Key.self, value: isFocused ? TypingField(id: id, text: text) : nil)
    }
}

/// A field being typed in, told to the page it is on.
nonisolated struct TypingField: Equatable, Sendable {
    let id: Namespace.ID
    let text: String

    /// Where on the page it rests: high up, clear of the keyboard, which
    /// `scrollTo` counts as part of the page.
    static let rest = UnitPoint(x: 0.5, y: 0.25)
    /// What the page gains at its foot meanwhile, so its last field can
    /// come up that far.
    static let room: CGFloat = 400

    struct Key: PreferenceKey {
        static let defaultValue: TypingField? = nil
        static func reduce(value: inout TypingField?, nextValue: () -> TypingField?) {
            value = value ?? nextValue()
        }
    }
}
