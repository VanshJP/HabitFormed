import SwiftUI

/// A map of a few wide hills: a line for each height.
nonisolated enum Contours {
    private static let cell = 5.0
    private static let heights = 9
    /// Where each hill is and how wide, as parts of the page, and how high.
    private static let hills: [(x: Double, y: Double, wide: Double, tall: Double, high: Double)] = [
        (0.78, 0.74, 0.46, 0.17, 1), (0.02, 1.0, 0.42, 0.14, 0.75), (1.0, 0.0, 0.5, 0.13, 0.8), (-0.1, 0.36, 0.4, 0.12, 0.45),
    ]

    static func draw(in context: inout GraphicsContext, size: CGSize, tones: Backdrop.Tones) {
        // Bent a little, or the hills would be as round as eggs.
        func height(_ x: Double, _ y: Double) -> Double {
            let (u, v) = ((x + sin(y / 71) * 16) / size.width, (y + sin(x / 83) * 15) / size.height)
            return hills.reduce(0) { $0 + $1.high * exp(-pow((u - $1.x) / $1.wide, 2) - pow((v - $1.y) / $1.tall, 2)) }
        }
        let columns = Int(size.width / cell) + 2, rows = Int(size.height / cell) + 2
        let land = (0..<rows).map { r in (0..<columns).map { c in height(Double(c) * cell, Double(r) * cell) } }
        var lines = Path()
        for r in 0..<rows - 1 {
            for c in 0..<columns - 1 {
                let corners = [land[r][c], land[r][c + 1], land[r + 1][c + 1], land[r + 1][c]]
                let low = Int((corners.min()! * Double(heights)).rounded(.up)), high = Int((corners.max()! * Double(heights)).rounded(.down))
                guard low <= high else { continue }
                for level in low...high {
                    let ends = crossings(corners, at: Double(level) / Double(heights), x: Double(c) * cell, y: Double(r) * cell)
                    for i in stride(from: 0, to: ends.count - 1, by: 2) {
                        lines.move(to: ends[i])
                        lines.addLine(to: ends[i + 1])
                    }
                }
            }
        }
        context.stroke(lines, with: .color(tones.ink), style: .init(lineWidth: 1.3, lineCap: .round))
    }

    /// Where a line of one height goes in and out of a square.
    private static func crossings(_ corners: [Double], at level: Double, x: Double, y: Double) -> [CGPoint] {
        let places = [CGPoint(x: x, y: y), CGPoint(x: x + cell, y: y), CGPoint(x: x + cell, y: y + cell), CGPoint(x: x, y: y + cell)]
        return (0..<4).compactMap { i in
            let (a, b) = (corners[i], corners[(i + 1) % 4])
            guard (a < level) != (b < level) else { return nil }
            let t = (level - a) / (b - a), (p, q) = (places[i], places[(i + 1) % 4])
            return CGPoint(x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t)
        }
    }
}
