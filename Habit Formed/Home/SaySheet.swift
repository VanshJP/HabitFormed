import SwiftUI

/// What you did, typed, when it cannot be said aloud. Read the same way.
struct SaySheet: View {
    /// The microphone was turned down, which only Settings can change.
    var isRefused: Bool
    var log: (String) -> Void

    @State private var text = ""
    @FocusState private var isTyping: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        SheetPage(detents: [.height(isRefused ? 270 : 220)]) {
            SheetField(label: "What did you do?", text: $text, prompt: "Ran 4 miles and weighed 181")
                .focused($isTyping)
                .onChange(of: text) { if text.contains("\n") { finish() } }
            Button("Log it", action: finish)
                .buttonStyle(.solid)
                .disabled(text.trimmed.isEmpty)
            if isRefused {
                Button("Turn on the microphone") { URL(string: UIApplication.openSettingsURLString).map { openURL($0) } }
                    .buttonStyle(.words)
                    .frame(maxWidth: .infinity)
            }
        }
        .onAppear { isTyping = true }
    }

    private func finish() {
        let said = text.replacingOccurrences(of: "\n", with: " ").trimmed
        dismiss()
        if !said.isEmpty { log(said) }
    }
}
