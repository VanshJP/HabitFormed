import SwiftData
import SwiftUI

/// One question, and the answer is a whole plan.
struct NewGoalView: View {
    /// Said already, by voice.
    var words = ""
    /// Nothing to go back to yet.
    var isFirst = false

    @State private var draft = GoalDraft()
    @Query(sort: \Goal.place) private var goals: [Goal]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            if draft.plan == nil {
                GoalQuestion(draft: draft).transition(.opacity)
            } else if let number = draft.plan?.number, draft.needsStart {
                GoalStart(draft: draft, number: number).transition(.opacity)
            } else {
                GoalPlan(draft: draft, start: start).transition(.opacity)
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

    private func start(on day: Date) {
        guard let plan = draft.plan(from: day) else { return }
        Haptics.arrive()
        withMotion(Motion.quick) { _ = Goal.begin(plan, startsOn: Calendar.current.startOfDay(for: day), among: goals) }
        if !isFirst { dismiss() }
    }

    private func begin() {
        guard draft.text.isEmpty else { return }
        draft.text = words.isEmpty ? Demo.words ?? "" : words
        draft.look()
        // Said out loud, so there is nothing left to type.
        if !words.isEmpty && Demo.words == nil || UserDefaults.standard.bool(forKey: "plan") { draft.think() }
    }
}
