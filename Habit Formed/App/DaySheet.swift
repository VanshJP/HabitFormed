import SwiftUI

/// Picks the day a goal is for.
struct DaySheet: View {
    @Binding var day: Date
    var from: Date = .now

    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 12) {
            DatePicker("Day", selection: $day, in: from..., displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
            Button("Done") { dismiss() }.buttonStyle(.solid)
        }
        .padding(Metrics.margin)
        .frame(maxWidth: Metrics.column)
        .presentationDetents([.height(500)])
        .modifier(SheetGround())
        .panel()
    }
}

/// The panel behind a sheet, from inside `.panel()`.
struct SheetGround: ViewModifier {
    @Environment(\.palette) private var palette
    func body(content: Content) -> some View { content.presentationBackground(palette.panel) }
}
