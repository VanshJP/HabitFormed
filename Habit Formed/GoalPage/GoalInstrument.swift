import SwiftUI

/// What the goal is logged on, as large as it goes.
struct GoalInstrument: View {
    var ask: Ask
    var home: HomeModel
    var type: () -> Void

    @State private var width: CGFloat = 340
    @Environment(\.palette) private var palette

    var body: some View {
        let unit = min(width / 3.56, 104)
        VStack(spacing: 0) {
            if case .key = ask.dial.instrument {
                // Its name is on it.
                KeyTouch(ask: ask, home: home, isAlone: true, type: type).frame(maxWidth: 3.5 * unit).padding(.vertical, 14)
            } else {
                Text(ask.title).font(.face(.step)).multilineTextAlignment(.center)
                InstrumentTouch(ask: ask, home: home, unit: unit, type: type)
                    .frame(width: 3.5 * unit, height: 2.1 * unit)
                Text(ask.dial.caption)
                    .font(.face(.body)).foregroundStyle(palette.quiet)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .motion(Motion.quick, value: ask.dial.caption)
                    .accessibilityHidden(true)
            }
        }
        .padding(.top, 18)
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}
