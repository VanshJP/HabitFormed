import SwiftUI

extension EnvironmentValues {
    /// What is behind this page. Pages that are lists have none.
    @Entry var backdrop = Backdrop.plain
}

/// How far up from Today the page is, 0 to 1. By itself, so that only what is
/// behind the page is moved as it scrolls.
@Observable
final class Lift {
    var share: CGFloat = 0
}

/// The drawing behind both pages. It goes up a little as they do, and slower, so it
/// seems further off.
struct BackdropView: View {
    var backdrop: Backdrop
    var lift: Lift

    private static let travel: CGFloat = 90
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
        GeometryReader { proxy in
            BackdropArt(backdrop: backdrop)
                .frame(height: proxy.size.height + Self.travel)
                .offset(y: isStill ? 0 : -Self.travel * lift.share)
        }
        .clipped()
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// The drawing alone, as large as it is given room for.
struct BackdropArt: View {
    var backdrop: Backdrop
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let tones = backdrop.tones(scheme)
        Canvas { context, size in backdrop.draw(in: &context, size: size, tones: tones) }.background(tones.paper)
    }
}

extension View {
    /// A plain card, in the colour that goes with what is behind it.
    func card(radius: CGFloat = AppLayout.radius) -> some View { modifier(CardFill(shape: .rect(cornerRadius: radius, style: .continuous))) }

    /// Words straight on the drawing, kept clear of its lines as a name is on a map.
    func onPaper() -> some View { modifier(Halo()) }
}

private struct CardFill<S: Shape>: ViewModifier {
    var shape: S
    @Environment(\.backdrop) private var backdrop
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View { content.background(backdrop.tones(scheme).card, in: shape) }
}

private struct Halo: ViewModifier {
    @Environment(\.backdrop) private var backdrop
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let paper = backdrop == .plain ? .clear : backdrop.tones(scheme).paper
        content.shadow(color: paper, radius: 1.5).shadow(color: paper, radius: 1.5).shadow(color: paper, radius: 3).shadow(color: paper, radius: 3)
    }
}
