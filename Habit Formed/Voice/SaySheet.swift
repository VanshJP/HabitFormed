import SwiftUI

/// What you did, typed, when it cannot be said aloud. Read the same way.
struct SaySheet: View {
    /// The microphone was turned down, which only Settings can change.
    var isRefused: Bool
    var log: (String) -> Void

    @State private var text = ""
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            Form {
                TextField("Flossed and finished a book", text: $text)
                    .focused($isFocused)
                    .submitLabel(.done)
                    .onSubmit(finish)
                if isRefused {
                    Button("Turn on the microphone") { URL(string: UIApplication.openSettingsURLString).map { openURL($0) } }
                }
            }
            .navigationTitle("What did you do?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Log", action: finish).disabled(text.trimmed.isEmpty) }
            }
        }
        .presentationDetents([.height(isRefused ? 260 : 200), .medium])
        .presentationBackground(AppColors.page)
        .onAppear { isFocused = true }
    }

    private func finish() {
        let said = text.trimmed
        dismiss()
        if !said.isEmpty { log(said) }
    }
}
