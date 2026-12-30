import SwiftUI

/// Send it to someone, say it, new goal. Always there, within a thumb's reach.
struct HomeFoot: View {
    var home: HomeModel
    /// Something goes in under it.
    var isEdged: Bool
    var share: () -> Void
    var add: () -> Void

    /// With nothing to say over it.
    static let height = top + RoundKey.size - low
    private static let top: CGFloat = 13
    /// How far the keys reach into the empty space at the end of the screen.
    private static let low: CGFloat = 14

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            HomeLine(home: home)
            HStack(spacing: 0) {
                RoundKey(name: "Share", symbol: "square.and.arrow.up", action: share).disabled(home.isListening)
                Spacer()
                microphone
                Spacer()
                RoundKey(name: "New goal", symbol: "plus", action: add).disabled(home.isListening)
            }
            .padding(.top, Self.top)
            .padding(.bottom, -Self.low)
        }
        .padding(.horizontal, Metrics.margin)
        .frame(maxWidth: Metrics.column)
        .frame(maxWidth: .infinity)
        .background { ground }
        .motion(Motion.quick, value: home.isListening)
    }

    /// Down for as long as it listens, and its mark moves with the voice.
    private var microphone: some View {
        RoundKey(
            name: home.isListening ? "Stop listening" : "Say what you did", symbol: home.isListening ? "waveform" : "mic.fill",
            level: home.isListening ? 0.2 + 0.8 * home.ear.level : 1, isDown: home.isListening, action: home.listen
        )
    }

    /// An edge, which the page goes in under.
    private var ground: some View {
        palette.panel
            .overlay(alignment: .top) {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.black.opacity(0), .black.opacity(0.1)], startPoint: .top, endPoint: .bottom).frame(height: 7)
                    palette.hairline.frame(height: 0.7)
                }
                .offset(y: -7)
                .opacity(isEdged ? 1 : 0)
                .motion(Motion.quick, value: isEdged)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
    }
}
