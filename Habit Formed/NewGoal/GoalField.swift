import SwiftUI

/// Where the goal is typed, or where it is written down as it is said.
struct GoalField: View {
    @Binding var text: String
    /// What is heard so far, while it is.
    var heard: String?
    var isTyping: FocusState<Bool>.Binding
    var next: () -> Void

    var body: some View {
        ZStack {
            if let heard {
                // Never empty, or it has no height.
                Text(heard.isEmpty ? " " : heard)
                    .frame(maxWidth: .infinity)
                    .background { if heard.isEmpty { Examples() } }
                    // A word is there or it is not. Faded, the lines show through each other.
                    .contentTransition(.identity)
                    .transaction { $0.animation = nil }
            } else {
                TextField("", text: $text, axis: .vertical)
                    .lineLimit(1...3)
                    .focused(isTyping)
                    .textInputAutocapitalization(.sentences)
                    .submitLabel(.next)
                    .background { if text.isEmpty { Examples() } }
                    .accessibilityLabel("Your goal")
                    .onChange(of: text) { _, new in
                        // Return in a field that wraps is a new line. Here it is "next".
                        guard new.contains("\n") else { return }
                        text = new.replacing("\n", with: "")
                        next()
                    }
            }
        }
        .font(.face(.title))
    }
}

/// What other people have wanted, one after another, where the words will go.
private struct Examples: View {
    private static let all = [
        "Get 10,000 users", "Lift twice a week", "Run a half marathon", "Read 24 books",
        "Lose 20 pounds", "Post 5 videos a week", "Save $5,000", "Quit sugar",
    ]

    @State private var index = 0
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
        Text(Self.all[index])
            .font(.face(.title))
            .foregroundStyle(palette.ink.opacity(0.3))
            .fixedSize()
            .id(index)
            .transition(.opacity)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
            .task {
                while !isStill, !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(2.6))
                    withAnimation(Motion.quick) { index = (index + 1) % Self.all.count }
                }
            }
    }
}
