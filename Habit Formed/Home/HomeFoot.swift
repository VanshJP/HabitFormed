import SwiftUI

/// Send it to someone, say it, new goal. Always there, within a thumb's reach.
struct HomeFoot: View {
    var home: HomeModel
    var share: () -> Void
    var add: () -> Void

    /// With nothing to say over it.
    static let height: CGFloat = 72

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            HomeLine(home: home)
            HStack(spacing: 0) {
                button("Share", "square.and.arrow.up", share).frame(maxWidth: .infinity, alignment: .leading)
                microphone
                button("New goal", "plus", add).frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .padding(.horizontal, Metrics.edge - 8)
        .frame(maxWidth: Metrics.column)
        .frame(maxWidth: .infinity)
        .padding(.top, 14)
        // The goals run on beneath it.
        .background {
            VStack(spacing: 0) {
                LinearGradient(colors: [palette.panel.opacity(0), palette.panel], startPoint: .top, endPoint: .bottom).frame(height: 18)
                palette.panel
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
        .motion(Motion.quick, value: home.isListening)
    }

    private func button(_ name: String, _ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 22, weight: .medium))
                .frame(width: Metrics.touch, height: Metrics.touch)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .opacity(home.isListening ? 0 : 1)
        .accessibilityLabel(name)
    }

    private var microphone: some View {
        Button(action: home.listen) {
            Image(systemName: "mic.fill").font(.system(size: 23, weight: .medium))
                .foregroundStyle(home.isListening ? palette.onFlag : palette.ink)
                .frame(width: 58, height: 58)
                .background {
                    if home.isListening {
                        Circle().fill(palette.flag)
                            .background { Circle().fill(palette.flag.opacity(0.25)).scaleEffect(1.1 + 0.5 * home.ear.level) }
                            .motion(Motion.quick, value: home.ear.level)
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                    }
                }
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(home.isListening ? "Stop listening" : "Say what you did")
    }
}
