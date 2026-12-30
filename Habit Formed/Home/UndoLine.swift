import SwiftUI

/// What was just written, and Undo.
struct UndoLine: View {
    var what: String
    var undo: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        Button(action: undo) {
            HStack(spacing: 12) {
                Text(what).foregroundStyle(palette.quiet).lineLimit(2).minimumScaleFactor(0.8)
                Text("Undo").fontWeight(.semibold)
            }
            .font(.face(.body))
            // Two lines keep off the edge over them.
            .padding(.vertical, 5)
            .frame(minHeight: Metrics.touch)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
