import SwiftUI

/// A goal reached: its number, or every step it took, and its days, lit. The
/// one thing left is to tell someone.
struct FinishView: View {
    /// None while it waits behind the page.
    var goal: Climb?
    var year: Year
    var now: Date
    var unit: CGFloat
    var isShown: Bool
    var share: () -> Void
    var leave: () -> Void

    /// Today's part of it has been counted in.
    @State private var isRisen = false
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 12)
            VStack(spacing: 3) {
                Text(goal?.title ?? "").font(.face(.small)).foregroundStyle(palette.quiet)
                Text("Done").font(.face(.title)).accessibilityAddTraits(.isHeader)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, Metrics.margin)
            WheelFace(drums: drums, unit: unit)
                .frame(height: 2.3 * unit)
                .accessibilityElement()
                .accessibilityLabel(dial.map(\.short) ?? "\(year.total) \(words)")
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
        .onChange(of: isShown, initial: true) { rise() }
    }

    /// A number says what it came to better than its steps do.
    private var dial: Dial? { goal.flatMap { goal in goal.number.map { goal.dial(for: .number($0, now: goal.numberNow), on: now) } } }

    private var drums: Drums {
        guard var dial else { return Drums(Double(isRisen ? year.total : year.total - year.added), least: Drums(Double(year.total)).count) }
        let least = Drums(dial).count
        if !isRisen { dial.value = dial.morning ?? dial.value }
        return Drums(dial, least: least)
    }

    private var words: String { dial?.plain ?? (year.total == 1 ? "step" : "steps") }

    private func rise() {
        guard isShown else { return isRisen = false }
        withMotion(.easeOut(duration: 0.3 + 0.25 * Double(min(max(year.added, 1), 6))).delay(0.7)) { isRisen = true }
    }
}
