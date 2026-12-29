import SwiftUI

/// What the words will become: its glyph, its name, and what adding does.
struct AddReading: View {
    let reading: GoalReading
    /// It goes under another goal.
    let isStep: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: reading.symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.12), in: .rect(cornerRadius: AppLayout.wellRadius, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(reading.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(isStep ? reading.stepLine : reading.line)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// The ways to take the words, the likeliest first and lit.
struct ReadingChips: View {
    let readings: [GoalReading]
    let picked: GoalReading
    let onPick: (GoalReading) -> Void

    var body: some View {
        if readings.count > 1 {
            FlowLayout.chips {
                ForEach(readings) { reading in
                    ChoiceChip(title: reading.choice, isSelected: reading.id == picked.id) { onPick(reading) }
                }
            }
        }
    }
}

/// The goal a new thing leads to, picked from the ones there are.
struct AddParentMenu: View {
    let homes: [YearGoal]
    @Binding var parentID: UUID?

    var body: some View {
        let parent = homes.first { $0.id == parentID }
        Menu {
            Picker("Leads to", selection: $parentID) {
                Text("Its own goal").tag(UUID?.none)
                ForEach(homes) { Label($0.title, systemImage: $0.symbol).tag(UUID?.some($0.id)) }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: parent?.symbol ?? "arrow.triangle.branch")
                    .foregroundStyle(parent?.color.glyphTone ?? .white.opacity(0.6))
                Text(parent.map { "Leads to \($0.title)" } ?? "Leads to a goal?")
                    .foregroundStyle(.white.opacity(parent == nil ? 0.6 : 1))
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .font(.subheadline.weight(.medium))
            .frame(minHeight: 36)
            .contentShape(.rect)
        }
        .menuOrder(.fixed)
        .accessibilityIdentifier("add.parent")
        .onChange(of: parentID) { Haptics.selection() }
    }
}

/// What was just added, with the steps that would help it along.
struct AddedStep: View {
    let added: GoalMaker.Added
    let onTake: (GoalMaker.NextStep) -> Void
    /// Starts on the steps under a new goal; nil when it is not one.
    let onAddSteps: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("\(added.title) added", systemImage: "checkmark.circle.fill")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white)
                .lineLimit(1)
                .frame(minHeight: 28)
            if added.next != nil || onAddSteps != nil {
                // Under a goal the box itself already asks.
                if added.goal == nil || onAddSteps != nil {
                    Text(added.goal == nil ? "Want a nudge?" : "What gets you there?")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                FlowLayout.chips {
                    if let onAddSteps {
                        ChoiceChip(title: "Add its steps", icon: "arrow.triangle.branch", isSelected: false, action: onAddSteps)
                            .accessibilityIdentifier("add.steps")
                    }
                    if let next = added.next {
                        ChoiceChip(title: next.label, icon: next.symbol, isSelected: false) { onTake(next) }
                            .accessibilityIdentifier("add.next")
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A few things people write, showing the range before anything is typed:
/// what the page it opened over is for first, or steps for a goal.
struct AddExamples: View {
    /// Nil while adding steps under a goal.
    let place: HomePlace?
    let onPick: (String) -> Void

    private static let habits = ["Read 20 min", "Gym 3 times a week", "10k steps", "Meditate 10 min"]
    private static let goals = ["10,000 users", "Run a 5k in May", "20 books", "Save $5,000", "Learn to swim", "30 days without sugar"]
    private static let steps = ["Launch by March 1", "Post 3 times a week", "Talk to 20 people", "Finish a first draft in April", "Practice 20 min"]

    var body: some View {
        let examples = switch place {
        case .today: Self.habits + Self.goals
        case .goals: Self.goals + Self.habits
        case nil: Self.steps
        }
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                ForEach(examples, id: \.self) { example in
                    ChoiceChip(title: example, isSelected: false) { onPick(example) }
                }
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, AppLayout.tilePadding, for: .scrollContent)
        .padding(.horizontal, -AppLayout.tilePadding)
    }
}
