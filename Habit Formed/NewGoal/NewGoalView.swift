import SwiftData
import SwiftUI

/// One question, and the answer is the goal. A number is asked where it stands.
/// Several asked for in one breath come one after another.
struct NewGoalView: View {
    /// Said already, by voice.
    var said: Wishes?
    /// The goal it is made for.
    var partOf: UUID?
    /// Nothing to go back to yet.
    var isFirst = false

    @State private var draft = GoalDraft()
    @State private var voice = GoalVoice()
    /// The one on screen, and those after it.
    @State private var wishes: Wishes?
    @State private var hasBegun = false
    @Query(sort: \Goal.place) private var goals: [Goal]
    @AppStorage(Setting.healthIsOn) private var isHealthAllowed = false
    @AppStorage(Setting.healthBodyIsOn) private var isBodyAllowed = false
    @AppStorage(TellIntent.wishKey) private var waiting = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            if draft.asksNumber, let plan = draft.plan, let number = plan.number {
                GoalStart(title: plan.title, number: number, known: draft.known, isUnknown: plan.asksStart, back: { withMotion(Motion.quick, draft.back) }) { value in
                    draft.plan(at: value).map { start($0.plan, at: $0.reading) }
                }
                .transition(.opacity)
            } else {
                GoalQuestion(draft: draft, voice: voice, isPart: partOf != nil, wishes: wishes, wholes: goals.map(\.climb).wholes,
                             speak: speak, next: next, skip: { go(on: nil) })
                    .id(ObjectIdentifier(draft))
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .topTrailing) { if !isFirst { close } }
        .background { Palette.Ground() }
        .panel()
        .onAppear(perform: begin)
        .onDisappear(perform: voice.ear.cancel)
    }

    private var close: some View {
        Button("Close", systemImage: "xmark") { dismiss() }
            .labelStyle(.iconOnly)
            .font(.system(size: 17, weight: .semibold))
            .buttonStyle(.plain)
            .frame(width: Metrics.touch, height: Metrics.touch)
            .contentShape(.rect)
            .padding(.trailing, Metrics.margin - 16)
            .padding(.top, 6)
    }

    private func next() {
        guard let plan = draft.plan else { return }
        guard let number = plan.number, plan.legs.isEmpty else { return start(plan) }
        guard let health = draft.reads(isAllowed: isBodyAllowed) else { return withMotion(Motion.quick) { draft.askNumber() } }
        Task {
            let known = await inTime(1) { await HealthWatch.latest(health, unit: number.unit) }
            withMotion(Motion.quick) { draft.askNumber(known: known ?? nil) }
        }
    }

    private func start(_ plan: Plan, at reading: Double? = nil) {
        Haptics.arrive()
        let whole = draft.hasPace ? draft.partOf : nil, plan = draft.begun(plan, isAllowed: isHealthAllowed)
        withMotion(Motion.quick) {
            let goal = Goal.begin(plan, startsOn: Calendar.current.startOfDay(for: .now), among: goals, partOf: whole, at: reading, health: draft.reads(isAllowed: isBodyAllowed))
            go(on: goal.climb)
        }
    }

    /// To the next that was said, or away.
    private func go(on begun: Climb?) {
        let rest = wishes?.rest(after: begun)
        // The first goal of all puts Home in place of this, which asks for the rest.
        if isFirst, begun != nil { return waiting = rest?.saved ?? "" }
        if let rest { withMotion(Motion.quick) { show(rest) } } else if !isFirst { dismiss() }
    }

    // MARK: - Said

    private func begin() {
        guard !hasBegun else { return }
        hasBegun = true
        if let said { show(said) } else if let partOf { draft.partOf = partOf }
        if let typed = Demo.words, said == nil {
            draft.text = typed
            draft.look(among: goals.map(\.climb).wholes)
        }
        if Ear.isScripted, said == nil { speak() }
        if UserDefaults.standard.bool(forKey: "plan"), Demo.isOn { next() }
    }

    private func show(_ new: Wishes) {
        wishes = new
        draft = GoalDraft()
        if let whole = partOf ?? new.partOf { draft.partOf = whole }
        draft.text = new.goals.first ?? ""
        draft.look(among: goals.map(\.climb).wholes)
    }

    private func speak() {
        Task { await voice.listen(among: goals.map(\.climb), show: show) }
    }
}
