import SwiftUI

/// Undo, say it, new goal. Always within a thumb's reach.
struct HomeFoot: View {
    var home: HomeModel
    var listen: () -> Void
    var add: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 0) {
            Color.clear.frame(height: Metrics.touch).overlay(alignment: .leading) { undo }
            microphone
            plus.frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, Metrics.margin - 6)
        .frame(maxWidth: Metrics.column)
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
        // Rows in large type run on beneath it.
        .background {
            LinearGradient(stops: [.init(color: palette.panel.opacity(0), location: 0), .init(color: palette.panel, location: 0.14)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        }
    }

    private var what: String? { home.isUnset ? "" : home.undoes }

    @ViewBuilder private var undo: some View {
        if let what, !home.isListening {
            Button(action: home.undo) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Undo").font(.face(.body)).fontWeight(.semibold)
                    if !what.isEmpty { Text(what).font(.face(.tiny)).foregroundStyle(palette.quiet).lineLimit(1) }
                }
                .frame(minHeight: Metrics.touch)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .padding(.leading, 6)
            .transition(.opacity)
        }
    }

    private var microphone: some View {
        Button(action: listen) {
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
        .motion(Motion.quick, value: home.isListening)
        .accessibilityLabel(home.isListening ? "Stop listening" : "Say what you did")
    }

    private var plus: some View {
        Button(action: add) {
            Image(systemName: "plus").font(.system(size: 22, weight: .medium))
                .frame(width: Metrics.touch, height: Metrics.touch)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .opacity(home.isListening ? 0 : 1)
        .accessibilityLabel("New goal")
    }
}
