import SwiftUI

/// Print seen from up close: dots that grow toward one corner, and nothing elsewhere.
nonisolated enum Dots {
    private static let gap = 13.0

    static func draw(in context: inout GraphicsContext, size: CGSize, tones: Backdrop.Tones) {
        var dots = Path()
        let corner = CGPoint(x: size.width * 1.05, y: size.height * 1.02), reach = size.height * 0.62
        for row in 0...Int(size.height / gap) + 1 {
            for column in 0...Int(size.width / (gap * 2)) + 1 {
                let x = (Double(column) + (row.isMultiple(of: 2) ? 0 : 0.5)) * gap * 2, y = Double(row) * gap
                let near = 1 - hypot(x - corner.x, (y - corner.y) * 0.85) / reach, radius = gap * 0.62 * near
                guard radius > 0.6 else { continue }
                dots.addEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
            }
        }
        context.fill(dots, with: .color(tones.ink))
    }
}
