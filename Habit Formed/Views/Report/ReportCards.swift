import SwiftUI

/// What every card has: whose it is and when, and how it came out.
struct ReportCard<Content: View>: View {
    var name: String
    var title: String
    var result: String
    var note: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(name.trimmed.isEmpty ? title : "\(name.trimmed), \(title)").font(.subheadline).foregroundStyle(.secondary)
                Text(result).font(.title2.bold())
            }
            content
            if !note.isEmpty { Text(note).font(.callout) }
            Text("Habit Formed").font(.caption2).foregroundStyle(.tertiary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.card)
    }
}

/// The card as it is sent: as wide as a phone, and wider when it is so tall that a
/// message would cut it.
struct CardSheet<Card: View>: View {
    @ViewBuilder var card: Card

    var body: some View {
        WideEnough { card.frame(width: 390) }.background(AppColors.card)
    }
}

private struct WideEnough: Layout {
    /// Messages shows four to five whole.
    static let tallest: CGFloat = 1.25

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let card = subviews.first?.sizeThatFits(.unspecified) else { return .zero }
        return CGSize(width: max(card.width, card.height / Self.tallest), height: card.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: .unspecified)
    }
}

struct DayCard: View {
    var report: DailyReport
    var options: ReportOptions

    var body: some View {
        let lines = report.health.lines(showing: options.metrics)
        ReportCard(name: report.name, title: report.date.formatted(.dateTime.weekday(.wide).month(.wide).day()), result: report.verdict, note: options.note) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(report.items) { item in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.isDone ? AnyShapeStyle(Color(hex: item.colorHex).glyphTone) : AnyShapeStyle(.tertiary))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.title).font(.body.weight(.medium))
                            if options.showNotes, let note = item.note { Text(note).font(.footnote).foregroundStyle(.secondary) }
                        }
                        Spacer(minLength: 8)
                        Text(facts(item)).font(.footnote).foregroundStyle(.secondary).monospacedDigit()
                    }
                }
            }
            if !lines.isEmpty {
                Divider()
                VStack(spacing: 6) {
                    ForEach(lines, id: \.self) { line in
                        LabeledContent(line.label, value: line.value).font(line.isPart ? .footnote : .subheadline).padding(.leading, line.isPart ? 12 : 0).monospacedDigit()
                    }
                }
            }
        }
    }

    private func facts(_ item: DailyReport.Item) -> String {
        let streak = options.showStreaks && item.streak > 1 ? "\(item.streak) \(item.streakUnit)" : nil
        return [item.detail, streak].compactMap(\.self).joined(separator: ", ")
    }
}

struct WeekCard: View {
    var recap: WeeklyRecap
    var note: String

    var body: some View {
        ReportCard(name: recap.name, title: recap.rangeText, result: recap.perfectDays == 1 ? "1 full day" : "\(recap.perfectDays) full days", note: note) {
            Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 9) {
                GridRow {
                    Text("\(recap.logged) of \(recap.expected) done").font(.footnote).foregroundStyle(.secondary)
                    ForEach(recap.days) { Text($0.date.formatted(.dateTime.weekday(.narrow))).font(.footnote).foregroundStyle(.secondary).frame(width: 18) }
                }
                ForEach(recap.rows) { row in
                    GridRow {
                        Text(row.title).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                        ForEach(row.days.indices, id: \.self) { i in
                            Circle().fill(row.days[i] == .done ? Color(hex: row.colorHex).glyphTone : AppColors.track).frame(width: 16, height: 16)
                        }
                    }
                }
            }
        }
    }
}

struct YearCard: View {
    var report: YearReport
    var note: String

    var body: some View {
        ReportCard(name: report.name, title: "\(report.year.formatted(.number.grouping(.never))) so far", result: report.perfectDays == 1 ? "1 full day" : "\(report.perfectDays) full days", note: note) {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(report.months.filter { $0.offset < report.days.count }) { month in
                    HStack(spacing: 2) {
                        Text(month.initial).font(.caption2).foregroundStyle(.secondary).frame(width: 14, alignment: .leading)
                        ForEach(0..<31, id: \.self) { i in
                            let day = i < month.length ? report.day(i, of: month) : nil
                            RoundedRectangle(cornerRadius: 2)
                                .fill(day.map { $0.expected == 0 ? AppColors.track : ConsistencyHeatMap.ramp($0.fraction) } ?? .clear)
                                .aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
            }
            VStack(spacing: 7) {
                ForEach(report.rows.filter { $0.logs > 0 }) { row in
                    LabeledContent(row.title, value: facts(row)).monospacedDigit()
                }
            }
            .font(.subheadline)
        }
    }

    /// A week that is not over has kept nothing yet, and 0% would say it went badly.
    private func facts(_ row: YearReport.Row) -> String {
        let logs = "\(row.logs) \(row.logs == 1 ? "log" : "logs")", rate = Int((row.rate * 100).rounded())
        return rate > 0 ? "\(logs), \(rate)%" : logs
    }
}
