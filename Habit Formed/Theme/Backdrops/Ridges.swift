import SwiftUI

/// Four ridges one in front of another, flat as cut paper, under an open sky.
nonisolated enum Ridges {
    /// How far down the page each one stands, and how high its peaks are.
    private static let ridges: [(foot: Double, high: Double)] = [(0.7, 96), (0.79, 82), (0.88, 74), (0.97, 60)]

    static func draw(in context: inout GraphicsContext, size: CGSize, tones: Backdrop.Tones) {
        let noise = Noise(seed: 31)
        /// Sharp at the top and soft in the valley.
        func peak(_ x: Double, _ y: Double) -> Double { 1 - abs(2 * noise(x, y) - 1) }
        for (i, ridge) in ridges.enumerated() {
            let y = size.height * ridge.foot, row = Double(i) * 5.3
            var land = Path()
            land.move(to: CGPoint(x: -4, y: size.height))
            for x in stride(from: -4.0, through: size.width + 4, by: 3) {
                land.addLine(to: CGPoint(x: x, y: y - peak(x / 128 + row, row) * ridge.high - peak(x / 47 + row, row + 2) * ridge.high * 0.16))
            }
            land.addLine(to: CGPoint(x: size.width + 4, y: size.height))
            context.fill(land, with: .color(tones.others[i]))
        }
    }
}
