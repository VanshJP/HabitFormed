import Combine
import SwiftData
import SwiftUI

/// One goal: its year in dots, and the plan with the step for now marked.
struct GoalView: View {
    var goal: Goal

    @State var now = Date.now
    @State var sheet: GoalSheetKind?
    @State var draft = Climb.Leg(title: "")
    @State var removesDraft = false
    @State private var confirmsDelete = false
    @State var isGone = false
    @Environment(\.dismiss) var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let climb = goal.climb

        ScrollViewReader { scroller in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    GoalHeading(climb: climb, now: now, number: { sheet = .number }, day: { sheet = .day }, fit: fit, move: move(to:))
                    YearDots(year: [climb].year(on: now))
                        .padding(.vertical, 22)
                        .id("year")
                    PlanList(climb: climb, now: now, edit: edit, add: add, check: check, move: shift, startToday: startToday)
                        .id("plan")
                }
                .padding(.horizontal, Metrics.margin)
                .padding(.bottom, 40)
                .frame(maxWidth: Metrics.column)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .onAppear { openDebug(scroller) }
        }
        .background { Palette.Ground() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        .toolbar { menu }
        .panel()
        .sheet(item: $sheet, onDismiss: sheetClosed) { kind in
            switch kind {
            case .number: NumberSheet(goal: goal, use: record)
            case .day: DaySheet(day: day, from: Calendar.current.startOfDay(for: now))
            case .rename: RenameSheet(goal: goal)
            case .share: ShareView(goalID: goal.id)
            case .leg(let isNew):
                LegEditor(leg: $draft, number: climb.number, remove: isNew || !climb.legs.canRemove(draft) ? nil : { removesDraft = true })
            }
        }
        .alert("Delete this goal?", isPresented: $confirmsDelete) {
            Button("Delete", role: .destructive, action: delete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its steps go with it.")
        }
        // For the alert, which would otherwise be in your colour.
        .tint(Palette.of(scheme).ink)
        .onChange(of: phase) { if phase == .active { now = .now } }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in now = .now }
    }

    private var menu: some ToolbarContent {
        let ink = Palette.of(scheme).ink
        return ToolbarItem(placement: .topBarTrailing) {
            Menu("More", systemImage: "ellipsis") {
                Button("Rename", systemImage: "pencil") { sheet = .rename }
                Button("Share", systemImage: "square.and.arrow.up") { sheet = .share }
                Button("Delete", systemImage: "trash", role: .destructive) { confirmsDelete = true }
            }
            .tint(ink)
        }
    }

    private var day: Binding<Date> {
        Binding { max(goal.summitOn, now) } set: { goal.summitOn = $0 }
    }
}

enum GoalSheetKind: Identifiable, Hashable {
    case number, day, rename, share
    case leg(isNew: Bool)

    var id: Self { self }
}
