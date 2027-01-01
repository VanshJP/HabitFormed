import SwiftUI

/// The northern sky looking up, with the pole star near the middle. Each star is about
/// where it is: its hour, its height above the equator and how bright it looks.
nonisolated enum Stars {
    private typealias Star = (hour: Double, height: Double, size: Double)

    /// Stars joined in the order given, and a line that starts again at each.
    private static let figures: [[Star]] = [
        // The Plough
        [(13.79, 49.3, 1.9), (13.40, 54.9, 2.2), (12.90, 56.0, 1.8), (12.26, 57.0, 3.3), (11.90, 53.7, 2.4), (11.03, 56.4, 2.3), (11.06, 61.8, 1.8), (12.26, 57.0, 3.3)],
        // The Little Bear
        [(2.53, 89.3, 2.0), (17.54, 86.6, 4.3), (16.77, 82.0, 4.2), (15.73, 77.8, 4.3), (14.85, 74.2, 2.1), (15.35, 71.8, 3.0), (16.29, 75.8, 4.9), (15.73, 77.8, 4.3)],
        // Cassiopeia
        [(0.15, 59.1, 2.3), (0.68, 56.5, 2.2), (0.95, 60.7, 2.2), (1.43, 60.2, 2.7), (1.91, 63.7, 3.4)],
        // The Swan
        [(20.69, 45.3, 1.3), (20.37, 40.3, 2.2), (19.94, 35.1, 3.9), (19.51, 28.0, 3.1)], [(19.75, 45.1, 2.9), (20.37, 40.3, 2.2), (20.77, 34.0, 2.5)],
        // The Charioteer
        [(5.28, 46.0, 0.1), (5.99, 44.9, 1.9), (6.00, 37.2, 2.6), (5.44, 28.6, 1.7), (4.95, 33.2, 2.7), (5.28, 46.0, 0.1)],
        // Andromeda and Pegasus
        [(2.07, 42.3, 2.1), (1.16, 35.6, 2.1), (0.66, 30.9, 3.3), (0.14, 29.1, 2.1), (23.06, 28.1, 2.4), (23.08, 15.2, 2.5), (0.22, 15.2, 2.8), (0.14, 29.1, 2.1)],
        // The Twins
        [(7.58, 31.9, 1.6), (6.73, 25.1, 3.0), (6.38, 22.5, 2.9)], [(7.76, 28.0, 1.1), (7.34, 22.0, 3.5), (6.63, 16.4, 1.9)],
        // The Lion
        [(9.76, 23.8, 3.0), (10.28, 23.4, 3.4), (10.33, 19.8, 2.1), (10.12, 16.8, 3.5), (10.14, 12.0, 1.4), (11.24, 15.4, 3.3), (11.82, 14.6, 2.1), (11.24, 20.5, 2.6), (10.33, 19.8, 2.1)],
        // The Herdsman
        [(14.26, 19.2, 0.0), (14.75, 27.1, 2.4), (15.26, 33.3, 3.5), (15.03, 40.4, 3.5), (14.53, 38.3, 3.0), (14.53, 30.4, 3.6), (14.26, 19.2, 0.0)],
    ]

    static func draw(in context: inout GraphicsContext, size: CGSize, tones: Backdrop.Tones) {
        let pole = CGPoint(x: size.width * 0.5, y: size.height * 0.42), reach = size.height * 0.68
        func place(_ hour: Double, _ height: Double) -> CGPoint {
            // Clockwise, as it is to someone facing north.
            let angle = hour / 24 * 2 * .pi - 1.7, far = (90 - height) / 90 * reach
            return CGPoint(x: pole.x + cos(angle) * far, y: pole.y + sin(angle) * far)
        }
        for figure in figures {
            var line = Path()
            line.addLines(figure.map { place($0.hour, $0.height) })
            context.stroke(line, with: .color(tones.ink.opacity(0.28)), lineWidth: 0.9)
        }
        for star in figures.joined() {
            let radius = max(0.9, 3.9 - star.size * 0.62), at = place(star.hour, star.height)
            let round = Path(ellipseIn: CGRect(x: at.x - radius, y: at.y - radius, width: radius * 2, height: radius * 2))
            context.fill(round, with: .color(tones.ink))
        }
    }
}
