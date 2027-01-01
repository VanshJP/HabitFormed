import SwiftUI

/// What is behind Today and the goals. Each is drawn in lines and flat colour, for
/// light and for dark.
nonisolated enum Backdrop: String, CaseIterable, Identifiable, Sendable {
    case contours, waves, ridges, stars, dots, stripes, plain

    static let standard = Backdrop.contours

    var id: String { rawValue }

    var name: String {
        switch self {
        case .contours: "Contours"
        case .waves: "Waves"
        case .ridges: "Ridges"
        case .stars: "Stars"
        case .dots: "Dots"
        case .stripes: "Stripes"
        case .plain: "Plain"
        }
    }

    /// The colours it is drawn with. Words sit straight on the paper, so an ink is
    /// never far from it.
    struct Tones {
        var paper: Color
        var card: Color
        var ink: Color
        var others: [Color] = []
    }

    func tones(_ scheme: ColorScheme) -> Tones {
        let isDark = scheme == .dark
        return switch self {
        case .contours: isDark ? Tones(paper: .hex(0x0E1D19), card: .hex(0x1C2E29), ink: .hex(0x1E3A32)) : Tones(paper: .hex(0xE9EDE4), card: .white, ink: .hex(0xC9D6C5))
        case .waves: isDark ? Tones(paper: .hex(0x0C1A33), card: .hex(0x1A2B48), ink: .hex(0x1D3558)) : Tones(paper: .hex(0xE2EBF1), card: .white, ink: .hex(0xC3D5E1))
        case .ridges: isDark ? Tones(paper: .hex(0x101418), card: .hex(0x1F252B), ink: .clear, others: [.hex(0x151A1F), .hex(0x1A2026), .hex(0x20272E), .hex(0x262E36)])
            : Tones(paper: .hex(0xEFF1F2), card: .white, ink: .clear, others: [.hex(0xE4E8EA), .hex(0xDAE0E3), .hex(0xD0D8DC), .hex(0xC6D0D5)])
        case .stars: isDark ? Tones(paper: .hex(0x0C1228), card: .hex(0x1A2140), ink: .hex(0x7480AD)) : Tones(paper: .hex(0xF0EBDF), card: .hex(0xFFFDF8), ink: .hex(0xA39F9C))
        case .dots: isDark ? Tones(paper: .hex(0x1E1311), card: .hex(0x30201D), ink: .hex(0x45241D)) : Tones(paper: .hex(0xFAF1E7), card: .white, ink: .hex(0xF6D5C3))
        case .stripes: isDark ? Tones(paper: .hex(0x1A1613), card: .hex(0x2B2520), ink: .hex(0x57291C), others: [.hex(0x6B3D1D), .hex(0x6E5322), .hex(0x284A46), .hex(0x1F3635)])
            : Tones(paper: .hex(0xF6EEE0), card: .hex(0xFFFDF9), ink: .hex(0xEBB49C), others: [.hex(0xF2C79C), .hex(0xF4DDAE), .hex(0xBFD9CF), .hex(0xA3C8C1)])
        case .plain: Tones(paper: AppColors.page, card: AppColors.card, ink: .clear)
        }
    }

    func draw(in context: inout GraphicsContext, size: CGSize, tones: Tones) {
        switch self {
        case .contours: Contours.draw(in: &context, size: size, tones: tones)
        case .waves: Waves.draw(in: &context, size: size, tones: tones)
        case .ridges: Ridges.draw(in: &context, size: size, tones: tones)
        case .stars: Stars.draw(in: &context, size: size, tones: tones)
        case .dots: Dots.draw(in: &context, size: size, tones: tones)
        case .stripes: Stripes.draw(in: &context, size: size, tones: tones)
        case .plain: break
        }
    }
}

private nonisolated extension Color {
    static func hex(_ value: Int) -> Color {
        Color(red: Double(value >> 16 & 255) / 255, green: Double(value >> 8 & 255) / 255, blue: Double(value & 255) / 255)
    }
}
