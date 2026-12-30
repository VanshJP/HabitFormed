import SwiftUI

/// A small label, words to type, and a hairline.
struct SheetField: View {
    var label: String
    @Binding var text: String
    var prompt = ""

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.face(.tiny))
                .foregroundStyle(palette.quiet)
                .accessibilityHidden(true)
            TextField(label, text: $text, prompt: Text(prompt), axis: .vertical)
                .font(.face(.step))
                .submitLabel(.done)
                .frame(minHeight: Metrics.touch)
            Rectangle().fill(palette.hairline).frame(height: 1)
        }
    }
}
