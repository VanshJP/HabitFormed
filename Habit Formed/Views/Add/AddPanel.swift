import SwiftData
import SwiftUI

/// The one way to add anything: a line to type in, over the page it lands
/// on. What it will become shows as it is typed, the other ways to take the
/// words are chips, and Return adds it and waits for the next. Never asks
/// whether something is a habit or a goal, only, once there is one, which
/// goal it leads to.
struct AddPanel: View {
    let year: Int
    /// The page it opened over, whose kind of thing the examples show first.
    let place: HomePlace
    /// Words already in the line.
    let firstWords: String
    let onClose: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(NotificationService.self) private var notifications
    @Query(sort: \YearGoal.createdAt) private var goals: [YearGoal]

    @State private var text = ""
    /// The goal everything added goes under, until it is changed.
    @State private var parentID: UUID?
    /// The chip picked, by its words, so it holds while the name is typed on.
    @State private var choice: String?
    @State private var added: GoalMaker.Added?
    @FocusState private var isFocused: Bool

    var body: some View {
        let readings = GoalGuess.read(text, year: year)
        let picked = readings.first { $0.choice == choice } ?? readings.first

        VStack(alignment: .leading, spacing: 12) {
            Group {
                if let picked {
                    VStack(alignment: .leading, spacing: 8) {
                        AddReading(reading: picked, isStep: parent != nil)
                        ReadingChips(readings: readings, picked: picked) { choice = $0.choice }
                    }
                } else if let added {
                    AddedStep(added: added, onTake: { take($0, for: added) }, onAddSteps: startsTree(added) ? { stepsFor(added) } : nil)
                } else {
                    AddExamples(place: parent == nil ? place : nil) { example in
                        Haptics.selection()
                        text = example
                    }
                }
            }
            // What leaves goes at once, so the two never show through each
            // other; what arrives fades in.
            .transition(.asymmetric(insertion: .opacity, removal: .identity))
            if parent != nil || picked != nil && !homes.isEmpty {
                AddParentMenu(homes: homes, parentID: $parentID)
            }
            field(picked)
        }
        .padding(AppLayout.tilePadding)
        .glassCard(cornerRadius: AppLayout.overlayRadius)
        .padding(.horizontal, 10)
        .padding(.bottom, 8)
        .readableColumn()
        // Only a change of stage moves the panel; letters just land.
        .motion(AppMotion.settle, value: stage(picked))
        .onAppear {
            text = firstWords
            isFocused = true
        }
        .onChange(of: text) { old, new in
            // Return arrives as a line break, so the field never gives up
            // the keyboard and the next letter typed is never lost.
            if new.contains("\n") { return submitLines(new) }
            // Clearing the line drops the chip with it; typing on keeps it.
            if new.isEmpty || old.isEmpty { choice = nil }
        }
        .accessibilityAction(.escape, onClose)
    }

    private func field(_ picked: GoalReading?) -> some View {
        HStack(spacing: 10) {
            TextField("", text: $text, prompt: Text(prompt).foregroundStyle(.white.opacity(0.4)), axis: .vertical)
                .lineLimit(1...3)
                .font(.headline)
                .foregroundStyle(.white)
                .focused($isFocused)
                .submitLabel(.return)
                .inputWell(isFocused: isFocused)
                .accessibilityIdentifier("add.field")
            Button { submit(picked) } label: {
                Image(systemName: picked == nil ? "checkmark" : "arrow.up")
                    .font(.body.weight(.bold))
                    .foregroundStyle(AppColors.inkOnLight)
                    .symbolSwap(picked == nil)
                    .frame(width: AppLayout.minHitTarget, height: AppLayout.minHitTarget)
                    .background(Circle().fill(AppColors.solidWhite))
            }
            .buttonStyle(GlassPressStyle())
            .accessibilityLabel(picked == nil ? "Done" : "Add")
        }
    }

    private var prompt: String {
        if parent != nil { return "What gets you there?" }
        return added == nil ? "What do you want to do?" : "Anything else?"
    }

    // MARK: - Under a goal

    private var parent: YearGoal? { goals.first { $0.id == parentID } }

    /// The goals something new can go under, down each tree.
    private var homes: [YearGoal] {
        let year = goals.filter { $0.year == year }.sorted { $0.sortOrder < $1.sortOrder }
        let tree = GoalTree(items: year.map { GoalTree.Item(id: $0.id, children: $0.stackIDs) })
        return tree.rows().filter { $0.depth < GoalTree.maxDepth }.compactMap { row in
            year.first { $0.id == row.item && $0.kind != .run && $0.completedAt == nil }
        }
    }

    /// A goal just added on its own, which has no steps yet.
    private func startsTree(_ added: GoalMaker.Added) -> Bool {
        parent == nil && added.goal.map { $0.kind != .run && $0.stackIDs.isEmpty } ?? false
    }

    private func stepsFor(_ added: GoalMaker.Added) {
        Haptics.selection()
        parentID = added.goal?.id
        self.added = nil
        isFocused = true
    }

    // MARK: - Actions

    /// Which of the panel's faces is up, and how tall it is.
    private func stage(_ picked: GoalReading?) -> String {
        (picked != nil ? "reading" : added.map { "added \($0.title) \($0.next == nil)" } ?? "examples") + (parentID?.uuidString ?? "")
    }

    /// Adds every line but the last, which is what is being typed now. A
    /// pasted list adds all of its goals this way.
    private func submitLines(_ typed: String) {
        let lines = typed.components(separatedBy: "\n")
        let whole = lines.dropLast().filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        text = lines.last ?? ""
        guard !whole.isEmpty else {
            if text.isEmpty { onClose() }
            return
        }
        for (index, line) in whole.enumerated() {
            let readings = GoalGuess.read(line, year: year)
            // A picked chip is about the line it was picked for.
            let picked = index == 0 ? readings.first { $0.choice == choice } : nil
            if let reading = picked ?? readings.first { submit(reading, keeping: text) }
        }
    }

    private func submit(_ reading: GoalReading?, keeping rest: String = "") {
        guard let reading else { return onClose() }
        Haptics.success()
        let result = GoalMaker.add(reading, under: parent, year: year, in: modelContext)
        added = result
        choice = nil
        text = rest
    }

    private func take(_ step: GoalMaker.NextStep, for result: GoalMaker.Added) {
        Haptics.success()
        let habit = GoalMaker.take(step, for: result, year: year, in: modelContext)
        added = GoalMaker.Added(habit: habit ?? result.habit, goal: result.goal, next: nil)
        if case .remind = step {
            Task { await notifications.requestAuthorization() }
        }
    }
}
