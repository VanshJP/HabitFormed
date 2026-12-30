import SwiftData
import SwiftUI

/// The card, and your friends under it. Opens on all of it, or on one goal.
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
    @AppStorage(Setting.chats) private var saved: String?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.palette) private var palette

    init(goalID: UUID?) {
        self.goalID = goalID
        _page = State(initialValue: goalID ?? Card.everyID)
    }

    private var cards: [Card] { Card.pages(of: goals.map(\.climb), on: now) }

    private var shown: Card? { cards.first { $0.id == page } ?? cards.first }

    var body: some View {
        VStack(spacing: 0) {
            CardPager(cards: cards, scheme: scheme, page: $page)
                .padding(.top, 34)
                .padding(.bottom, 14)
            ChatRow(chats: chats, send: text, add: add, remove: { gone in save(chats.filter { $0.id != gone.id }) })
            Button("Share", action: more)
                .buttonStyle(.solid)
                .padding(.horizontal, Metrics.margin)
                .frame(maxWidth: 420)
                .padding(.top, 14)
                .padding(.bottom, 12)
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

    private var chats: [Chat] { saved.map(Chat.decode) ?? Chat.kept() }

    private func save(_ chats: [Chat]) { withMotion(Motion.quick) { saved = Chat.encode(chats) } }

    /// Those picked together are texted together.
    private func add() {
        Haptics.tick()
        Outbox.shared.pickPeople { save(chats + [Chat(people: $0)]) }
    }

    private func text(_ chat: Chat) {
        guard let card = shown, let picture = pictures.picture(of: card, scheme: scheme) else { return }
        Haptics.tick()
        Outbox.shared.text(picture, to: chat.numbers) { Haptics.arrive() }
    }

    private func more() {
        guard let card = shown, let picture = pictures.picture(of: card, scheme: scheme) else { return }
        Outbox.shared.share(picture) { Haptics.arrive() }
    }
}
