import SwiftUI

/// The one line above the foot, there only when it has something to say: what
/// is being heard, what was not sure, or what Undo would take back.
struct HomeLine: View {
    var home: HomeModel

    @Environment(\.palette) private var palette

    var body: some View {
        ZStack {
            if home.isListening {
                Text(home.ear.words.isEmpty ? "Listening" : home.ear.words).modifier(Said())
            } else if let guess = home.guess {
                question(guess)
            } else if let note = home.note {
                Text(note).modifier(Said())
            } else if let what = home.undoes {
                undo(what)
            }
        }
        .frame(maxWidth: .infinity)
        .transition(.opacity)
    }

    private func undo(_ what: String) -> some View {
        Button(action: home.undo) {
            HStack(spacing: 12) {
                Text(what).foregroundStyle(palette.quiet).lineLimit(2).minimumScaleFactor(0.8)
                Text("Undo").fontWeight(.semibold)
            }
            .font(.face(.body))
            .frame(minHeight: Metrics.touch)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// The day, or the number, was not understood for certain.
    private func question(_ guess: Heard.Entry) -> some View {
        let climb = Store.goal(guess.goalID)?.climb
        return VStack(spacing: 6) {
            Text(name(of: guess, in: climb)).font(.face(.body)).multilineTextAlignment(.center)
            HStack(spacing: 6) {
                Button(guess.yes(climb)) { home.answer(true) }.buttonStyle(.smallSolid)
                Button { home.answer(false) } label: { Text("No").padding(.horizontal, 16) }.buttonStyle(.words)
            }
        }
        .padding(.top, 11)
    }

    private func name(of guess: Heard.Entry, in climb: Climb?) -> String {
        guard case .step(let id, _, _) = guess.what else { return climb?.numberName ?? "" }
        return climb?.legs.first { $0.id == id }?.title ?? climb?.name ?? ""
    }

    private struct Said: ViewModifier {
        func body(content: Content) -> some View {
            content.font(.face(.step)).multilineTextAlignment(.center).lineLimit(3).padding(.top, 9).frame(minHeight: Metrics.touch)
        }
    }
}
