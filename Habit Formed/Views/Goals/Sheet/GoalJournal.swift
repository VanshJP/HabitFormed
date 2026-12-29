import SwiftData
import SwiftUI

/// What has worked: a line to write in, over everything logged and noted so
/// far, newest first. The place to look back at how a goal was reached.
struct GoalJournal: View {
    let goal: YearGoal

    @Environment(\.modelContext) private var modelContext
    @State private var text = ""
    @State private var showsAll = false
    @FocusState private var isFocused: Bool

    private let glance = 6

    var body: some View {
        let entries = goal.journal
        GlassSection("What worked") {
            Panel(dividerInset: AppLayout.tilePadding) {
                field
                ForEach(showsAll ? entries : Array(entries.prefix(glance))) { row($0) }
            }
            if entries.count > glance, !showsAll {
                Button("Show all \(entries.count)") {
                    Haptics.light()
                    withMotion(AppMotion.settle) { showsAll = true }
                }
                .buttonStyle(.textLink)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var field: some View {
        let isEmpty = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return HStack(alignment: .bottom, spacing: 8) {
            TextField("", text: $text, prompt: Text("Write down what helped").foregroundStyle(.white.opacity(0.5)), axis: .vertical)
                .lineLimit(1...5)
                .font(.body)
                .foregroundStyle(.white)
                .focused($isFocused)
                .padding(.vertical, 16)
                .accessibilityIdentifier("goal.note.field")
            if !isEmpty {
                Button("Save", action: save)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppColors.inkOnLight)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 32)
                    .background(Capsule().fill(AppColors.solidWhite))
                    .frame(minHeight: AppLayout.minHitTarget)
                    .buttonStyle(GlassPressStyle())
                    .padding(.bottom, 5)
            }
        }
        .padding(.horizontal, AppLayout.tilePadding)
        .contentShape(.rect)
        .onTapGesture { isFocused = true }
        .keepsInView(typing: text, isFocused: isFocused)
    }

    private func row(_ entry: GoalEntry) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Group {
                if entry.isNote {
                    Text(entry.note).font(.subheadline).foregroundStyle(.white)
                } else {
                    Text(amount(entry)).font(.subheadline.weight(.semibold).monospacedDigit()).foregroundStyle(.white)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(entry.date.formatted(.dateTime.month(.abbreviated).day()) + (entry.fromHealth ? ", Health" : ""))
                .font(.caption.weight(.medium).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, AppLayout.tilePadding)
        .padding(.vertical, 13)
        .contentShape(.rect)
        .contextMenu {
            Button("Remove", systemImage: "trash", role: .destructive) { remove(entry) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: "Remove") { remove(entry) }
    }

    private func amount(_ entry: GoalEntry) -> String {
        let number = entry.value.formatted(.number.precision(.fractionLength(0...2)))
        if goal.unitLabel == "%" { return number + "%" }
        let words = goal.unitLabel.isEmpty ? number : "\(number) \(GoalMath.noun(goal.unitLabel, for: entry.value))"
        return goal.kind == .count ? "+" + words : words
    }

    private func save() {
        Haptics.success()
        withMotion(AppMotion.settle) {
            goal.note(text.trimmingCharacters(in: .whitespacesAndNewlines), in: modelContext)
            text = ""
        }
        isFocused = false
    }

    private func remove(_ entry: GoalEntry) {
        Haptics.undo()
        withMotion(AppMotion.settle) {
            entry.goal = nil
            modelContext.delete(entry)
            try? modelContext.save()
        }
    }
}
