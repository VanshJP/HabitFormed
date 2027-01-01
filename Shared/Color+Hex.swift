import SwiftUI

extension Color {
    /// A habit's colour as it is kept: "#0D8488".
    nonisolated init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let (r, g, b): (UInt64, UInt64, UInt64) = switch hex.count {
        case 3: ((int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6, 8: (int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (13, 132, 136)
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255)
    }

    /// The same as a glyph: lighter at night, so that it stays clear.
    var glyphTone: Color {
        let (day, night) = (UIColor(self), UIColor(mix(with: .white, by: 0.35)))
        return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? night : day })
    }
}
