import SwiftUI

/// A goal reached, and every step it took, lit. The one thing left is to tell
/// someone.
struct FinishView: View {
    var wish: String
    var year: Year
    var unit: CGFloat
    var isShown: Bool
    var share: () -> Void
    var leave: () -> Void

    @State private var count = 0
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 12)
            VStack(spacing: 3) {
                Text(wish).font(.face(.small)).foregroundStyle(palette.quiet)
                Text("Done").font(.face(.title)).accessibilityAddTraits(.isHeader)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, Metrics.margin)
            WheelFace(drums: Drums(Double(count), least: Drums(Double(year.total)).count), unit: unit)
                .frame(height: 2.3 * unit)
                .accessibilityElement()
                .accessibilityLabel("\(year.total) \(words)")
            Text(words).font(.face(.body)).foregroundStyle(palette.quiet).accessibilityHidden(true)
            Spacer(minLength: 20)
            YearDots(year: year, shown: isShown ? 1 : 0, isLit: true)
                .padding(.horizontal, Metrics.margin)
                .frame(maxWidth: Metrics.bench)
            Spacer(minLength: 12)
            VStack(spacing: 2) {
                Button("Share", action: share).buttonStyle(.solid)
                Button("Your goals", action: leave).buttonStyle(.words)
            }
            .padding(.horizontal, Metrics.margin)
            .frame(maxWidth: Metrics.bench)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { count = isShown ? year.total : year.total - year.added }
        .onChange(of: isShown, initial: true) { rise() }
        .onChange(of: year.total) { rise() }
    }

    private var words: String { year.total == 1 ? "step" : "steps" }

    private func rise() {
        guard isShown else { return count = year.total - year.added }
        withMotion(.easeOut(duration: 0.3 + 0.25 * Double(min(year.added, 6))).delay(0.7)) { count = year.total }
    }
}
