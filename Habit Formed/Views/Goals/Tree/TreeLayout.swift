import SwiftUI

/// Where a tree's lines run, measured from its leading edge: on the page,
/// where the first one drops from the glyph on the goal's card, and smaller
/// on the card you send.
nonisolated struct TreeLayout: Sendable {
    let node: CGFloat
    let indent: CGFloat
    /// The first trunk.
    let lead: CGFloat
    /// How round a branch turns off its trunk.
    let bend: CGFloat
    let lineWidth: CGFloat

    static let page = TreeLayout(node: 34, indent: 32, lead: 26, bend: 12, lineWidth: 2)
    static let card = TreeLayout(node: 22, indent: 25, lead: 11, bend: 8, lineWidth: 1.5)

    /// The line everything at `depth` hangs from.
    func trunk(_ depth: Int) -> CGFloat { lead + CGFloat(depth - 1) * indent }
    /// The middle of a circle at `depth`.
    func center(_ depth: Int) -> CGFloat { trunk(depth + 1) }
}

/// One row's piece of the tree: the trunks passing by, the branch that turns
/// off to its circle, and the start of the trunk its own steps hang from.
nonisolated struct BranchShape: Shape {
    let row: GoalTree.Row
    let layout: TreeLayout

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard row.depth > 0 else { return path }
        for (level, runsOn) in row.trunks.enumerated() where runsOn {
            let x = layout.trunk(level + 1)
            path.move(to: CGPoint(x: x, y: rect.minY))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
        }
        if !row.isLast {
            let x = layout.trunk(row.depth)
            path.move(to: CGPoint(x: x, y: rect.midY - layout.bend))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
        }
        if row.isOpen {
            let x = layout.center(row.depth)
            path.move(to: CGPoint(x: x, y: rect.midY + layout.node / 2))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
        }
        return path
    }
}

/// The turn from the trunk to a row's circle, drawn apart so it can wear the
/// tree's color once that step is done.
nonisolated struct ElbowShape: Shape {
    let depth: Int
    let layout: TreeLayout

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard depth > 0 else { return path }
        let x = layout.trunk(depth)
        path.move(to: CGPoint(x: x, y: rect.minY))
        path.addLine(to: CGPoint(x: x, y: rect.midY - layout.bend))
        path.addQuadCurve(to: CGPoint(x: x + layout.bend, y: rect.midY), control: CGPoint(x: x, y: rect.midY))
        path.addLine(to: CGPoint(x: layout.center(depth) - layout.node / 2, y: rect.midY))
        return path
    }
}

/// Both pieces behind a row.
struct Branches: View {
    let row: GoalTree.Row
    let isDone: Bool
    /// A done step's branch.
    let color: Color
    var rest: Color = .white.opacity(0.2)
    var layout: TreeLayout = .page

    var body: some View {
        let style = StrokeStyle(lineWidth: layout.lineWidth, lineCap: .butt, lineJoin: .round)
        ZStack {
            BranchShape(row: row, layout: layout).stroke(rest, style: style)
            ElbowShape(depth: row.depth, layout: layout).stroke(isDone ? color : rest, style: style)
        }
        .accessibilityHidden(true)
    }
}
