import SwiftUI

/// A page with nothing on it yet: what goes here, and a few answers to tap,
/// each of which opens the add box with those words in it.
struct StarterCard: View {
    let title: String
    let message: String
    let examples: [String]
    let onStart: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            GlassEffectContainer(spacing: 0) {
                FlowLayout.chips {
                    ForEach(examples, id: \.self) { example in
                        ChoiceChip(title: example, isSelected: false) { onStart(example) }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 20)
    }
}
