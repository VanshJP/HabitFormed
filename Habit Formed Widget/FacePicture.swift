import SwiftUI
import WidgetKit

/// An instrument as one flat picture. The system keeps a widget's views, and
/// refuses art larger than the widget; and a tinted Home Screen only leaves
/// pictures their colours.
struct FacePicture: View {
    var instrument: Instrument

    @Environment(\.colorScheme) private var scheme
    @Environment(\.palette) private var palette
    @Environment(\.widgetRenderingMode) private var mode

    var body: some View {
        GeometryReader { proxy in
            let unit = min((proxy.size.width - 14) / instrument.span, proxy.size.height / instrument.rise)
            // Its shadow may fall past it, under the words.
            let past = 0.45 * unit
            let size = CGSize(width: proxy.size.width + 2 * past, height: proxy.size.height + 2 * past)
            if let picture = draw(unit: unit, size: size) {
                Image(uiImage: picture)
                    .resizable()
                    .widgetAccentedRenderingMode(.fullColor)
                    .frame(width: size.width, height: size.height)
                    .offset(x: -past, y: -past)
            }
        }
        .accessibilityHidden(true)
    }

    private func draw(unit: CGFloat, size: CGSize) -> UIImage? {
        guard size.width > 1, size.height > 1 else { return nil }
        let face = InstrumentFace(instrument: instrument, unit: unit)
            .frame(width: size.width, height: size.height)
            .environment(\.colorScheme, scheme)
            // Letters in white, as the system makes every other word there.
            .environment(\.palette, mode == .fullColor ? palette : .warm)
        let renderer = ImageRenderer(content: face)
        renderer.scale = 3
        return renderer.uiImage
    }
}
