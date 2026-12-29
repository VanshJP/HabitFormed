import SwiftData
import SwiftUI

/// What gets a goal there: its steps and the habits that feed it, and a line
/// to type the next one into. A step is read the way the add box reads
/// anything, so "Post 3 times a week" becomes a habit and "Launch by March 1"
/// a step with its day.
struct GoalSteps: View {
    let goal: YearGoal
    let plan: YearPlan
    let goals: [YearGoal]
    let habits: [Habit]
    let today: Date
    let onOpenStep: (UUID) -> Void
    let onOpenHabit: (Habit) -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        let next = plan.next(under: goal.id)
        GlassSection("Steps") {
            Panel(dividerInset: RowLayout.horizontalPadding + TreeLayout.page.node + 12) {
                ForEach(plan.tree.children(of: goal.id), id: \.self) { id in
                    if let item = plan[id] {
                        GoalFace(
                            item: item, habit: item.isHabit ? habits.first { $0.id == id } : nil, isNext: id == next, today: today,
                            onOpen: { open(item) }, onToggle: { toggle(item) }
                        )
                        .padding(.horizontal, RowLayout.horizontalPadding)
                        .padding(.vertical, 4)
                    }
                }
                field
            }
            if !isFocused, plan[goal.id]?.isDone != true,
               let next = GoalMaker.nextStep(for: goal, habits: habits, year: goal.year) {
                ChoiceChip(title: next.offer, icon: next.symbol, isSelected: false) {
                    Haptics.success()
                    withMotion(AppMotion.settle) {
                        _ = GoalMaker.take(next, for: GoalMaker.Added(goal: goal), year: goal.year, in: modelContext)
                    }
                }
            }
        }
    }

    private var field: some View {
        let reading = GoalGuess.read(text, year: goal.year).first
        return HStack(spacing: 12) {
            Image(systemName: reading?.symbol ?? "plus")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(reading == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(goal.color.glyphTone))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: TreeLayout.page.node, height: TreeLayout.page.node)
            VStack(alignment: .leading, spacing: 2) {
                TextField("", text: $text, prompt: Text("Add a step").foregroundStyle(.white.opacity(0.5)))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .focused($isFocused)
                    .submitLabel(.done)
                    .onSubmit { add(reading) }
                    .accessibilityIdentifier("goal.step.field")
                if let reading {
                    Text(reading.stepLine).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            if reading != nil {
                Button { add(reading) } label: {
                    Image(systemName: "arrow.up")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppColors.inkOnLight)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(AppColors.solidWhite))
                        .frame(width: AppLayout.minHitTarget, height: AppLayout.minHitTarget)
                        .contentShape(.rect)
                }
                .buttonStyle(GlassPressStyle())
                .accessibilityLabel("Add")
            }
        }
        .padding(.leading, RowLayout.horizontalPadding)
        .padding(.trailing, reading == nil ? RowLayout.horizontalPadding : 6)
        .frame(minHeight: 56)
        .contentShape(.rect)
        .onTapGesture { isFocused = true }
        .keepsInView(typing: text, isFocused: isFocused)
    }

    /// Adds it and keeps the keyboard for the next one.
    private func add(_ reading: GoalReading?) {
        guard let reading else { return }
        Haptics.success()
        withMotion(AppMotion.settle) {
            _ = GoalMaker.add(reading, under: goal, year: goal.year, in: modelContext)
            text = ""
        }
        isFocused = true
    }

    private func open(_ item: GoalItem) {
        Haptics.light()
        if item.isHabit { habits.first { $0.id == item.id }.map(onOpenHabit) } else { onOpenStep(item.id) }
    }

    private func toggle(_ item: GoalItem) {
        item.isDone ? Haptics.undo() : Haptics.success()
        if !item.isDone { SoundEffects.logChime(progress: 0.6) }
        withMotion(AppMotion.settle) { goals.first { $0.id == item.id }?.setDone(!item.isDone, in: modelContext) }
    }
}
