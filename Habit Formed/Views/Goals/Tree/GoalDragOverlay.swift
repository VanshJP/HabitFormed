import SwiftUI

/// What is in hand, over the page: the goal under the finger and the branch
/// it would hang from, stretching as it goes.
struct GoalDragOverlay: View {
    let drag: GoalDrag

    var body: some View {
        if let held = drag.held {
            let card = CGPoint(x: drag.finger.x, y: drag.finger.y - 52)
            ZStack(alignment: .topLeading) {
                if let root = drag.root {
                    ReachShape(from: root, to: CGPoint(x: card.x - 70, y: card.y))
                        .stroke(held.color.glyphTone, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [5, 7]))
                        .transition(.opacity)
                }
                HeldGoal(held: held, isLanding: drag.place != nil)
                    .position(card)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// The thing in hand: its glyph and name on a solid plate.
private struct HeldGoal: View {
    let held: GoalDrag.Held
    let isLanding: Bool
    @State private var isUp = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: held.symbol)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(held.color.glyphTone)
            Text(held.title)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
        .frame(maxWidth: 260)
        .fixedSize()
        .background(Capsule().fill(AppColors.liftedPlate))
        .overlay { Capsule().strokeBorder(isLanding ? held.color.glyphTone : .white.opacity(0.25), lineWidth: 1.5) }
        .shadow(color: .black.opacity(0.4), radius: 18, y: 10)
        .scaleEffect(isUp ? 1.04 : 0.9)
        .onAppear { withMotion(AppMotion.snap) { isUp = true } }
    }
}

/// A branch reaching from a goal to the finger.
private struct ReachShape: Shape {
    var from: CGPoint
    var to: CGPoint

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: from)
        path.addCurve(to: to, control1: CGPoint(x: from.x, y: from.y + (to.y - from.y) * 0.8), control2: CGPoint(x: from.x + (to.x - from.x) * 0.2, y: to.y))
        return path
    }
}

/// Where a row would take what is in hand: a wash over it to go under, or a
/// line in the gap beside it.
struct LandingMark: View {
    let mark: GoalDrag.Mark?
    let color: Color
    let depth: Int

    var body: some View {
        switch mark {
        case .under:
            RoundedRectangle(cornerRadius: depth == 0 ? AppLayout.cardRadius : AppLayout.wellRadius, style: .continuous)
                .fill(color.opacity(0.22))
                .strokeBorder(color.glyphTone.opacity(0.8), lineWidth: 1.5)
                .padding(.leading, depth == 0 ? 0 : TreeLayout.page.center(depth) - TreeLayout.page.node / 2 - 6)
        case .before: line(.top)
        case .after: line(.bottom)
        case nil: EmptyView()
        }
    }

    private func line(_ edge: VerticalEdge) -> some View {
        HStack(spacing: 0) {
            Circle().strokeBorder(color.glyphTone, lineWidth: 2.5).frame(width: 10, height: 10)
            Capsule().fill(color.glyphTone).frame(height: 2.5)
        }
        .padding(.leading, depth == 0 ? 4 : TreeLayout.page.center(depth) - 5)
        .frame(maxHeight: .infinity, alignment: edge == .top ? .top : .bottom)
        .offset(y: edge == .top ? -5 : 5)
    }
}
