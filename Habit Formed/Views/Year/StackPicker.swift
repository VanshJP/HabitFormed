import SwiftUI
import SwiftData

/// The board as a picker: tap the squares that lead to a goal.
struct StackPicker: View {
    let goal: YearGoal
    let items: [BoardItem]

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        NavigationStack {
            PageScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(goal.targetDate == nil ? "Tap what gets you there" : "Tap what gets you there. A number to reach aims for the same day")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    BoardGrid(items: items.filter { $0.id != goal.id }, today: Date(), picked: Set(goal.stackIDs)) { item in
                        Haptics.selection()
                        if goal.stackIDs.contains(item.id) {
                            goal.stackIDs.removeAll { $0 == item.id }
                        } else {
                            goal.stackIDs.append(item.id)
                        }
                    }
                }
                .pageContentInsets()
            }
            .navigationTitle(goal.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(role: .confirm) { dismiss() } } }
        }
        .presentationBackground { AppBackground(style: .subtle) }
        .onDisappear { try? modelContext.save() }
    }
}
