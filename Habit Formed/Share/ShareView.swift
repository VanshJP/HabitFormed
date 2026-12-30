import SwiftData
import SwiftUI

/// The card, and the people it goes to. Opens on all of it, or on one
/// goal.
struct ShareView: View {
    var goalID: UUID?

    var body: some View { SharePage(goalID: goalID ?? asked).panel() }

    /// `-shareGoal 2` opens on the third goal, as its page would.
    private var asked: UUID? {
        #if DEBUG
        if Demo.isOn, let i = UserDefaults.standard.string(forKey: "shareGoal").flatMap(Int.init) {
            return Store.goals()[safe: i]?.id
        }
        #endif
        return nil
    }
}

private struct SharePage: View {
    var goalID: UUID?

    @Query(sort: \Goal.place) private var goals: [Goal]
    @State private var now = Date.now
    @State private var page: UUID?
    @State private var pictures = PictureShelf()
    @AppStorage(Setting.people) private var peopleJSON = ""
    @AppStorage(Setting.lastSent) private var lastSent = 0.0
    @Environment(\.colorScheme) private var scheme
    @Environment(\.palette) private var palette

    init(goalID: UUID?) {
        self.goalID = goalID
        _page = State(initialValue: goalID ?? Card.everyID)
    }

    private var cards: [Card] { Card.pages(of: goals.map(\.climb), opened: goalID, on: now) }

    private var shown: Card? { cards.first { $0.id == page } ?? cards.first }

    var body: some View {
        let people = Person.decode(peopleJSON)
        VStack(spacing: 0) {
            CardPager(cards: cards, scheme: scheme, page: $page)
                .padding(.top, 34)
                .padding(.bottom, 12)
            VStack(spacing: 4) {
                Button(people.isEmpty ? "Choose friends" : people.names, action: choose)
                    .buttonStyle(.words)
                    .lineLimit(1)
                    .accessibilityHint(people.isEmpty ? "" : "Changes who it goes to")
                Button("Send") { send(to: people) }.buttonStyle(.flag)
                Button("More", action: more).buttonStyle(.words)
            }
            .padding(.horizontal, Metrics.margin)
            .frame(maxWidth: 420)
            .padding(.bottom, 6)
        }
        .frame(maxWidth: .infinity)
        // A shade off the panel, so the card stands apart as what is sent.
        .presentationBackground { palette.panel.overlay(palette.ink.opacity(0.13)) }
        .presentationDragIndicator(.visible)
        // Drawn once a page has settled, so swiping never waits on it.
        .task(id: PictureShelf.Key(card: shown, scheme: scheme)) {
            guard let card = shown, (try? await Task.sleep(for: .milliseconds(350))) != nil else { return }
            _ = pictures.picture(of: card, scheme: scheme)
        }
        #if DEBUG
        .task {
            CardExport.runIfAsked(goals.map(\.climb))
        }
        #endif
    }

    private func choose() {
        Haptics.tick()
        Outbox.shared.pickPeople { peopleJSON = Person.encode($0) }
    }

    private func send(to people: [Person]) {
        guard let card = shown, let picture = pictures.picture(of: card, scheme: scheme) else { return }
        Outbox.shared.text(picture, to: people.map(\.number), sent: didSend)
    }

    private func more() {
        guard let card = shown, let picture = pictures.picture(of: card, scheme: scheme) else { return }
        Outbox.shared.share(picture, sent: didSend)
    }

    private func didSend() {
        lastSent = Date.now.timeIntervalSince1970
        Haptics.arrive()
    }
}
