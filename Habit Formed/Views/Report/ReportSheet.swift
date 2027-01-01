import SwiftData
import SwiftUI

/// A card of the day, the week or the year, and one tap to text it to a friend.
struct ReportSheet: View {
    /// The day itself, the last of the week, or how far into its year the card runs.
    let day: Date
    @State var scope: ReportScope

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(HealthKitService.self) private var health
    @Query(sort: [SortDescriptor(\Habit.sortOrder), SortDescriptor(\Habit.createdAt)]) private var habits: [Habit]

    @AppStorage(AppPreferences.reporterName) private var name = ""
    @AppStorage(AppPreferences.reportHiddenHabits) private var hiddenRaw = ""
    @AppStorage(AppPreferences.reportShowStreaks) private var showStreaks = true
    @AppStorage(AppPreferences.reportShowNotes) private var showNotes = true
    @AppStorage(AppPreferences.reportMetrics) private var metricsRaw = ReportOptions.legacyMetricsRaw

    @State private var note = ""
    @State private var typed = TypedAmounts()
    @State private var metrics = DayHealthMetrics.empty

    private var options: ReportOptions {
        ReportOptions(hiddenHabitIDs: ReportOptions.hiddenIDs(from: hiddenRaw), showStreaks: showStreaks, showNotes: showNotes,
                      metrics: ReportOptions.metrics(from: metricsRaw), note: note.trimmed)
    }

    private var needsHealth: Bool { scope == .day && !metricsRaw.isEmpty }

    var body: some View {
        let options = options, card = card(options)
        NavigationStack {
            Form {
                Section {
                    Picker("Report", selection: $scope) { ForEach(ReportScope.allCases) { Text($0.title).tag($0) } }.pickerStyle(.segmented)
                    card.clipShape(.rect(cornerRadius: AppLayout.radius, style: .continuous))
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                Section {
                    TextField("Add a note", text: $note, axis: .vertical)
                    if scope == .day { TypedFields(picked: options.metrics, health: metrics, typed: $typed) }
                    NavigationLink("What\u{2019}s on the card") { ReportChoices(scope: scope, habits: habits) }
                }
            }
            .listSectionSpacing(.compact)
            .contentMargins(.top, 8, for: .scrollContent)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Report")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } } }
            .safeAreaBar(edge: .bottom) {
                HStack(spacing: 10) {
                    let share = Button("Share", systemImage: "square.and.arrow.up") { image(card).map { _ = SharePresenter.present(image: $0) } }
                    if MessageComposer.canSend {
                        share.buttonStyle(.bordered)
                        Button("Text it", systemImage: "message.fill") { MessageComposer.shared.present(image: image(card)) }.buttonStyle(.borderedProminent)
                    } else {
                        share.buttonStyle(.borderedProminent)
                    }
                }
                .controlSize(.large)
                .buttonSizing(.flexible)
                .padding(.horizontal, AppLayout.margin)
                .padding(.bottom, 8)
                .readableColumn()
            }
        }
        .task(id: needsHealth) {
            await health.syncHealthKitHabits(in: modelContext)
            guard needsHealth else { return }
            await health.requestReportAuthorization()
            metrics = await health.dayMetrics(for: day)
        }
    }

    @ViewBuilder private func card(_ options: ReportOptions) -> some View {
        switch scope {
        case .day:
            DayCard(report: DailyReportBuilder.build(habits: habits, day: day, options: options, name: name, health: typed.applied(to: metrics),
                                                     liveValues: health.liveValues, liveWeeklyValues: health.liveWeeklyValues), options: options)
        case .week: WeekCard(recap: WeeklyRecapBuilder.build(habits: habits, ending: day, name: name, hidden: options.hiddenHabitIDs), note: options.note)
        case .year: YearCard(report: YearReportBuilder.build(habits: habits, ending: day, name: name, hidden: options.hiddenHabitIDs), note: options.note)
        }
    }

    /// Three pixels to a point, as wide as a phone.
    private func image(_ card: some View) -> UIImage? {
        let renderer = ImageRenderer(content: CardSheet { card }.environment(\.colorScheme, colorScheme))
        renderer.scale = 3
        renderer.isOpaque = true
        return renderer.uiImage
    }
}

/// What was eaten, typed when Apple Health has none of it. Digits only.
struct TypedAmounts {
    var eaten = ""
    var protein = ""
    var carbs = ""
    var fat = ""

