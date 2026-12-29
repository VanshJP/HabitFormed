import SwiftUI

/// The year's goals as a card: whose they are, how many are done, and each
/// tree with how far it has got. Painted fills only and nothing under 11pt,
/// so it reads in a message thread.
struct GoalsCardView: View {
    let report: YearReport
    let plan: YearPlan
    let options: ReportOptions

    /// Lines before the card would outgrow what a message thread shows whole.
    private static let maxRows = 11
    /// Trees tall enough to give the climb a place.
    private static let maxClimbs = 2

    private var palette: ReportPalette { ReportPalette(options: options) }

    var body: some View {
        let all = rows
        let left = all.count - Self.maxRows
        let rows = left > 0 ? Array(all.prefix(Self.maxRows - 1)) : all
        let roots = plan.tree.roots
        let goals = plan.items.filter { !$0.isHabit }
        VStack(alignment: .leading, spacing: 20) {
            ReportCardHeader(title: report.name.isEmpty ? "Goals" : report.name, subtitle: subtitle, palette: palette) {
                if !isPlan {
                    Text("\(goals.count(where: \.isDone))/\(goals.count)")
                        .font(.system(size: 34, weight: .bold, design: options.font.numerals).monospacedDigit())
                        .foregroundStyle(palette.ink)
                }
            }
            .reportRegion(.header)

            VStack(alignment: .leading, spacing: 0) {
                ForEach(rows) { row in
                    if let item = plan[row.item] {
                        if row.depth == 0 {
                            root(item, showsClimb: roots.count <= Self.maxClimbs && rows.count <= 9)
                                .padding(.top, row.id == rows.first?.id ? 0 : 16)
                        } else {
                            step(item, row: row)
                        }
                    }
                }
                if left > 0 {
                    Text("\(left + 1) more")
                        .font(.system(size: 14, weight: .semibold, design: options.font.design))
                        .foregroundStyle(palette.secondary)
                        .padding(.leading, TreeLayout.card.node + 8)
                        .padding(.top, 16)
                }
            }
            .reportRegion(.habits)

            if !options.trimmedNote.isEmpty {
                ReportNote(text: options.trimmedNote, palette: palette).reportRegion(.note)
            }
        }
        .reportCardFrame(options: options, palette: palette)
        .reportInk(palette)
    }

    /// The whole tree when it fits, then less of its depth, then the goals
    /// alone, however many there are.
    private var rows: [GoalTree.Row] {
        let all = plan.tree.rows()
        if all.count <= Self.maxRows { return all }
        let folded = Set(all.filter { $0.depth == 1 }.map(\.item))
        let first = plan.tree.rows(folded: folded)
        if first.count <= Self.maxRows { return first }
        return plan.tree.rows(folded: Set(plan.tree.roots))
    }

    /// Sent before its year has begun, so there is nothing to count yet.
    private var isPlan: Bool { report.end > Date() }

    /// The year, and the day it was sent once it is under way.
    private var subtitle: String {
        guard !isPlan else { return "The plan for \(String(report.year))" }
        return "\(String(report.year)), \(report.end.formatted(.dateTime.month(.wide).day()))"
    }

    // MARK: - Rows

    private func root(_ item: GoalItem, showsClimb: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : item.symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(palette.habitTint(item.colorHex))
                    .frame(width: TreeLayout.card.node)
                Text(item.title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(palette.ink)
                    .lineLimit(2)
                Spacer(minLength: 8)
                if let line = amount(item) {
                    Text(line)
                        .font(.system(size: 14, weight: .semibold, design: options.font.numerals).monospacedDigit())
                        .foregroundStyle(palette.secondary)
                        .lineLimit(1)
                }
            }
            if showsClimb { climb(item) }
        }
        .padding(.bottom, plan.tree.children(of: item.id).isEmpty ? 0 : 4)
    }

    private func climb(_ item: GoalItem) -> some View {
        let tint = palette.habitTint(item.colorHex)
        let line = StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
        return ZStack {
            ClimbShape(to: item.fill, isArea: true).fill(tint.opacity(0.2))
            ClimbShape().stroke(palette.rule, style: line)
            ClimbShape(to: item.fill).stroke(tint, style: line)
        }
        .frame(height: 44)
        .padding(.vertical, 4)
    }

    private func step(_ item: GoalItem, row: GoalTree.Row) -> some View {
        let tint = palette.habitTint(item.colorHex)
        return HStack(spacing: 8) {
            node(item, tint: tint)
            Text(item.title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(item.isDone && !item.isHabit ? palette.secondary : palette.ink)
                .lineLimit(1)
            Spacer(minLength: 8)
            if let line = amount(item) {
                Text(line)
                    .font(.system(size: 13, weight: .medium, design: options.font.numerals).monospacedDigit())
                    .foregroundStyle(palette.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.leading, TreeLayout.card.center(row.depth) - TreeLayout.card.node / 2)
        .frame(height: 31)
        .background { Branches(row: row, isDone: item.isDone, color: tint, rest: palette.rule, layout: .card) }
    }

    private func node(_ item: GoalItem, tint: Color) -> some View {
        let size = TreeLayout.card.node
        let shape = RoundedRectangle(cornerRadius: item.isHabit ? size * 0.32 : size / 2, style: .continuous)
        let isFull = item.isDone && !item.isHabit
        return ZStack {
            shape.fill(isFull ? Color(hex: item.colorHex) : tint.opacity(0.2))
            if !isFull, !item.isHabit, item.fill > 0 {
                Circle().inset(by: 1).trim(from: 0, to: item.fill)
                    .stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            Image(systemName: isFull ? "checkmark" : item.symbol)
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(isFull ? .white : tint)
        }
        .frame(width: size, height: size)
    }

    /// The number a line ends with: the day of something done once, how far
    /// anything else has got. A check has already said done.
    private func amount(_ item: GoalItem) -> String? {
        if item.isHabit { return item.current > 0 ? "\(Int(item.current)) \(GoalMath.noun(item.unit, for: item.current))" : nil }
        if item.kind == .once {
            if let date = item.date { return date.formatted(.dateTime.month(.abbreviated).day()) }
            return item.stepCount > 0 ? "\(item.stepsDone)/\(item.stepCount)" : nil
        }
        return item.fill > 0 && !item.isDone ? item.fill.formatted(.percent.precision(.fractionLength(0))) : nil
    }
}
