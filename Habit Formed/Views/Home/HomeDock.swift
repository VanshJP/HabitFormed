import SwiftUI

/// The app's two pages.
enum HomePlace: Hashable {
    case today
    case year
}

/// The bar both home pages rest on: which page, and Send, the app's one
/// solid button, which sends whatever is on screen.
struct HomeDock: View {
    @Binding var place: HomePlace
    let year: Int
    /// False on a page with nothing on it, whose own button is the solid one.
    let canSend: Bool
    let onSend: () -> Void

    @Environment(\.glassAppearance) private var glassAppearance
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 0) {
                segment("Today", .today)
                segment(String(year), .year)
            }
            .padding(4)
            .glassEffect(.regular.tint(glassAppearance.glassTint), in: .capsule)
            .shadow(color: .black.opacity(0.2), radius: 8, y: 4)

            Button {
                onSend()
            } label: {
                Label("Send", systemImage: "square.and.arrow.up")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(canSend ? AppColors.inkOnLight : .white.opacity(0.4))
                    .padding(.horizontal, 20)
                    .frame(minHeight: 52)
                    .background(Capsule().fill(canSend ? AppColors.solidWhite : .white.opacity(0.08)))
                    .shadow(color: .black.opacity(canSend ? 0.28 : 0), radius: 10, y: 4)
            }
            .buttonStyle(GlassPressStyle())
            .disabled(!canSend)
            .motion(AppMotion.settle, value: canSend)
            .accessibilityLabel(place == .today ? "Send this day's report" : "Send your year")
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal, AppLayout.pageHorizontal)
        .padding(.vertical, 8)
        .readableColumn()
    }

    private func segment(_ title: String, _ value: HomePlace) -> some View {
        Button {
            guard place != value else { return }
            Haptics.selection()
            withMotion(AppMotion.settle) { place = value }
        } label: {
            Text(title)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white.opacity(place == value ? 1 : 0.6))
                .frame(maxWidth: .infinity, minHeight: AppLayout.minHitTarget)
                .background {
                    if place == value {
                        Capsule().fill(.white.opacity(0.16)).matchedGeometryEffect(id: "pill", in: pill)
                    }
                }
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(place == value ? [.isButton, .isSelected] : .isButton)
    }
}

extension View {
    /// The zoom between Today and the year: the page left grows or shrinks
    /// as it fades. It scales the page's content, never the scroll view,
    /// whose container width would not settle under a transform.
    func homeZoom(isShown: Bool, hiddenScale: CGFloat) -> some View {
        modifier(HomeZoom(isShown: isShown, hiddenScale: hiddenScale))
    }
}

private struct HomeZoom: ViewModifier {
    let isShown: Bool
    let hiddenScale: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.scaleEffect(isShown || reduceMotion ? 1 : hiddenScale, anchor: .init(x: 0.5, y: 0.3))
    }
}
