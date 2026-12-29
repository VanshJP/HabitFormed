import SwiftUI

/// A goal's circle on its tree: its glyph in a ring that closes as it gets
/// there, full of its color with a check once done. A habit's is a rounded
/// square, since it is kept rather than finished.
struct GoalNode: View {
    let item: GoalItem
    /// The step to do now, lit so the eye lands on it.
    var isNext = false
    var size: CGFloat = TreeLayout.page.node

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: item.isHabit ? size * 0.32 : size / 2, style: .continuous)
        ZStack {
            shape.fill(isFull ? item.color : item.color.opacity(isNext ? 0.4 : 0.18))
            if !isFull, !item.isHabit {
                Circle().strokeBorder(.white.opacity(0.16), lineWidth: 2.5)
                Circle()
                    .inset(by: 1.25)
                    .trim(from: 0, to: isNext && item.fill == 0 ? 1 : item.fill)
                    .stroke(isNext && item.fill == 0 ? AnyShapeStyle(.white.opacity(0.75)) : AnyShapeStyle(item.color.glyphTone),
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            Image(systemName: isFull ? "checkmark" : item.symbol)
                .font(.system(size: size * (isFull ? 0.4 : 0.38), weight: .bold))
                .foregroundStyle(isFull || isNext ? .white : item.color.glyphTone)
                .symbolSwap(isFull)
        }
        .frame(width: size, height: size)
        .motion(AppMotion.settle, value: item.fill)
        .motion(AppMotion.snap, value: isFull)
        .accessibilityHidden(true)
    }

    private var isFull: Bool { item.isDone && !item.isHabit }
}
