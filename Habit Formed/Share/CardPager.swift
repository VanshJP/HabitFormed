import SwiftUI

/// The cards side by side, the next one peeking in.
struct CardPager: View {
    var cards: [Card]
    var scheme: ColorScheme
    @Binding var page: UUID?

    private let peek: CGFloat = 28
    private let gap: CGFloat = 12

    var body: some View {
        GeometryReader { proxy in
            let size = CardView.size
            let scale = max(0.1, min((proxy.size.width - peek * 2) / size.width, proxy.size.height / size.height))
            let width = size.width * scale
            ScrollViewReader { reader in
                ScrollView(.horizontal) {
                    LazyHStack(spacing: gap) {
                        ForEach(cards) { card in
                            CardView(card: card, scheme: scheme)
                                .scaleEffect(scale)
                                .frame(width: width, height: size.height * scale)
                                .clipShape(.rect(cornerRadius: 16))
                                .id(card.id)
                        }
                    }
                    .scrollTargetLayout()
                    .frame(height: proxy.size.height)
                }
                .contentMargins(.horizontal, (proxy.size.width - width) / 2, for: .scrollContent)
                .scrollTargetBehavior(.viewAligned(limitBehavior: .always))
                .scrollPosition(id: $page, anchor: .center)
                .scrollIndicators(.hidden)
                // The starting page is not honoured until the cards are laid out.
                .onAppear { reader.scrollTo(page, anchor: .center) }
            }
        }
    }
}
