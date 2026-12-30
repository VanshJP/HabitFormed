import SwiftUI
import WidgetKit

/// Today's keys, pressed in place.
struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodayWidget", provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
        }
        .configurationDisplayName("Today")
        .description("Today\u{2019}s steps, each done in one press.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}

private struct TodayWidgetView: View {
    var entry: TodayEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        TodayFace(entry: entry, family: family)
            .panel()
            .containerBackground(for: .widget) { Palette.Ground().panel() }
    }
}
