import SwiftUI

/// The day shown, and the way to any other: a menu with yesterday, the
/// calendar and History behind it.
struct DayTitle: View {
    @Binding var selectedDate: Date
    let today: Date
    let onPickDay: () -> Void
    let onHistory: () -> Void

    var body: some View {
        Menu {
            Picker("Day", selection: day) {
                Text("Today").tag(today.startOfDay)
                Text("Yesterday").tag(today.previousDayStart)
            }
            .pickerStyle(.inline)
            .labelsHidden()
            Button("Pick a day", systemImage: "calendar", action: onPickDay)
            Button("History", systemImage: "clock", action: onHistory)
        } label: {
            PageTopTitle(text: title)
        }
        .buttonStyle(GlassPressStyle())
        .accessibilityLabel("\(title), pick a day or open History")
    }

    private var title: String {
        let sameYear = Calendar.current.isDate(selectedDate, equalTo: today, toGranularity: .year)
        return sameYear ? selectedDate.relativeDayName : selectedDate.formatted(.dateTime.month(.abbreviated).day().year())
    }

    private var day: Binding<Date> {
        Binding(get: { selectedDate.startOfDay }, set: { picked in
            Haptics.selection()
            selectedDate = picked == today.startOfDay ? .now : picked
        })
    }
}
