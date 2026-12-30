import SwiftUI

/// A tool, not a step: a small round key with a mark on it. It comes back up by
/// itself, or stays down for as long as what it started goes on.
struct RoundKey: View {
    var name: String
    var symbol: String
    /// How much of the mark is filled in, for one that can show it.
    var level = 1.0
    var isDown = false
    var action: () -> Void

    @State private var isPressed = false
    @Environment(\.palette) private var palette
    @Environment(\.isEnabled) private var isEnabled

    /// Across its opening.
    static let size: CGFloat = 60

    var body: some View {
        let down = isDown || isPressed
        Button(action: action) {
            KeyFace(press: down ? 1 : 0, unit: Self.size / 1.5, isYours: false)
                .overlay {
                    Image(systemName: symbol, variableValue: level)
                        .font(.system(size: 21, weight: .medium))
                        .foregroundStyle(isEnabled ? palette.ink : palette.quiet.opacity(0.5))
                        // Seen from below, what is nearer stands a little higher.
                        .offset(y: down ? 0.6 : -2)
                }
                .motion(down ? Motion.press : Motion.lift, value: down)
                .frame(width: Self.size, height: Self.size)
                .contentShape(.circle)
        }
        .buttonStyle(Pressed(change: press))
        .motion(Motion.quick, value: isEnabled)
        .accessibilityLabel(name)
    }

    private func press(_ isDown: Bool) {
        isPressed = isDown
        guard isDown else { return }
        Haptics.ready()
        Haptics.press()
    }
}
