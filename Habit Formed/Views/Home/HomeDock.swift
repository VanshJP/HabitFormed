import SwiftUI

/// The app's two pages, side by side.
enum HomePlace: Hashable {
    case today
    case goals
}

/// The bar both home pages rest on: which page, and the app's one way to add
/// anything.
struct HomeDock: View {
    @Binding var place: HomePlace
    let onAdd: () -> Void

    @Environment(\.glassAppearance) private var glassAppearance

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 0) {
                segment("Today", .today)
                segment("Goals", .goals)
            }
            .background {
                // One pill that travels, so it keeps pace with the pages.
                GeometryReader { proxy in
                    Capsule()
                        .fill(.white.opacity(0.16))
                        .frame(width: proxy.size.width / 2)
                        .offset(x: place == .today ? 0 : proxy.size.width / 2)
                }
            }
            .padding(4)
            .glassEffect(.regular.tint(glassAppearance.glassTint), in: .capsule)
            .shadow(color: .black.opacity(0.2), radius: 8, y: 4)

            Button(action: onAdd) {
                Image(systemName: "plus")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(AppColors.inkOnLight)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(AppColors.solidWhite))
                    .shadow(color: .black.opacity(0.28), radius: 10, y: 4)
            }
            .buttonStyle(GlassPressStyle())
            .accessibilityLabel("Add a habit or goal")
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
            withMotion(AppMotion.slide) { place = value }
        } label: {
            Text(title)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white.opacity(place == value ? 1 : 0.6))
                .frame(maxWidth: .infinity, minHeight: AppLayout.minHitTarget)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(place == value ? [.isButton, .isSelected] : .isButton)
    }
}
