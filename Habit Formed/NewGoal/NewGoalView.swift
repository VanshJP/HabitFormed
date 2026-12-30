import SwiftData
import SwiftUI

/// One question, and the answer is the goal. A number is asked where it stands.
struct NewGoalView: View {
    /// Said already, by voice.
    var words = ""
    /// The goal it is made for.
    var partOf: UUID?
    /// Nothing to go back to yet.
    var isFirst = false

    @State private var draft = GoalDraft()
    @Query(sort: \Goal.place) private var goals: [Goal]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            if draft.asksNumber, let plan = draft.plan, let number = plan.number {
                GoalStart(title: plan.title, number: number, isUnknown: plan.asksStart, back: { withMotion(Motion.quick, draft.back) }) { value in
                    draft.plan(at: value).map { start($0.plan, at: $0.reading) }
                }
                .transition(.opacity)
            } else {
                GoalQuestion(draft: draft, isPart: partOf != nil, wholes: goals.map(\.climb).wholes, next: next).transition(.opacity)
            }
        }
        .overlay(alignment: .topTrailing) { if !isFirst { close } }
        .background { Palette.Ground() }
        .panel()
        .onAppear(perform: begin)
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
        guard plan.number != nil, plan.legs.isEmpty else { return start(plan) }
        withMotion(Motion.quick, draft.askNumber)
    }

    private func start(_ plan: Plan, at reading: Double? = nil) {
        Haptics.arrive()
        let whole = draft.hasPace ? draft.partOf : nil
        withMotion(Motion.quick) { _ = Goal.begin(plan, startsOn: Calendar.current.startOfDay(for: .now), among: goals, partOf: whole, at: reading) }
        if !isFirst { dismiss() }
    }

    private func begin() {
        guard draft.text.isEmpty else { return }
        if let partOf { draft.partOf = partOf }
        draft.text = words.isEmpty ? Demo.words ?? "" : words
        draft.look(among: goals.map(\.climb).wholes)
        if UserDefaults.standard.bool(forKey: "plan"), Demo.isOn { next() }
    }
}
