import SwiftUI

/// Pictures already drawn, each good only for the card it was drawn from.
final class PictureShelf {
    struct Key: Equatable {
        var card: Card?
        var scheme: ColorScheme
    }

    private var drawn: [UUID: (key: Key, picture: UIImage)] = [:]

    func picture(of card: Card, scheme: ColorScheme) -> UIImage? {
        let key = Key(card: card, scheme: scheme)
        if let kept = drawn[card.id], kept.key == key { return kept.picture }
        guard let picture = CardPicture.draw(card, scheme: scheme) else { return nil }
        drawn[card.id] = (key, picture)
        return picture
    }
}
