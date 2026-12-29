import SwiftUI

/// A home page's title that opens a menu, its chevron in the look's accent.
/// `isQuiet` is for the part that qualifies the title, such as the year.
struct PageTopTitle: View {
    let text: String
    var isQuiet = false
    var hasMenu = true

    @Environment(\.appCanvas) private var canvas

    var body: some View {
        HStack(spacing: 6) {
            Text(text)
                .font(.title.weight(isQuiet ? .medium : .bold))
                .foregroundStyle(.white.opacity(isQuiet ? 0.6 : 1))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            if hasMenu {
                Image(systemName: "chevron.down")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(canvas.look.accent)
            }
        }
        .frame(minHeight: AppLayout.minHitTarget)
        .contentShape(.rect)
    }
}
