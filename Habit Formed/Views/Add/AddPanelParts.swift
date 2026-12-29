import SwiftUI

/// What the words will become: its square, its name, and what adding does.
struct AddReading: View {
    let reading: GoalReading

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
                Text(reading.line)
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

/// What was just added, with the one step that would help it along.
struct AddedStep: View {
    let added: GoalMaker.Added
    let onTake: (GoalMaker.NextStep) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("\(added.title) added", systemImage: "checkmark.circle.fill")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white)
                .lineLimit(1)
                .frame(minHeight: 28)
            if let next = added.next {
                Text(added.goal == nil ? "Want a nudge?" : "This gets you there")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ChoiceChip(title: next.label, icon: next.symbol, isSelected: false) { onTake(next) }
                    .accessibilityIdentifier("add.next")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A few things people write, showing the range before anything is typed.
struct AddExamples: View {
    let onPick: (String) -> Void

    private static let examples = [
        "Read 20 min", "Run a 5k in May", "20 books", "Gym 3 times a week",
        "Save $5,000", "30 days without sugar", "Learn to swim", "10k steps",
    ]

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                ForEach(Self.examples, id: \.self) { example in
                    ChoiceChip(title: example, isSelected: false) { onPick(example) }
                }
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, AppLayout.tilePadding, for: .scrollContent)
        .padding(.horizontal, -AppLayout.tilePadding)
    }
}
