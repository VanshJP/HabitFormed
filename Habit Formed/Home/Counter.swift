import SwiftUI

/// What it all comes to: every step so far, small, because the goals under it
/// are what matters. It turns as a key goes down, and nothing here is pressed.
struct Counter: View {
    var year: Year

    @State private var roller = Roller()
    @Environment(\.palette) private var palette

    /// Points to a unit. Smaller than a goal's own number.
    private static let unit: CGFloat = 26

    var body: some View {
        HStack(spacing: 12) {
            // Its shadow may be wider than it is.
            Color.clear.frame(width: drums.span * Self.unit, height: 1.5 * Self.unit)
                .overlay { RollingWheel(roller: roller, start: drums, unit: Self.unit, grip: .none) }
                .onAppear { roller.set(drums) }
                .onChange(of: year.total) { roller.roll(to: drums) }
            Text(year.words).font(.face(.small)).foregroundStyle(palette.quiet)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(year.total) \(year.words)")
        .accessibilityValue(year.added == 0 ? "" : "\(year.added) today")
    }

    private var drums: Drums { Drums(Double(year.total)).since(Drums(Double(year.total - year.added))) }
}
