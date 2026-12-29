import SwiftUI

/// The day's progress: a piece for each habit it asks for, in that habit's
/// color once done, so a perfect day is one bar of every color.
struct DayBar: View {
    /// The colors of the habits done, in Today's order.
    let done: [Color]
    let expected: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<expected, id: \.self) { place in
                Capsule().fill(place < done.count ? done[place].glyphTone : .white.opacity(0.14))
            }
        }
        .frame(height: 5)
        .motion(AppMotion.settle, value: done.count)
        .accessibilityElement()
        .accessibilityLabel(done.count >= expected ? "Perfect day" : "\(done.count) of \(expected) done")
    }
}
