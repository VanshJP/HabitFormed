import SwiftUI

/// The goal something is done for, if there is one.
struct PartMenu: View {
    @Binding var partOf: UUID?
    /// Those it can be for.
    var wholes: [Climb]

    @Environment(\.palette) private var palette

    var body: some View {
        if !wholes.isEmpty {
            Menu {
                Picker("For", selection: $partOf) {
                    Text("On its own").tag(UUID?.none)
                    ForEach(wholes) { Text($0.title).tag(UUID?.some($0.id)) }
                }
            } label: {
                words
                    .font(.face(.body))
                    .multilineTextAlignment(.leading)
                    .frame(minHeight: Metrics.touch)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .tint(palette.ink)
            .accessibilityHint("Changes what it is for")
        }
    }

    private var words: Text {
        guard let whole = wholes.first(where: { $0.id == partOf }) else { return Text("Connect to a goal").underline(pattern: .dot, color: palette.quiet) }
        return Text("\(Text("for").foregroundStyle(palette.quiet)) \(Text(whole.title).underline(pattern: .dot, color: palette.quiet))")
    }
}
