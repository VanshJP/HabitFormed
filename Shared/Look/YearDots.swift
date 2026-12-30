import SwiftUI

/// A dot a day, larger the more was done, and today's in orange. A day with
/// nothing looks like a day still to come.
struct YearDots: View, Animatable {
    var year: Year
    /// 0 to 1, as they come up one after another.
    var shown = 1.0
    var columns = 25
    /// A thin band, a week to a column, and not a page of them.
    var isBand = false
    /// Every day of it in orange: a goal reached.
    var isLit = false

    @Environment(\.palette) private var palette

    var animatableData: Double {
        get { shown }
        set { shown = newValue }
    }

    var body: some View {
        let days = year.days.count, rows = isBand ? 7 : (days + columns - 1) / columns, columns = isBand ? (days + 6) / 7 : columns
        Canvas { context, size in
            let pitch = size.width / CGFloat(columns)
            for (i, taken) in year.days.enumerated() {
                // So small, today's has to be found.
                let count = isBand && i == year.today && taken > 0 ? 5 : taken
                let up = min(1, max(0, shown * 1.9 - Double(i) / Double(days) * 0.9))
                guard up > 0 else { continue }
                let radius = pitch * (count == 0 ? 0.1 : 0.18 + 0.05 * CGFloat(min(count, 5))) * (0.6 + 0.4 * up) * (isBand ? 1.2 : 1)
                let (across, down) = isBand ? (i / rows, i % rows) : (i % columns, i / columns)
                let middle = CGPoint(x: (CGFloat(across) + 0.5) * pitch, y: (CGFloat(down) + 0.5) * pitch)
                let dot = Path(ellipseIn: CGRect(x: middle.x - radius, y: middle.y - radius, width: radius * 2, height: radius * 2))
                context.fill(dot, with: .color(color(of: i, count).opacity(up)))
            }
        }
        .aspectRatio(CGFloat(columns) / CGFloat(rows), contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("Your year")
        .accessibilityValue("\(year.total) steps on \(year.days.count { $0 > 0 }) days")
    }

    private func color(of day: Int, _ count: Int) -> Color {
        if count == 0 { return palette.ink.opacity(0.3) }
        return isLit || day == year.today ? palette.flag : palette.ink.opacity(0.62)
    }
}
