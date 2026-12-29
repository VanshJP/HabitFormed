import SwiftData
import SwiftUI

/// The app's root: Today and Goals side by side, a dock to slide between
/// them, and one box that adds to both. Both pages stay alive, so moving is a
/// slide and never a load.
struct HomeView: View {
    var onShareReport: (Date) -> Void = { _ in }
    var onShareWeek: () -> Void = {}
    /// Sends a year's card, up to the given day.
    var onShareYear: (Int) -> Void = { _ in }

    @Environment(DayTracker.self) private var dayTracker
    @Environment(\.timerBannerHeight) private var bannerHeight
    @Query(sort: [SortDescriptor(\Habit.sortOrder), SortDescriptor(\Habit.createdAt)]) private var habits: [Habit]
    @Query(sort: \YearGoal.createdAt) private var goals: [YearGoal]

    @State private var place: HomePlace = .today
    @State private var selectedDate: Date = .now
    /// The year picked from the title; nil follows the calendar.
    @State private var pickedYear: Int?
    @State private var isAdding = false
    /// What the add box opens with.
    @State private var firstWords = ""
    /// Something is held on Goals, whose way off takes the dock's place.
    @State private var isMoving = false
    @State private var openHabit: Habit?

    private var year: Int { pickedYear ?? YearPlanBuilder.currentYear(goals: goals, today: dayTracker.today) }

    var body: some View {
        HomePages(place: place, isBehind: isAdding) {
            ContentView(
                selectedDate: $selectedDate,
                goals: goals.filter { $0.year >= Calendar.current.component(.year, from: dayTracker.today) || $0.year == year },
                isShown: place == .today,
                isAdding: isAdding,
                onStart: add,
                onOpenGoals: { goal in
                    pickedYear = goal.year
                    withMotion(AppMotion.slide) { place = .goals }
                },
                onShareReport: onShareReport,
                onShareWeek: onShareWeek
            )
        } goals: {
            GoalsPage(
                goals: goals, habits: habits,
                year: Binding(get: { year }, set: { pickedYear = $0 }),
                isMoving: $isMoving, isShown: place == .goals,
                onShare: { onShareYear(year) }, onStart: add,
                onOpenHabit: { openHabit = $0 }
            )
        }
        .safeAreaBar(edge: .bottom, spacing: 0) {
            HomeDock(place: $place) { add("") }
                .padding(.bottom, bannerHeight)
                .motion(AppMotion.settle, value: bannerHeight)
                .opacity(isAdding || isMoving ? 0 : 1)
                .allowsHitTesting(!isAdding && !isMoving)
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
                    AddPanel(year: year, place: place, firstWords: firstWords, onClose: closeAdd)
                        .padding(.bottom, bannerHeight)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .background { HomeBackdrop(place: place, hasGoals: goals.contains { $0.year == year }) }
        .navigationDestination(item: $openHabit) { HabitDetailView(habit: $0) }
    }

    private func add(_ words: String) {
        Haptics.light()
        firstWords = words
        withMotion(AppMotion.settle) { isAdding = true }
    }

    private func closeAdd() {
        withMotion(AppMotion.settle) { isAdding = false }
    }
}

/// Both pages in one place, a screen apart: the one asked for slides in from
/// its side of the dock as the other leaves by its own. Under Reduce Motion
/// they fade.
private struct HomePages<Today: View, Goals: View>: View {
    let place: HomePlace
    let isBehind: Bool
    @ViewBuilder let today: Today
    @ViewBuilder let goals: Goals

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var width: CGFloat = 1000

    var body: some View {
        ZStack {
            page(.today, away: -1) { today }
            page(.goals, away: 1) { goals }
        }
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
    }

    private func page<Page: View>(_ value: HomePlace, away: CGFloat, @ViewBuilder content: () -> Page) -> some View {
        content()
            .offset(x: place == value || reduceMotion ? 0 : away * width)
            .opacity(place == value || !reduceMotion ? 1 : 0)
            .allowsHitTesting(place == value)
            .accessibilityHidden(place != value || isBehind)
    }
}
