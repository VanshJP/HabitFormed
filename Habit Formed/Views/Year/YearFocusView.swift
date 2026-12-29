import SwiftUI

/// The year page's one big number and the sentence under it, drawn on the
/// canvas like History's hero.
struct YearFocusView: View {
    let focus: YearFocus

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let number = focus.number {
                Text(number)
                    .font(.displayNumeral)
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Text(focus.caption)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
            if let detail = focus.detail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .motion(AppMotion.settle, value: focus)
        .accessibilityElement(children: .combine)
    }
}
