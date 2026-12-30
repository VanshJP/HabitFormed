import CoreText
import SwiftUI

/// Letters as closed lines of many points, so they can be bent round a drum.
struct Glyphs {
    /// In ems, up positive, the middle of a capital at zero.
    var loops: [[CGPoint]]

    private static var known: [String: Glyphs] = [:]

    static func of(_ text: String) -> Glyphs {
        if let outline = known[text] { return outline }
        let outline = Glyphs(text)
        known[text] = outline
        return outline
    }

    private init(_ text: String) {
        let size: CGFloat = 100
        let font = UIFont.systemFont(ofSize: size, weight: .medium) as CTFont
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.init(kCTFontAttributeName as String): font]))
        let path = CGMutablePath()
        for run in CTLineGetGlyphRuns(line) as? [CTRun] ?? [] {
            let count = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: count), places = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRange(), &glyphs)
            CTRunGetPositions(run, CFRange(), &places)
            for (glyph, place) in zip(glyphs, places) {
                guard let shape = CTFontCreatePathForGlyph(font, glyph, nil) else { continue }
                path.addPath(shape, transform: .init(translationX: place.x, y: place.y))
            }
        }
        let middle = CGPoint(x: path.boundingBoxOfPath.midX, y: CTFontGetCapHeight(font) / 2)
        loops = path.points.map { $0.map { CGPoint(x: ($0.x - middle.x) / size, y: ($0.y - middle.y) / size) } }
    }
}

private extension CGPath {
    /// Its loops, with a point at least every few hundredths of an em.
    var points: [[CGPoint]] {
        var loops: [[CGPoint]] = [], loop: [CGPoint] = [], last = CGPoint.zero
        func go(_ steps: Int, _ at: (CGFloat) -> CGPoint) {
            for i in 1...steps { loop.append(at(CGFloat(i) / CGFloat(steps))) }
            last = loop[loop.count - 1]
        }
        applyWithBlock { element in
            let p = element.pointee.points
            func line(to b: CGPoint) {
                let a = last
                go(max(1, Int(hypot(b.x - a.x, b.y - a.y) / 6))) { t in CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
            }
            switch element.pointee.type {
            case .moveToPoint:
                if !loop.isEmpty { loops.append(loop) }
                last = p[0]
                loop = [last]
            case .addLineToPoint: line(to: p[0])
            case .closeSubpath: if let first = loop.first { line(to: first) }
            case .addQuadCurveToPoint:
                let (a, c, b) = (last, p[0], p[1])
                go(8) { t in let u = 1 - t; return CGPoint(x: u * u * a.x + 2 * u * t * c.x + t * t * b.x, y: u * u * a.y + 2 * u * t * c.y + t * t * b.y) }
            case .addCurveToPoint:
                let (a, c, d, b) = (last, p[0], p[1], p[2])
                go(10) { t in
                    let u = 1 - t, (i, j, k, l) = (u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t)
                    return CGPoint(x: i * a.x + j * c.x + k * d.x + l * b.x, y: i * a.y + j * c.y + k * d.y + l * b.y)
                }
            default: break
            }
        }
        if !loop.isEmpty { loops.append(loop) }
        return loops
    }
}
