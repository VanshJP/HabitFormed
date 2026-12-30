import Foundation

/// How a drum follows a thumb. Up is more. It stays under the finger however far
/// that goes, and lands in the digit it was left at: a flick carries it into the
/// next, and never further, so it cannot run away with a number.
nonisolated enum Spin {
    /// How many digits it is turned by so many points.
    static func faces(_ height: CGFloat, unit: CGFloat) -> Double { Double(-height / unit) / WheelFace.face }

    /// Where it comes to rest, let go at a speed in points a second.
    static func landing(_ height: CGFloat, speed: CGFloat, unit: CGFloat) -> Int {
        let flick = faces(speed * 0.15, unit: unit)
        return Int((faces(height, unit: unit) + min(max(flick, -0.45), 0.45)).rounded())
    }

    /// It rests in each digit: slow to leave one, and falls into the next.
    static func seated(_ faces: Double) -> Double { faces - 0.8 * sin(2 * .pi * faces) / (2 * .pi) }
}
