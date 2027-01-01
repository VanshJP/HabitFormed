import SwiftUI

/// The sea as it is printed on cloth, large: two rounds to a wave, and calm water above.
nonisolated enum Waves {
    private static let radius = 58.0
    /// How far down the page the water begins.
    private static let shore = 0.5

    static func draw(in context: inout GraphicsContext, size: CGSize, tones: Backdrop.Tones) {
        let top = size.height * shore
        for row in 0...Int((size.height - top) / (radius / 2)) + 3 {
            let y = top + radius + Double(row) * radius / 2
            for column in -1...Int(size.width / (radius * 2)) + 1 {
                let x = Double(column) * radius * 2 + (row.isMultiple(of: 2) ? 0 : radius)
                func round(_ share: Double) -> Path { Path(ellipseIn: CGRect(x: x - radius * share, y: y - radius * share, width: radius * 2 * share, height: radius * 2 * share)) }
                context.fill(round(1), with: .color(tones.paper))
                for share in [1, 0.55] { context.stroke(round(share), with: .color(tones.ink), lineWidth: 1.3) }
            }
        }
    }
}
