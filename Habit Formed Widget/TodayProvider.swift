import SwiftData
import WidgetKit

/// Now and tomorrow, from the same goals, and no further: every press draws them
/// all again, and one that comes before they are drawn is lost. The system calls
/// this off the main actor.
nonisolated struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        TodayEntry(date: .now, climbs: [])
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (TodayEntry) -> Void) {
        Task { @MainActor in completion(TodayEntry(date: .now, climbs: Self.climbs())) }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<TodayEntry>) -> Void) {
        Task { @MainActor in
            let climbs = Self.climbs()
            let calendar = Calendar.current, now = Date.now
            let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
            let entries = [now, tomorrow].compactMap(\.self).map { TodayEntry(date: $0, climbs: climbs) }
            completion(Timeline(entries: entries, policy: .atEnd))
        }
    }

    /// A context of its own each time, so nothing the app wrote since is
    /// missed.
    @MainActor private static func climbs() -> [Climb] {
        let context = ModelContext(Store.container)
        let sorted = FetchDescriptor<Goal>(sortBy: [SortDescriptor(\.place)])
        return ((try? context.fetch(sorted)) ?? []).map(\.climb)
    }
}
