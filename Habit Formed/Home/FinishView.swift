import SwiftUI

/// Orange: the day done, or a goal reached. The count goes up by what today
/// added, and there is nothing more to do.
struct FinishView: View {
    var title: String
    var wish: String?
    var year: Year
    var unit: CGFloat
    /// The words of the one way on.
    var leave: String
    var isShown: Bool
    var tap: () -> Void

    @State private var count = 0
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 12)
            VStack(spacing: 3) {
                if let wish { Text(wish).font(.face(.small)).foregroundStyle(palette.quiet) }
                Text(title).font(.face(.title)).accessibilityAddTraits(.isHeader)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, Metrics.margin)
            WheelFace(drums: Drums(Double(count), least: Drums(Double(year.total)).count), unit: unit, isWarm: true)
                .frame(height: 2.3 * unit)
                .accessibilityElement()
                .accessibilityLabel("\(year.total) \(words)")
            Text(words).font(.face(.body)).foregroundStyle(palette.quiet).accessibilityHidden(true)
            Spacer(minLength: 20)
            YearDots(year: year, shown: isShown ? 1 : 0)
                .padding(.horizontal, Metrics.margin)
                .frame(maxWidth: Metrics.bench)
            Spacer(minLength: 12)
            Button(leave, action: tap).buttonStyle(.words)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { count = isShown ? year.total : year.total - year.added }
        .onChange(of: isShown, initial: true) { rise() }
        .onChange(of: year.total) { rise() }
    }

    private var words: String { year.total == 1 ? "step so far" : "steps so far" }

    private func rise() {
        guard isShown else { return count = year.total - year.added }
        withMotion(.easeOut(duration: 0.3 + 0.25 * Double(min(year.added, 6))).delay(0.7)) { count = year.total }
    }
}

/// A circle that opens from the instrument until it covers everything.
struct Flood: Shape {
    var share: Double
    var middle: CGPoint

    var animatableData: Double {
        get { share }
        set { share = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let radius = hypot(rect.width, rect.height) * share
        return Path(ellipseIn: CGRect(x: middle.x - radius, y: middle.y - radius, width: radius * 2, height: radius * 2))
    }
}
