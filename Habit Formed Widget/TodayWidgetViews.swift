import AppIntents
import SwiftUI
import WidgetKit

struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodayEntry

    var body: some View {
        Group {
            if let page = entry.page {
                Group {
                    if family == .systemMedium { MediumTodayView(page: page) } else { SmallTodayView(page: page) }
                }
                // Swapped at once, whole. The system would fade one picture into the next,
                // and the small one then stayed as it was under the finger.
                .id(page)
                .transition(.identity)
                .animation(nil, value: page)
            } else {
                Text("Open Habit Formed to start today.").font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
        }
        .containerBackground(.background, for: .widget)
    }
}

/// How much of the day is done. Too small for a button for every habit, so the next
/// one has it.
struct SmallTodayView: View {
    let page: WidgetSnapshot.Page

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DayCount(page: page)
            Spacer(minLength: 8)
            if let next = page.items.first(where: { !$0.isDone && $0.canLog }) ?? page.items.last(where: \.canLog) ?? page.items.first {
                HabitRow(item: next, day: page.day, isNarrow: true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// The day and its week, and beside them up to three habits.
struct MediumTodayView: View {
    let page: WidgetSnapshot.Page

    var body: some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 0) {
                DayCount(page: page)
                Spacer(minLength: 0)
                HStack(spacing: 5) {
                    ForEach(page.week, id: \.date) { day in
                        Circle()
                            .fill(day.isPerfect ? AnyShapeStyle(.green) : day.done > 0 ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary))
                            .frame(width: 9, height: 9)
                    }
                }
                .accessibilityElement()
                .accessibilityLabel("\(page.week.filter(\.isPerfect).count) full days this week")
            }
            .frame(maxHeight: .infinity, alignment: .leading)
            VStack(spacing: 2) {
                if page.items.isEmpty { Text("Nothing due today").font(.footnote).foregroundStyle(.secondary) }
                ForEach(page.three) { HabitRow(item: $0, day: page.day) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct DayCount: View {
    let page: WidgetSnapshot.Page

    /// Of the habits it has, those with a week to be done in as well.
    private var count: String {
        let done = page.items.count(where: \.isDone)
        return page.items.isEmpty ? "Nothing due" : isAll ? "All done" : "\(done) of \(page.items.count)"
    }

    private var isAll: Bool { !page.items.isEmpty && page.items.allSatisfy(\.isDone) }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(page.day.formatted(.dateTime.weekday(.wide))).font(.footnote.weight(.medium)).foregroundStyle(.secondary)
            Text(count)
                .font(.title2.bold()).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(isAll ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
        }
    }
}

/// An empty circle, and a check as soon as it is pressed.
private struct CheckStyle: ToggleStyle {
    var color: Color

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            Image(systemName: configuration.isOn ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(configuration.isOn ? AnyShapeStyle(color) : AnyShapeStyle(.tertiary))
                .frame(width: 36, height: 36)
                .id(configuration.isOn)
                .transition(.identity)
                .animation(nil, value: configuration.isOn)
                .contentShape(.rect)
        }
        .buttonStyle(Steady())
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

/// The check shows the press itself, so nothing fades under the finger.
private struct Steady: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}

/// A habit, and a circle that logs it without opening the app.
private struct HabitRow: View {
    let item: WidgetSnapshot.Item
    let day: Date
    /// No room for its picture: its name has two lines instead.
    var isNarrow = false

    private var color: Color { Color(hex: item.colorHex).glyphTone }

    var body: some View {
        HStack(spacing: 8) {
            if !isNarrow { Image(systemName: item.symbol).font(.footnote).foregroundStyle(color).frame(width: 20) }
            Text(item.title).font(.subheadline).lineLimit(isNarrow ? 2 : 1).foregroundStyle(item.isDone ? .secondary : .primary)
            Spacer(minLength: 4)
            if item.canLog {
                // A toggle shows what was pressed at once, before the widget is drawn again.
                if item.isDone {
                    Image(systemName: "checkmark.circle.fill").font(.title3).foregroundStyle(color).frame(width: 36, height: 36).accessibilityLabel("Logged")
                } else {
                    press.toggleStyle(CheckStyle(color: color)).padding(.trailing, isNarrow ? -7 : 0).accessibilityLabel("Log \(item.title)")
                }
            } else {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "heart")
                    .font(item.isDone ? .title3 : .footnote)
                    .foregroundStyle(item.isDone ? AnyShapeStyle(color) : AnyShapeStyle(.tertiary))
                    .frame(width: 36, height: 36)
                    .accessibilityLabel(item.isDone ? "Logged" : "Logs from Apple Health")
            }
        }
        .frame(minHeight: 36)
    }

    @ViewBuilder private var press: some View {
        if #available(iOS 27, *) {
            Toggle(isOn: false, intent: PressHabitIntent(habitID: item.id, day: day)) { Text(item.title) }
        } else {
            Toggle(isOn: false, intent: LogHabitIntent(habitID: item.id, day: day)) { Text(item.title) }
        }
    }
}
