import SwiftUI

/// How far along something is, as a slim bar.
struct MeterBar: View {
    var fraction: Double
    var color: Color = .accentColor
    var track: Color = AppColors.track
    var height: CGFloat = 5

    var body: some View {
        GeometryReader { proxy in
            let share = min(max(fraction, 0), 1)
            // Never narrower than its own ends, so that a first step shows.
            Capsule().fill(color).frame(width: share > 0 ? max(proxy.size.width * share, height) : 0)
        }
        .frame(height: height)
        .background(track, in: .capsule)
        .accessibilityHidden(true)
    }
}
