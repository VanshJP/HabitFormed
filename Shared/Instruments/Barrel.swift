import CoreGraphics
import Foundation

/// Where a point printed on a turned surface lands on the screen, as seen by
/// the eye the art was baked with. In the art's units, up is positive.
nonisolated struct Barrel: Sendable {
    var radius: Double
    /// How far the front of it stands out of the panel, or sits behind it.
    var proud: Double
    /// Drums turn up and down, the tape side to side.
    var isUpright = false

    static let drum = Barrel(radius: 1.05, proud: 0.26)
    static let tape = Barrel(radius: 2.3, proud: -0.05, isUpright: true)
    /// In front of the panel and a little below, as a phone is held.
    private static let eye = (height: -4.0, away: 15.0)

    /// `along` runs around it, `across` over its width.
    func place(along: Double, across: Double) -> CGPoint {
        let (height, away) = Self.eye
        // From below, the front of a drum is a little under its middle.
        let angle = (isUpright ? along : along + proud * height / away) / radius
        let near = away / (away - proud + radius * (1 - cos(angle)))
        let round = radius * sin(angle)
        let (x, y) = isUpright ? (round, across) : (across, round)
        return CGPoint(x: x * near, y: height + (y - height) * near)
    }
}
