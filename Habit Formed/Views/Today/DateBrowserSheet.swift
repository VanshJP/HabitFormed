import SwiftUI

/// A calendar for days older than the week strip shows.
struct DateBrowserSheet: View {
    @Binding var selectedDate: Date
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            DatePicker("Day", selection: $selectedDate, in: ...Date(), displayedComponents: .date)
                .datePickerStyle(.graphical)
                .padding(.horizontal, AppLayout.margin)
                .frame(maxHeight: .infinity, alignment: .top)
                .navigationTitle("Go to a day")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                    ToolbarItem(placement: .primaryAction) {
                        Button("Today") {
                            selectedDate = .now
                            dismiss()
                        }
                    }
                }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(AppColors.page)
    }
}
