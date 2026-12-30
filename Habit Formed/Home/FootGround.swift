import SwiftUI

/// What a foot stands on: the panel, with an edge which the page goes in under.
/// It takes a touch that misses what is on it, or that would press what is hidden:
/// a colour alone loses one near its edge to a key behind it.
struct FootGround: View {
    var isEdged: Bool

    @Environment(\.palette) private var palette

    var body: some View {
        palette.panel
            .overlay(alignment: .top) {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.black.opacity(0), .black.opacity(0.1)], startPoint: .top, endPoint: .bottom).frame(height: 7)
                    palette.hairline.frame(height: 0.7)
                }
                .offset(y: -7)
                .opacity(isEdged ? 1 : 0)
                .motion(Motion.quick, value: isEdged)
                .allowsHitTesting(false)
            }
            .contentShape(.rect)
            .onTapGesture {}
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}
