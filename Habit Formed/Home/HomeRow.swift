import SwiftUI

/// Another step, waiting its turn. A tap brings it to the panel.
struct HomeRow: View {
    var ask: Ask
    var tap: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        Button(action: tap) {
            HStack(spacing: 10) {
                Text(ask.title).multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                if ask.isDone { Image(systemName: "checkmark").font(.face(.tiny)).fontWeight(.bold) }
                Text(ask.dial.short).monospacedDigit().foregroundStyle(palette.quiet)
            }
            .font(.face(.body))
            .padding(.vertical, 8)
            .frame(minHeight: 46)
            .overlay(alignment: .bottom) { line }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(ask.title), \(ask.goalName)")
        .accessibilityValue(ask.isDone ? "\(ask.dial.short), done" : ask.dial.short)
        .accessibilityAddTraits(.isButton)
    }

    /// The hairline between rows, inked as far as the goal has come.
    private var line: some View {
        GeometryReader { proxy in
            palette.hairline
                .overlay(alignment: .leading) { palette.ink.opacity(0.5).frame(width: proxy.size.width * ask.dial.progress) }
        }
        .frame(height: 1.5)
        .clipShape(.capsule)
    }
}
