import SwiftUI
import WidgetKit

/// The instrument of the next step, pressed in place.
struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodayWidget", provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
        }
        .configurationDisplayName("Today")
        .description("Your next step, done in one press.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}

private struct TodayWidgetView: View {
    var entry: TodayEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        TodayFace(entry: entry, family: family)
            .panel(warm: entry.isDone)
            .containerBackground(for: .widget) { Palette.Ground().panel(warm: entry.isDone) }
    }
}
