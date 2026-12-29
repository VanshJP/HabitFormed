import SwiftUI

/// The top row both home pages share: the page's title at the leading edge
/// and one glass capsule with sharing it and Settings.
struct PageTopRow<Title: View>: View {
    let shareLabel: String
    /// False on a page with nothing on it yet.
    let canShare: Bool
    let onShare: () -> Void
    @ViewBuilder let title: Title

    var body: some View {
        HStack(alignment: .center) {
            title
            Spacer(minLength: 8)
            HStack(spacing: 0) {
                Button {
                    Haptics.light()
                    onShare()
                } label: {
                    door("square.and.arrow.up").opacity(canShare ? 1 : 0.35)
                }
                .disabled(!canShare)
                .accessibilityLabel(shareLabel)
                NavigationLink { SettingsView() } label: { door("gearshape") }
                    .simultaneousGesture(TapGesture().onEnded { Haptics.light() })
                    .accessibilityLabel("Settings")
            }
            .buttonStyle(GlassPressStyle())
            // The capsule keeps its size, so its glyphs do too.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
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
