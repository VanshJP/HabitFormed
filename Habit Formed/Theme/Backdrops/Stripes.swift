import SwiftUI

/// Five stripes down the page and round a corner, as on a van from 1976.
nonisolated enum Stripes {
    static func draw(in context: inout GraphicsContext, size: CGSize, tones: Backdrop.Tones) {
        let band = size.width * 0.042, turn = size.width * 0.3
        let right = size.width * 0.9, foot = size.height * 0.8
        for (i, color) in ([tones.ink] + tones.others).enumerated() {
            let off = Double(i) * band
            var stripe = Path()
            stripe.move(to: CGPoint(x: right - off, y: -band))
            stripe.addLine(to: CGPoint(x: right - off, y: size.height * 0.3))
            stripe.addArc(tangent1End: CGPoint(x: right - off, y: foot - off), tangent2End: CGPoint(x: -band, y: foot - off), radius: turn + Double(4 - i) * band)
            stripe.addLine(to: CGPoint(x: -band, y: foot - off))
            context.stroke(stripe, with: .color(color), lineWidth: band + 0.5)
        }
    }
}
