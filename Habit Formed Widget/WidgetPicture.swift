import SwiftUI
import WidgetKit

/// An instrument as one flat picture. The system keeps a widget's views, and
/// refuses art larger than the widget; and a tinted Home Screen only leaves
/// pictures their colours.
///
/// A press has the system draw the widget again, and the next press is lost if it
/// is still down when that lands. So what has not changed is not drawn twice.
struct WidgetPicture<Content: View>: View {
    /// All that `content` is drawn from, apart from its size and day or night.
    var name: String
    /// How far its shadow may fall past its own box.
    var past: CGFloat = 24
    /// Drawn for a size, and shown at it.
    @ViewBuilder var content: (CGSize) -> Content

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { proxy in
            let size = CGSize(width: proxy.size.width + 2 * past, height: proxy.size.height + 2 * past)
            if let picture = draw(proxy.size, in: size) {
                Image(uiImage: picture)
                    .resizable()
                    .widgetAccentedRenderingMode(.fullColor)
                    .frame(width: size.width, height: size.height)
                    .offset(x: -past, y: -past)
            }
        }
        .accessibilityHidden(true)
    }

    private func draw(_ space: CGSize, in size: CGSize) -> UIImage? {
        guard space.width > 1, space.height > 1 else { return nil }
        let name = "\(name) \(space.width)x\(space.height) \(scheme)" as NSString
        if let picture = Drawn.pictures.object(forKey: name) { return picture }
        let renderer = ImageRenderer(content: content(space)
            .frame(width: size.width, height: size.height)
            // A shadow longer than the picture fades out, and is not cut off.
            .mask { Rectangle().padding(past / 2).blur(radius: past / 5) }
            .panel()
            .environment(\.dynamicTypeSize, .large)
            .environment(\.colorScheme, scheme))
        renderer.scale = 3
        guard let picture = renderer.uiImage else { return nil }
        Drawn.pictures.setObject(picture, forKey: name)
        return picture
    }
}

/// Enough for a day's keys, up and down, by day and at night. A widget is given
/// little memory.
private enum Drawn {
    static let pictures: NSCache<NSString, UIImage> = {
        let pictures = NSCache<NSString, UIImage>()
        pictures.countLimit = 24
        return pictures
    }()
}

/// A step's key, at whatever size it is given.
struct KeyPicture: View {
    var ask: Ask
    var isDown: Bool

    private var words: String { ask.isNumber ? ask.prompt : ask.title }

    var body: some View {
        WidgetPicture(name: "\(words)|\(ask.goalLine ?? "")|\(isDown)") { space in
            // Shorter than a key is thick, all of it is drawn smaller.
            let scale = min(space.height / StepKey.height, 1)
            // A key here cannot grow with its words. Long ones have it to themselves.
            ViewThatFits(in: .vertical) {
                key(ask.goalLine, tall: space.height / scale)
                key(nil, tall: space.height / scale)
            }
            .minimumScaleFactor(0.7)
            .frame(width: space.width / scale, height: space.height / scale)
            .scaleEffect(scale)
        }
    }

    private func key(_ detail: String?, tall: CGFloat) -> StepKey {
        StepKey(words: words, detail: detail, press: isDown ? 1 : 0, lamp: isDown ? 1 : 0, tall: tall)
    }
}
