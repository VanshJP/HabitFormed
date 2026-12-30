import SwiftUI

/// A goal's title. The short name voice and the reminder use follows it.
struct RenameSheet: View {
    var goal: Goal

    @State private var title = ""
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetPage(detents: [.height(220)]) {
            SheetField(label: "Goal", text: $title)
                .focused($isFocused)
            Button("Save", action: save)
                .buttonStyle(.solid)
                .disabled(title.trimmed.isEmpty)
        }
        .onAppear {
            title = goal.title
            isFocused = true
        }
    }

    private func save() {
        if title.trimmed != goal.title { (goal.title, goal.name) = (title.trimmed, title.trimmed) }
        Store.didChange()
        dismiss()
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
