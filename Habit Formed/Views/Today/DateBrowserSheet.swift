import SwiftUI

/// A calendar for reaching days older than the week strip shows, and the way
/// to History, the rest of what is behind today.
struct DateBrowserSheet: View {
    @Binding var selectedDate: Date
    let onHistory: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appCanvas) private var canvas

    var body: some View {
        NavigationStack {
            VStack(spacing: AppLayout.chapterSpacing) {
                DatePicker(
                    "Browse date",
                    selection: $selectedDate,
                    in: ...Date(),
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .tint(canvas.look.accent)

                Panel {
                    Button {
                        Haptics.light()
                        onHistory()
                        dismiss()
                    } label: {
                        ListRowLabel(icon: "clock", tint: .white, title: "History", subtitle: "Streaks, patterns and every day")
                    }
                    .buttonStyle(RowPressStyle())
                }
            }
            .padding(.horizontal, AppLayout.pageHorizontal)
            .frame(maxHeight: .infinity, alignment: .top)
            .background { AppBackground(style: .subtle) }
            .navigationTitle("Browse a day")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Today") {
                        // The date change ticks once, below.
                        selectedDate = .now
                        dismiss()
                    }
                }
            }
            .onChange(of: selectedDate) { _, _ in Haptics.selection() }
        }
    }
}
