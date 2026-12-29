import SwiftUI

/// A calendar for any day before yesterday.
struct DateBrowserSheet: View {
    @Binding var selectedDate: Date
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appCanvas) private var canvas

    var body: some View {
        NavigationStack {
            DatePicker("Browse date", selection: $selectedDate, in: ...Date(), displayedComponents: .date)
                .datePickerStyle(.graphical)
                .tint(canvas.look.accent)
            .padding(.horizontal, AppLayout.pageHorizontal)
            .frame(maxHeight: .infinity, alignment: .top)
            .background { AppBackground(style: .subtle) }
            .navigationTitle("Pick a day")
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
