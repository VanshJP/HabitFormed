import SwiftUI

/// A wide key with a step's name on it. Pressed, it goes down and stays, its
/// words go quiet and its lamp lights: what is left to do is what stands up. It
/// catches like the key of a tape deck: under a finger it goes in a little past
/// where it stays, and a second push lets it out.
///
/// The others are drawn at one shape and any size. This one is always as thick
/// and its lamp as large, and grows between its corners with its words.
struct StepKey: View, Animatable {
    var words: String
    /// The goal it is for.
    var detail: String?
    /// 0 standing up, 1 down and caught, `deep` under a finger.
    var press: Double
    var lamp: Double
    /// Its goal's name stands over it, and is larger.
    var isPart = false
    /// At least this tall. With room to spare, its words go under the lamp.
    var tall = Self.height

    @Environment(\.palette) private var palette

    static let height: CGFloat = 72
    /// As far in as it goes.
    static let deep = 1.31
    private static let baked = KeyFace.baked + [("deep", deep)]

    var animatableData: AnimatablePair<Double, Double> {
        get { .init(press, lamp) }
        set { (press, lamp) = (newValue.first, newValue.second) }
    }

    var body: some View {
        let press = min(max(press, 0), Self.deep), isTall = tall > 1.6 * Self.height
        VStack(alignment: .leading, spacing: 1) {
            Text(words).font(.face(isPart ? .part : .step)).foregroundStyle(palette.ink.mix(with: palette.quiet, by: min(max(lamp, 0), 1)))
            if let detail { Text(detail).font(.face(.small)).monospacedDigit().foregroundStyle(palette.quiet).contentTransition(.numericText()) }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: !isTall)
        .padding(isTall ? .init(top: 50, leading: 16, bottom: 16, trailing: 14) : .init(top: 11, leading: 20, bottom: 11, trailing: 60))
        .frame(maxWidth: .infinity, minHeight: tall, alignment: isTall ? .bottomLeading : .leading)
        // Seen from below, what is nearer stands a little higher.
        .offset(y: 6.2 * press - 5)
        .background {
            ZStack {
                ForEach(KeyFace.between(press, of: Self.baked), id: \.0) { name, share in
                    KeyCast(state: name, lamp: min(max(lamp, 0), 1))
                        // Faded as one, or the dark of the well shows through it on the way.
                        .compositingGroup()
                        .opacity(share)
                        .transition(.identity)
                }
            }
        }
    }
}

/// The key as it was baked in one of its places, stretched to the space.
private struct KeyCast: View {
    var state: String
    var lamp: Double

    @Environment(\.colorScheme) private var scheme

    /// How far the picture goes on past the opening, for the shadow.
    private static let past = CGSize(width: 26, height: 94)
    /// The lamp's middle from the top and the end of the opening.
    private static let lamp = CGPoint(x: 34, y: 36)
    /// Where the lamp is seen, as far as the key stands out.
    private static let seen = ["up": CGSize(width: 2, height: -5.7), "rest": CGSize(width: 0.6, height: -1.6), "down": CGSize(width: -0.8, height: 2.2),
                               "deep": CGSize(width: -1.6, height: 4.5)]

    var body: some View {
        ZStack {
            art("base")
            ZStack {
                Enamel.plain(scheme).body.overlay(alignment: .topTrailing) { glass }
                art("lit").blendMode(.multiply)
                art("shine").blendMode(.screen)
            }
            .compositingGroup()
            .mask { art("cover") }
        }
        .overlay(alignment: .topTrailing) {
            RadialGradient(colors: [Enamel.yours.opacity(0.42), Enamel.yours.opacity(0)], center: .center, startRadius: 0, endRadius: 15)
                .modifier(OnLamp(size: 44, seen: Self.seen[state] ?? .zero, middle: middle))
                .opacity(lamp)
        }
        .padding(.horizontal, -Self.past.width)
        .padding(.vertical, -Self.past.height)
        .allowsHitTesting(false)
    }

    private var middle: CGPoint { CGPoint(x: Self.past.width + Self.lamp.x, y: Self.past.height + Self.lamp.y) }

    private var glass: some View {
        Circle()
            .fill(Color.black.opacity(scheme == .dark ? 0.35 : 0.16).mix(with: Enamel.yours, by: lamp))
            .modifier(OnLamp(size: 16, seen: Self.seen[state] ?? .zero, middle: middle))
    }

    /// All but the band under the lamp, and the length between the words'
    /// start and the lamp, keeps its shape.
    private func art(_ part: String) -> some View {
        Image("bar-\(state)-\(part)").resizable(capInsets: .init(top: 148, leading: 60, bottom: 108, trailing: 92))
    }

    private struct OnLamp: ViewModifier {
        var size: CGFloat
        var seen: CGSize
        var middle: CGPoint

        func body(content: Content) -> some View {
            content.frame(width: size, height: size).offset(x: seen.width - middle.x + size / 2, y: seen.height + middle.y - size / 2)
        }
    }
}
