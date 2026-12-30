import SwiftUI

/// The space the art was baked in: units with the middle at zero and up
/// positive, laid over a canvas. Every instrument is cut from squares of half
/// a unit.
struct Bench {
    /// Points to a unit.
    var unit: CGFloat
    var middle: CGPoint

    /// The whole baked picture.
    static let picture = CGSize(width: 4.02, height: 2.6)
    /// The corner of every opening.
    static let corner = 0.13

    /// `across` moves it along, for a key that is not the middle one.
    func frame(across: Double = 0) -> CGRect {
        CGRect(x: middle.x + (across - Self.picture.width / 2) * unit, y: middle.y - Self.picture.height / 2 * unit,
               width: Self.picture.width * unit, height: Self.picture.height * unit)
    }

    func callAsFunction(_ p: CGPoint) -> CGPoint { CGPoint(x: middle.x + p.x * unit, y: middle.y - p.y * unit) }

    func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> CGRect {
        CGRect(x: middle.x + (x - width / 2) * unit, y: middle.y - (y + height / 2) * unit, width: width * unit, height: height * unit)
    }

    /// Bends letters round a barrel. `along` and `across` place their middle.
    func print(_ outline: Glyphs, em: Double, on barrel: Barrel, along: Double, across: Double, into path: inout Path) {
        for loop in outline.loops {
            path.addLines(loop.map { p in
                let (over, up) = (p.x * em, p.y * em)
                return self(barrel.isUpright ? barrel.place(along: along + over, across: across + up) : barrel.place(along: along + up, across: across + over))
            })
            path.closeSubpath()
        }
    }

    /// A printed line: `long` of it from `foot`, across the way it turns.
    func rule(on barrel: Barrel, along: Double, from foot: Double, long: Double, thick: Double, into path: inout Path) {
        path.addLines([(-1.0, 0.0), (1, 0), (1, 1), (-1, 1)].map { side, end in
            self(barrel.place(along: along + side * thick / 2, across: foot + end * long))
        })
        path.closeSubpath()
    }

    /// The well a part sits in, and how the panel shades near it.
    func well(_ name: String, across: Double = 0, in context: GraphicsContext) {
        context.draw(Image("\(name)-base"), in: frame(across: across))
    }

    /// A part, standing out of its well: what is painted on it, under the
    /// baked light, and cut to its own outline.
    func part(_ name: String, across: Double = 0, in context: GraphicsContext, paint: (GraphicsContext) -> Void) {
        let frame = frame(across: across)
        var inside = context
        inside.clipToLayer { $0.draw(Image("\(name)-cover"), in: frame) }
        inside.drawLayer { layer in
            paint(layer)
            layer.blendMode = .multiply
            layer.draw(Image("\(name)-lit"), in: frame)
            layer.blendMode = .screen
            layer.draw(Image("\(name)-shine"), in: frame)
        }
    }

    /// The same of one plain colour, in its well.
    func key(_ name: String, across: Double = 0, _ body: Color, in context: GraphicsContext) {
        well(name, across: across, in: context)
        part(name, across: across, in: context) { $0.fill(Path(frame(across: across)), with: .color(body)) }
    }
}

/// The colours of the parts, before any light falls on them.
struct Enamel: Equatable {
    var body: Color
    var ink: Color

    /// Yours: what today changed, and a lamp that is lit.
    static let yours = Color(.sRGB, red: 1, green: 113 / 255, blue: 55 / 255)
    /// A key on its way: the colour comes as it lands, not as it leaves.
    static func pressed(_ press: Double, _ scheme: ColorScheme) -> Color {
        plain(scheme).body.mix(with: yours, by: min(max((press - 0.75) / 0.25, 0), 1))
    }

    /// A little paler than the panel, so a part is not taken for it. `PALE` in
    /// `Tools/Art`.
    static func plain(_ scheme: ColorScheme) -> Enamel {
        scheme == .dark
            ? Enamel(body: Color(.sRGB, red: 85.5 / 255, green: 85.5 / 255, blue: 87.5 / 255), ink: Color(white: 0.95))
            : Enamel(body: Color(.sRGB, red: 1, green: 253.5 / 255, blue: 249 / 255), ink: Color(white: 0.11))
    }
}

extension View {
    /// Room for all that was baked, in the space of the instrument itself: a
    /// shadow may fall past it.
    func benched(_ unit: CGFloat, width: Double = Bench.picture.width, height: Double) -> some View {
        frame(width: Bench.picture.width * unit, height: Bench.picture.height * unit)
            .frame(width: width * unit, height: height * unit)
    }
}
