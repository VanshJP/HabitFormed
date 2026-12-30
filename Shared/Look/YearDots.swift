import SwiftUI

/// A dot a day, larger the more was done. A day with nothing looks like a day
/// still to come.
struct YearDots: View, Animatable {
    var year: Year
    /// 0 to 1, as they come up one after another.
    var shown = 1.0
    var columns = 25

    @Environment(\.palette) private var palette

    var animatableData: Double {
        get { shown }
        set { shown = newValue }
    }

    var body: some View {
        let rows = (year.days.count + columns - 1) / columns
        Canvas { context, size in
            let pitch = size.width / CGFloat(columns)
            for (i, count) in year.days.enumerated() {
                let up = min(1, max(0, shown * 1.9 - Double(i) / Double(year.days.count) * 0.9))
                guard up > 0 else { continue }
                let radius = pitch * (count == 0 ? 0.1 : 0.18 + 0.05 * CGFloat(min(count, 5))) * (0.6 + 0.4 * up)
                let middle = CGPoint(x: (CGFloat(i % columns) + 0.5) * pitch, y: (CGFloat(i / columns) + 0.5) * pitch)
                let dot = Path(ellipseIn: CGRect(x: middle.x - radius, y: middle.y - radius, width: radius * 2, height: radius * 2))
                let color = count == 0 ? palette.ink.opacity(palette.isWarm ? 0.5 : 0.3) : palette.flag
                context.fill(dot, with: .color(color.opacity(up)))
            }
        }
        .aspectRatio(CGFloat(columns) / CGFloat(rows), contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("Your year")
        .accessibilityValue("\(year.total) steps on \(year.days.count { $0 > 0 }) days")
    }
}
