import SwiftData
import SwiftUI

/// The app's root: Today and the year, two views of the same things, with a
/// dock to move between them (or a pinch) and one box that adds to both.
/// Both pages stay alive, so moving is a zoom and never a load.
struct HomeView: View {
    var onShareReport: (Date) -> Void = { _ in }
    var onShareWeek: () -> Void = {}
    /// Sends a year's board, up to the given day.
    var onShareYear: (Int) -> Void = { _ in }

    @Environment(DayTracker.self) private var dayTracker
    @Environment(\.timerBannerHeight) private var bannerHeight
    @Query(sort: [SortDescriptor(\Habit.sortOrder), SortDescriptor(\Habit.createdAt)]) private var habits: [Habit]
    @Query(sort: \YearGoal.createdAt) private var goals: [YearGoal]

    @State private var place: HomePlace = .today
    @State private var selectedDate: Date = .now
    /// The year picked from the title; nil follows the calendar.
    @State private var pickedYear: Int?
    @State private var month: Int?
    @State private var isAdding = false
    @State private var openHabit: Habit?

    private var year: Int { pickedYear ?? BoardBuilder.currentYear(goals: goals, today: dayTracker.today) }

    private var canSend: Bool {
        switch place {
        case .today: !habits.isEmpty
        case .year: !habits.isEmpty || goals.contains { $0.year == year }
        }
    }

    var body: some View {
        ZStack {
            page(.today) {
                ContentView(
                    selectedDate: $selectedDate,
                    goals: goals.filter { $0.year == Calendar.current.component(.year, from: dayTracker.today) || $0.year == year },
                    isShown: place == .today,
                    isAdding: isAdding,
                    onAdd: add,
                    onOpenDate: { goal in
                        pickedYear = goal.year
                        month = goal.targetDate.map { Calendar.current.component(.month, from: $0) }
                        withMotion(AppMotion.settle) { place = .year }
                    },
                    onShareReport: onShareReport,
                    onShareWeek: onShareWeek
                )
            }
            page(.year) {
                YearPage(
                    goals: goals, habits: habits,
                    year: Binding(get: { year }, set: { pickedYear = $0 }),
                    month: $month, isShown: place == .year, onAdd: add,
                    onOpenHabit: { openHabit = $0 }
                )
            }
        }
        .simultaneousGesture(pinch)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HomeDock(place: $place, year: year, canSend: canSend) {
                switch place {
                case .today: onShareReport(selectedDate)
                case .year: onShareYear(year)
                }
            }
            .padding(.bottom, bannerHeight)
            .motion(AppMotion.settle, value: bannerHeight)
            .opacity(isAdding ? 0 : 1)
            .accessibilityHidden(isAdding)
        }
        .overlay(alignment: .bottom) {
            if isAdding {
                ZStack(alignment: .bottom) {
                    Color.black.opacity(0.45)
                        .ignoresSafeArea()
                        .onTapGesture(perform: closeAdd)
                        .accessibilityLabel("Close")
                        .accessibilityAddTraits(.isButton)
                        .transition(.opacity)
                    AddPanel(year: year, onClose: closeAdd)
                        .padding(.bottom, bannerHeight)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .navigationDestination(item: $openHabit) { HabitDetailView(habit: $0) }
    }

    private func page<Page: View>(_ value: HomePlace, @ViewBuilder content: () -> Page) -> some View {
        content()
            .opacity(place == value ? 1 : 0)
            .allowsHitTesting(place == value)
            .accessibilityHidden(place != value || isAdding)
    }

    private func add() {
        Haptics.light()
        withMotion(AppMotion.settle) { isAdding = true }
    }

    private func closeAdd() {
        withMotion(AppMotion.settle) { isAdding = false }
    }

    /// Pinching in steps back to the year; spreading steps into today.
    private var pinch: some Gesture {
        MagnifyGesture().onEnded { value in
            let next: HomePlace? = value.magnification < 0.8 ? .year : value.magnification > 1.25 ? .today : nil
            guard let next, next != place, !isAdding else { return }
            Haptics.selection()
            withMotion(AppMotion.settle) { place = next }
        }
    }
}
