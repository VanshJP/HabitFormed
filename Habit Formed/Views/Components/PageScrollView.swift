import SwiftUI

/// A vertical page scroller that cannot scroll sideways.
///
/// `ScrollView`'s axes decide which way content is allowed to grow *unbounded*.
/// They do not stop it growing the other way: if any child measures wider than
/// the viewport (a pill row pinned with `.fixedSize()`, a long unbroken word, a
/// fixed-width frame, or ordinary content at an accessibility text size), the
/// scroll view's content size grows with it and UIKit pans horizontally,
/// because a scroll view scrolls on any axis where content exceeds bounds.
/// The page ends up draggable sideways with everything cut off at the right.
/// Clamping the content to the width on offer makes the overflow clip instead.
///
/// The clamp also caps the column at `AppLayout.readableWidth`: in a wide iPad
/// window it centres there instead of stretching, while the scroll view itself
/// (scrolling, the edge effect) still spans the window. No scroll bar: pages
/// are short and the bar only flickers over the cards.
///
/// Never put one inside a scale transition or an animated `scaleEffect`. Fade
/// or slide instead.
struct PageScrollView<Content: View>: View {
    @ViewBuilder var content: Content

    /// The field being typed in, if it asked to be kept in view.
    @State private var typing: TypingField?

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.vertical) {
                // Cap inside, full width outside: a scroll view hugs its content's
                // width, so a capped content alone shrinks the whole scroll view
                // to the column. The zero minimum is the clamp: without it the
                // frame grows with content that is too wide. The container's width
                // would not do, since the container is this scroll view, and it
                // would keep its old width when an iPad turns.
                content
                    .frame(maxWidth: AppLayout.readableWidth)
                    .frame(minWidth: 0, maxWidth: .infinity)
                    .padding(.bottom, typing == nil ? 0 : TypingField.room)
            }
            .scrollIndicators(.hidden)
            // The hard edge draws a line across the sky under a page's title.
            .scrollEdgeEffectStyle(.soft, for: .all)
            .onPreferenceChange(TypingField.Key.self) { typing = $0 }
            .onChange(of: typing) { _, field in
                guard let field else { return }
                withMotion(AppMotion.settle) { reader.scrollTo(field.id, anchor: TypingField.rest) }
            }
        }
    }
}
