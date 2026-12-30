import SwiftUI

/// A goal by name, and how far it has come. Tap it for its page.
struct GoalRow: View {
    var row: Board.Row
    /// Before today, so there is nothing left to log.
    var isReached = false
    var open: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        Button(action: open) {
            VStack(spacing: 0) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 14) { title.fixedSize(); Spacer(minLength: 0); standing }
                    VStack(alignment: .leading, spacing: 1) { title; standing }.frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 8)
                .frame(minHeight: 48)
                progress
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.title)
        .accessibilityValue(isReached ? "Done" : row.standing)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Opens the goal")
    }

    private var title: some View {
        Text(row.title).font(.face(.body)).foregroundStyle(isReached ? palette.quiet : palette.ink).multilineTextAlignment(.leading)
    }

    @ViewBuilder private var standing: some View {
        if isReached {
            Image(systemName: "checkmark").font(.face(.tiny)).fontWeight(.bold).foregroundStyle(palette.quiet)
        } else {
            Text(row.standing).font(.face(.small)).monospacedDigit().foregroundStyle(palette.quiet).contentTransition(.numericText())
        }
    }

    /// The hairline under a goal, inked as far as it has come.
    private var progress: some View {
        GeometryReader { proxy in
            palette.hairline.overlay(alignment: .leading) { palette.ink.opacity(0.5).frame(width: proxy.size.width * row.progress) }
        }
        .frame(height: 1.5)
        .clipShape(.capsule)
        .motion(Motion.roll, value: row.progress)
    }
}
