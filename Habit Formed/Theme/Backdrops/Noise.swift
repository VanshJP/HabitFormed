import Foundation

/// Hills and hollows that are the same every time: smooth between points whose
/// heights, 0 to 1, come from where they are.
nonisolated struct Noise {
    var seed: UInt64

    func callAsFunction(_ x: Double, _ y: Double) -> Double {
        let (left, top) = (x.rounded(.down), y.rounded(.down))
        let (u, v) = (ease(x - left), ease(y - top))
        let (i, j) = (Int(left), Int(top))
        let above = at(i, j) + (at(i + 1, j) - at(i, j)) * u
        let below = at(i, j + 1) + (at(i + 1, j + 1) - at(i, j + 1)) * u
        return above + (below - above) * v
    }

    private func ease(_ t: Double) -> Double { t * t * t * (t * (t * 6 - 15) + 10) }

    private func at(_ i: Int, _ j: Int) -> Double {
        var h = UInt64(bitPattern: Int64(i)) &* 0x9E37_79B9_7F4A_7C15 ^ UInt64(bitPattern: Int64(j)) &* 0xC2B2_AE3D_27D4_EB4F ^ seed
        h = (h ^ h >> 30) &* 0xBF58_476D_1CE4_E5B9
        h = (h ^ h >> 27) &* 0x94D0_49BB_1331_11EB
        return Double((h ^ h >> 31) >> 11) / Double(1 << 53)
    }
}
