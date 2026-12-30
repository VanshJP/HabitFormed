import SwiftUI

/// The card as the picture that is sent, three pixels to a point.
enum CardPicture {
    static func draw(_ card: Card, scheme: ColorScheme) -> UIImage? {
        let renderer = ImageRenderer(content: CardView(card: card, scheme: scheme))
        renderer.scale = 3
        renderer.isOpaque = true
        return renderer.uiImage
    }
}
