import SwiftUI

/// The way up to a goal: the year from left to right, rising to the day it is
/// for. Color runs as far up as the goal has got, a tick marks today, and each
/// dated step waits at its day.
struct GoalClimb: View {
    let item: GoalItem
    /// Dated steps, soonest first.
    let steps: [GoalItem]
    let nextID: UUID?
    let until: Date
    let today: Date

    static let height: CGFloat = 58

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { proxy in
                let size = proxy.size
                ZStack {
                    ClimbShape(isArea: true)
                        .fill(LinearGradient(colors: [.white.opacity(0.05), .white.opacity(0)], startPoint: .top, endPoint: .bottom))
                    ClimbShape().stroke(.white.opacity(0.2), style: Self.line)
                    ClimbShape(to: item.fill, isArea: true)
                        .fill(LinearGradient(colors: [item.color.opacity(0.45), item.color.opacity(0.04)], startPoint: .top, endPoint: .bottom))
                    ClimbShape(to: item.fill).stroke(item.color.glyphTone, style: Self.line)
                    if let now = share(of: today), now > 0, now < 1 {
                        Capsule()
                            .fill(.white)
                            .frame(width: 2.5, height: 14)
                            .position(ClimbShape.point(now, in: size))
                    }
                    ForEach(steps) { step in
                        if let day = step.date, let x = share(of: day) {
                            ClimbDot(item: step, isNext: step.id == nextID)
                                .position(ClimbShape.point(x, in: size))
                        }
                    }
                    Image(systemName: "flag.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(item.isDone ? item.color.glyphTone : .white.opacity(0.7))
                        .position(x: size.width - 4, y: 0)
                }
            }
            .frame(height: Self.height)
            .motion(AppMotion.reveal, value: item.fill)
            HStack {
                Text(item.from.formatted(.dateTime.month(.abbreviated).day()))
                Spacer()
                Text(last.formatted(.dateTime.month(.abbreviated).day()))
            }
            .font(.caption.weight(.medium).monospacedDigit())
            .foregroundStyle(.secondary)
        }
        .accessibilityHidden(true)
    }

    private static let line = StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)

    /// The last day that counts: a year's end is written as December 31.
    private var last: Date { item.date ?? until.previousDayStart }

    private func share(of day: Date) -> Double? {
        let span = until.timeIntervalSince(item.from)
        guard span > 0 else { return nil }
        return min(max(day.timeIntervalSince(item.from) / span, 0), 1)
    }
}

/// A step on the climb.
private struct ClimbDot: View {
    let item: GoalItem
    let isNext: Bool

    var body: some View {
        Circle()
            .fill(item.isDone ? item.color.glyphTone : isNext ? .white : AppColors.liftedPlate)
            .overlay {
                Circle().strokeBorder(item.isDone || isNext ? .clear : .white.opacity(0.55), lineWidth: 2)
            }
            .frame(width: 12, height: 12)
    }
}

/// A rise that starts gently and steepens, drawn as far as `to`.
nonisolated struct ClimbShape: Shape {
    var to: Double = 1
    /// Closed down to the floor, for the wash under the line.
    var isArea = false

    var animatableData: Double {
        get { to }
        set { to = newValue }
    }

    static func point(_ x: Double, in size: CGSize) -> CGPoint {
        // The flag's end and the floor both keep clear of the edges.
        let rise = 0.18 * x + 0.82 * x * x
        return CGPoint(x: size.width * x, y: size.height * (1 - rise))
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard to > 0 else { return path }
        let count = max(Int(48 * to), 2)
        path.move(to: Self.point(0, in: rect.size))
        for step in 1...count {
            path.addLine(to: Self.point(to * Double(step) / Double(count), in: rect.size))
        }
        if isArea {
            path.addLine(to: CGPoint(x: rect.width * to, y: rect.height))
            path.closeSubpath()
        }
        return path
    }
}
