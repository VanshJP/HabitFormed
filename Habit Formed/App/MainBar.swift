import SwiftUI

/// The foot of both pages: say what you did, and the way to the other page.
struct MainBar: View {
    var page: MainView.Page
    var turn: () -> Void

    @Environment(VoiceLogger.self) private var logger
    @Environment(Notices.self) private var notices

    var body: some View {
        VStack(spacing: 10) {
            if let guess = logger.guess {
                GuessCard(guess: guess) { logger.answer($0, notices) }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            HStack(spacing: 10) {
                say
                if !logger.isBusy { other }
            }
        }
        .motion(AppMotion.settle, value: logger.isBusy)
        .motion(AppMotion.settle, value: logger.guess)
    }

    private var say: some View {
        Button { logger.listen(notices) } label: {
            HStack(spacing: 10) {
                if logger.isReading {
                    ProgressView()
                } else {
                    Image(systemName: logger.isListening ? "waveform" : "mic.fill", variableValue: logger.isListening ? 0.2 + 0.8 * logger.ear.level : 1)
                        .foregroundStyle(.tint)
                        .contentTransition(.symbolEffect(.replace))
                }
                Group {
                    if let words = logger.words {
                        // The last words are the ones being said.
                        Text(words).lineLimit(3).truncationMode(.head).multilineTextAlignment(.leading)
                    } else {
                        ViewThatFits(in: .horizontal) {
                            Text("Say what you did").fixedSize()
                            Text("Say it").fixedSize()
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 50)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 25, style: .continuous))
        .accessibilityLabel(logger.isListening ? "Stop listening" : "Say what you did")
    }

    /// The arrow points the way the thumb goes.
    private var other: some View {
        Button(action: turn) {
            Label(page == .today ? "Goals" : "Today", systemImage: page == .today ? "chevron.up" : "chevron.down")
                .font(.body.weight(.medium))
                .padding(.horizontal, 18)
                .frame(minHeight: 50)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
    }
}

/// Heard, but not surely enough to write.
private struct GuessCard: View {
    var guess: Heard.Entry
    var answer: (Bool) -> Void

    var body: some View {
        let climb = Voice.climb(guess.goalID)
        VStack(spacing: 12) {
            Text(name(in: climb)).font(.headline).multilineTextAlignment(.center)
            HStack(spacing: 10) {
                Button("No") { answer(false) }.buttonStyle(.bordered)
                Button(guess.yes(climb)) { answer(true) }.buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .glassEffect(.regular, in: .rect(cornerRadius: 25, style: .continuous))
    }

    private func name(in climb: Climb?) -> String {
        guard case .step(let id, _, _) = guess.what else { return climb?.numberName ?? "" }
        return climb?.legs.first { $0.id == id }?.title ?? climb?.name ?? ""
    }
}
