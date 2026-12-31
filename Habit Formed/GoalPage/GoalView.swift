import Combine
import SwiftData
import SwiftUI

/// One goal: what it is logged on at full size, what you do for it, and its year
/// in dots. One that came with a plan has that under it, the step for now marked.
struct GoalView: View {
    var goal: Goal
    /// All of them, for what is done for this one, or it is done for.
    var goals: [Goal]
    var home: HomeModel

    @State var now = Date.now
    @State var sheet: GoalSheetKind?
    @State var draft = Climb.Leg(title: "")
    @State var removesDraft = false
    @State private var confirmsDelete = false
    @State private var confirmsRemoval = false
    @State var isGone = false
    /// One done for it, on its own page.
    @State private var opened: UUID?
    @Environment(\.dismiss) var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let climb = goal.climb, climbs = goals.map(\.climb), parts = climbs.parts(of: goal.id)

        ScrollViewReader { scroller in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    GoalHeading(
                        climb: climb, effort: climbs.effort(of: climb), now: now, home: home, partOf: partOf, wholes: climb.canBePart && parts.isEmpty ? climbs.wholes.filter { $0.id != goal.id } : [],
                        day: { sheet = .day }, often: { sheet = .often }
                    )
                    // What waits for its day has nothing to press, and its line says when.
                    ForEach(asks(of: climb).filter { !$0.isClosed || climb.hasPlan }) { ask in GoalInstrument(ask: ask, home: home) { sheet = .number } }
                    if climb.isGivenByHand, !climb.isSummited { GoalNumberLine(goal: goal).padding(.top, 14) }
                    if !climb.hasPlan, let leg = climb.currentLeg { GoalHealthLine(goal: goal, leg: leg).padding(.top, 14) }
                    if !parts.isEmpty || climb.canHaveParts && !climb.hasPlan && !climb.isSummited {
                        PartKeys(parts: parts, now: now, home: home, open: { opened = $0 }, add: { sheet = .new }).padding(.top, 22)
                    }
                    YearDots(year: climbs.year(of: climb, on: now), isSoFar: true)
                        .padding(.vertical, 22)
                        .id("year")
                    // Under what is turned, which it would move as it comes and goes.
                    if climb.isLate(on: now) { PaceNote(climb: climb, now: now, fit: fit, move: move(to:)).padding(.bottom, 22) }
                    if climb.hasPlan {
                        PlanList(goal: goal, climb: climb, now: now, edit: edit, add: add, check: check, move: shift, startToday: startToday)
                            .id("plan")
                        if !climb.isSummited {
                            Button("Remove these steps") { confirmsRemoval = true }.buttonStyle(.words)
                        }
                    }
                }
                .padding(.horizontal, Metrics.margin)
                .padding(.bottom, UndoFoot.room)
                .frame(maxWidth: Metrics.column)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .modifier(UndoFoot(home: home))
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
            case .often: OftenSheet(goal: goal)
            case .new: NewGoalView(partOf: goal.id)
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
        .alert("Remove these steps?", isPresented: $confirmsRemoval) {
            Button("Remove", role: .destructive, action: simplify)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("What you did still counts.")
        }
        .navigationDestination(item: $opened) { id in
            if let part = goals.first(where: { $0.id == id }) { GoalView(goal: part, goals: goals, home: home) }
        }
        // For the alert, which would otherwise be in your colour.
        .tint(Palette.of(scheme).ink)
        .onChange(of: phase) { if phase == .active { now = .now } }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in now = .now }
    }

    @ToolbarContentBuilder private var menu: some ToolbarContent {
        let ink = Palette.of(scheme).ink
        ToolbarItem(placement: .topBarTrailing) {
            Button("Share", systemImage: "square.and.arrow.up") { sheet = .share }.tint(ink)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu("More", systemImage: "ellipsis") {
                if goal.climb.isAhead(on: now) { Button("Mark as done", systemImage: "checkmark", action: finish) }
                Button("Rename", systemImage: "pencil") { sheet = .rename }
                Button("Delete", systemImage: "trash", role: .destructive) { confirmsDelete = true }
            }
            .tint(ink)
        }
    }

    /// Its number, when that is given by hand, and the step it is on.
    func asks(of climb: Climb) -> [Ask] { [climb].board(on: now).rows.first?.asks ?? [] }

    private var partOf: Binding<UUID?> {
        Binding { goal.partOf } set: { whole in write { goal.partOf = whole } }
    }

    private var day: Binding<Date> {
        Binding { max(goal.summitOn, now) } set: { goal.summitOn = $0 }
    }
}

enum GoalSheetKind: Identifiable, Hashable {
    case number, day, often, new, rename, share
    case leg(isNew: Bool)

    var id: Self { self }
}
