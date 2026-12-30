import SwiftUI

/// "What do you want from 2027?" The drums roll to the plan's number as it is
/// typed, before anything is pressed.
struct GoalQuestion: View {
    @Bindable var draft: GoalDraft

    @FocusState private var isTyping: Bool
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            Text("What do you want from \(String(Season.upcoming(from: .now)))?")
                .font(.face(.body)).foregroundStyle(palette.quiet)
                .accessibilityAddTraits(.isHeader)
            field.padding(.top, 8)
            Spacer(minLength: 0).frame(maxHeight: 16)
            InstrumentFace(instrument: draft.glimpse?.instrument ?? .wheel(Drums(0)), unit: 76)
                .frame(height: 166)
                .motion(Motion.roll, value: draft.glimpse)
            VStack(spacing: 1) {
                Text(draft.glimpse?.step ?? " ").font(.face(.body))
                Text(draft.glimpse?.amount ?? " ").font(.face(.small)).foregroundStyle(palette.quiet)
            }
            .contentTransition(.opacity)
            .motion(Motion.quick, value: draft.glimpse)
            Spacer(minLength: 10)
            Button(action: next) {
                Text(draft.isThinking ? "Making a plan" : "Next").contentTransition(.opacity)
            }
            .buttonStyle(.flag)
            .disabled(draft.trimmed.isEmpty || draft.isThinking)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Metrics.margin)
        .padding(.top, 44)
        .padding(.bottom, 14)
        .frame(maxWidth: Metrics.column)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { isTyping = true }
        // Said by voice, it is thinking before a key is touched.
        .onChange(of: draft.isThinking, initial: true) { if draft.isThinking { isTyping = false } }
    }

    private var field: some View {
        TextField("", text: $draft.text, axis: .vertical)
            .font(.face(.title))
            .lineLimit(1...3)
            .focused($isTyping)
            .textInputAutocapitalization(.sentences)
            .submitLabel(.next)
            .disabled(draft.isThinking)
            .background { if draft.text.isEmpty { Examples() } }
            .accessibilityLabel("Your goal")
            .onChange(of: draft.text) { _, new in
                // Return in a field that wraps is a new line. Here it is "next".
                if new.contains("\n") {
                    draft.text = new.replacing("\n", with: "")
                    next()
                } else {
                    draft.look()
                }
            }
    }

    private func next() {
        guard !draft.trimmed.isEmpty else { return }
        isTyping = false
        withMotion(Motion.quick) { draft.think() }
    }
}

/// What other people have wanted, one after another, where the words will go.
private struct Examples: View {
    private static let all = [
        "Run a half marathon", "Get my app to 10,000 users", "Climb Mount Rainier", "Read 24 books",
        "Save $5,000", "Learn Spanish", "Quit sugar", "Write a novel",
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