    /// Apple Health's numbers with whatever was typed laid over them.
    func applied(to health: DayHealthMetrics) -> DayHealthMetrics {
        func amount(_ text: String, _ most: Double) -> Double? { Double(text.filter { "0123456789.".contains($0) }).map { min($0, most) } }
        var merged = health
        merged.eatenKcal = amount(eaten, 99_999) ?? merged.eatenKcal
        merged.protein = amount(protein, 9_999) ?? merged.protein
        merged.carbs = amount(carbs, 9_999) ?? merged.carbs
        merged.fat = amount(fat, 9_999) ?? merged.fat
        return merged
    }
}

private struct TypedFields: View {
    var picked: Set<ReportMetric>
    var health: DayHealthMetrics
    @Binding var typed: TypedAmounts

    var body: some View {
        if picked.contains(.calories) { field("Calories eaten", health.eatenKcal, $typed.eaten) }
        if picked.contains(.macros) {
            field("Protein", health.protein, $typed.protein)
            field("Carbs", health.carbs, $typed.carbs)
            field("Fat", health.fat, $typed.fat)
        }
    }

    private func field(_ name: String, _ known: Double?, _ text: Binding<String>) -> some View {
        LabeledContent(name) { TextField(known.map { $0.safeRounded.formatted() } ?? "0", text: text).keyboardType(.numberPad).multilineTextAlignment(.trailing) }
    }
}

/// What a card has on it, kept for the next one.
private struct ReportChoices: View {
    var scope: ReportScope
    var habits: [Habit]

    @AppStorage(AppPreferences.reporterName) private var name = ""
    @AppStorage(AppPreferences.reportHiddenHabits) private var hiddenRaw = ""
    @AppStorage(AppPreferences.reportShowStreaks) private var showStreaks = true
    @AppStorage(AppPreferences.reportShowNotes) private var showNotes = true
    @AppStorage(AppPreferences.reportMetrics) private var metricsRaw = ReportOptions.legacyMetricsRaw

    var body: some View {
        Form {
            Section { TextField("Your name", text: $name).textContentType(.givenName) }
            if scope == .day {
                Section {
                    Toggle("Streaks", isOn: $showStreaks)
                    Toggle("Notes", isOn: $showNotes)
                }
                Section("From Apple Health") {
                    ForEach(ReportMetric.allCases) { metric in
                        Toggle(metric.title, isOn: Binding { ReportOptions.metrics(from: metricsRaw).contains(metric) } set: { isOn in
                            var metrics = ReportOptions.metrics(from: metricsRaw)
                            if isOn { metrics.insert(metric) } else { metrics.remove(metric) }
                            metricsRaw = ReportOptions.raw(from: metrics)
                        })
                    }
                }
            }
            Section("Habits") {
                ForEach(habits) { habit in
                    Toggle(habit.title, isOn: Binding { !ReportOptions.hiddenIDs(from: hiddenRaw).contains(habit.id) } set: { isOn in
                        var hidden = ReportOptions.hiddenIDs(from: hiddenRaw)
                        if isOn { hidden.remove(habit.id) } else { hidden.insert(habit.id) }
                        hiddenRaw = ReportOptions.raw(from: hidden)
                    })
                }
            }
        }
        .navigationTitle("What\u{2019}s on the card")
        .navigationBarTitleDisplayMode(.inline)
    }
}
