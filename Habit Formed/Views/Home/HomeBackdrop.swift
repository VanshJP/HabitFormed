import SwiftUI

/// What stands behind the home pages: the app's canvas and, in a landscape,
/// the land along the foot of the screen, behind the dock. It holds still
/// while a page scrolls, and as the pages slide it drifts a little and dims.
struct HomeBackdrop: View {
    let place: HomePlace
    /// The goals page has something on it to read.
    let hasGoals: Bool

    @Environment(\.appCanvas) private var canvas
    @Environment(\.dayPart) private var dayPart

    /// The goals' steps are written straight on the canvas, so the land goes
    /// dim behind them. Today's habits bring their own glass.
    private let goalsOpacity = 0.38

    var body: some View {
        ZStack {
            AppBackground()
            if let scene = canvas.scene {
                SceneLand(scene: scene, time: dayPart, drift: place == .today ? 1 : -1)
                    .opacity(place == .goals && hasGoals ? goalsOpacity : 1)
                    .transition(.opacity)
            }
        }
        .motion(AppMotion.settle, value: dayPart)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The land itself, as wide as the screen and a little over, so it has room
/// to drift.
private struct SceneLand: View {
    let scene: CanvasScene
    let time: DayPart
    let drift: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The share of the width kept spare on each side.
    private let spare: CGFloat = 0.03
    /// Narrow windows on iPad crop the wide art rather than shrink it.
    private let minHeight: CGFloat = 340
    /// How much of the screen the land may stand in. On a wide, short window
    /// it sinks, by up to a fifth of itself, to leave the page some sky.
    private let maxShare: CGFloat = 0.46

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let tallest = proxy.size.height * maxShare
            Image(scene.imageName(at: time))
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: width * (1 + spare * 2))
                .frame(minHeight: minHeight)
                .fixedSize(horizontal: false, vertical: true)
                .background { afterglow }
                .visualEffect { land, geometry in
                    let height = geometry.size.height
                    return land.offset(y: min(max(0, height - tallest), height * 0.2))
                }
                .offset(x: reduceMotion ? 0 : drift * width * spare)
                .frame(width: width, height: proxy.size.height, alignment: .bottom)
                .clipped()
        }
        .ignoresSafeArea()
    }

    /// The land's own sky carried on above it, so the picture has no top edge
    /// on a tall screen.
    private var afterglow: some View {
        let colors = scene.sky(at: time)
        let sky = colors.high.mix(with: colors.low, by: 0.5)
        return LinearGradient(
            stops: [
                .init(color: sky.opacity(0), location: 0),
                .init(color: sky.opacity(0.4), location: 0.28),
                .init(color: sky.opacity(0.9), location: 0.55),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .scaleEffect(y: 2, anchor: .bottom)
    }
}
