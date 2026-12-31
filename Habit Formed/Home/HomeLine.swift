import SwiftUI

/// The one line above the foot, there only when it has something to say: what
/// is being heard, what was not sure, or what Undo would take back.
struct HomeLine: View {
    var home: HomeModel

    var body: some View {
        ZStack {
            if home.isListening {
                // The last words are the ones being said.
                Text(home.ear.words.isEmpty ? "Listening" : home.ear.words).truncationMode(.head).modifier(Said())
            } else if let guess = home.guess {
                question(guess)
            } else if let note = home.note {
                Text(note).modifier(Said())
            } else if let what = home.undoes {
                UndoLine(what: what, undo: home.undo)
            }
        }
        .frame(maxWidth: .infinity)
        .transition(.opacity)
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
