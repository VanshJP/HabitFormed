import SwiftUI

/// The top row both home pages share: the page's title at the leading edge
/// and one glass capsule with adding and Settings.
struct PageTopRow<Title: View>: View {
    let onAdd: () -> Void
    @ViewBuilder let title: Title

    var body: some View {
        HStack(alignment: .center) {
            title
            Spacer(minLength: 8)
            HStack(spacing: 0) {
                Button { onAdd() } label: { door("plus") }
                    .accessibilityLabel("Add a habit or goal")
                NavigationLink { SettingsView() } label: { door("gearshape") }
                    .simultaneousGesture(TapGesture().onEnded { Haptics.light() })
                    .accessibilityLabel("Settings")
            }
            .buttonStyle(GlassPressStyle())
            .padding(.horizontal, 2)
            .headerGlass()
            // Sized first, so the title shrinks instead of the doors.
            .layoutPriority(1)
        }
        .padding(.top, 4)
    }

    private func door(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.body.weight(.semibold))
            .foregroundStyle(.white.opacity(0.9))
            .frame(width: AppLayout.minHitTarget, height: AppLayout.minHitTarget)
            .contentShape(.rect)
    }
}

/// "October ⌄" or "2027": a home page's title, with a chevron in the look's
/// accent when it opens something.
struct PageTopTitle: View {
    let text: String
    var hasMenu = true

    @Environment(\.appCanvas) private var canvas

    var body: some View {
        HStack(spacing: 6) {
            Text(text)
                .font(.title.bold())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            if hasMenu {
                Image(systemName: "chevron.down")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(canvas.look.accent)
            }
        }
        .frame(minHeight: AppLayout.minHitTarget)
        .contentShape(.rect)
    }
}
