import Foundation

/// Which card the report makes: the day, the last seven days, or the year so far.
nonisolated enum ReportScope: String, CaseIterable, Identifiable, Sendable {
    case day, week, year

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

/// An Apple Health number the day's card can carry. Kept by raw value in
/// `AppPreferences.reportMetrics`; do not rename cases.
nonisolated enum ReportMetric: String, CaseIterable, Identifiable, Sendable {
    case steps, exercise, sleep, mindful
    /// Eaten, burned and the difference.
    case calories
    /// Protein, carbs and fat in grams.
    case macros

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

/// What is on a report. Everything but the Health numbers is, until it is taken off.
nonisolated struct ReportOptions: Sendable, Hashable {
    var hiddenHabitIDs: Set<UUID> = []
    var showStreaks = true
    var showNotes = true
    var metrics: Set<ReportMetric> = []
    /// A line for this card only ("Rest day tomorrow"). Not kept.
    var note = ""

    // MARK: - As they are kept

    static func hiddenIDs(from raw: String) -> Set<UUID> { Set(raw.split(separator: ",").compactMap { UUID(uuidString: String($0)) }) }
    static func raw(from ids: Set<UUID>) -> String { ids.map(\.uuidString).sorted().joined(separator: ",") }

    static func metrics(from raw: String) -> Set<ReportMetric> { Set(raw.split(separator: ",").compactMap { ReportMetric(rawValue: String($0)) }) }
    static func raw(from metrics: Set<ReportMetric>) -> String { ReportMetric.allCases.filter(metrics.contains).map(\.rawValue).joined(separator: ",") }

    /// What the two switches of an earlier version had on, so that an upgrade keeps it.
    static var legacyMetricsRaw: String {
        let defaults = UserDefaults.standard
        var metrics: Set<ReportMetric> = []
        if defaults.bool(forKey: AppPreferences.reportShowCalories) { metrics.insert(.calories) }
        if defaults.bool(forKey: AppPreferences.reportShowActivity) { metrics.formUnion([.steps, .exercise, .sleep, .mindful]) }
        return raw(from: metrics)
    }
}
