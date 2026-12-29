import SwiftUI

/// The year's board as a card: whose it is, every square filled as far as it
/// has got, and one line of how many are done. Painted fills only and nothing
/// under 11pt, so it reads in a message thread.
struct BoardCardView: View {
    let report: YearReport
    let options: ReportOptions

    private var palette: ReportPalette { ReportPalette(options: options) }

    var body: some View {
        let items = report.board
        let shape = BoardShape(count: items.count)
        let done = items.filter(\.isDone).count
        VStack(alignment: .leading, spacing: 18) {
            ReportCardHeader(title: report.name.isEmpty ? "My \(String(report.year))" : report.name, subtitle: subtitle, palette: palette) {
                Text("\(done)/\(items.count)")
                    .font(.system(size: 34, weight: .bold, design: options.font.numerals).monospacedDigit())
                    .foregroundStyle(palette.ink)
            }
            .reportRegion(.header)

            grid(items, shape: shape)
                .reportRegion(.habits)

            if !options.trimmedNote.isEmpty {
                ReportNote(text: options.trimmedNote, palette: palette).reportRegion(.note)
            }
        }
        .reportCardFrame(options: options, palette: palette)
        .reportInk(palette)
    }

    /// The year, and the day it was sent once it is under way.
    private var subtitle: String {
        guard report.end <= Date() else { return "The plan for \(String(report.year))" }
        return "\(String(report.year)), \(report.end.formatted(.dateTime.month(.wide).day()))"
    }

    private func grid(_ items: [BoardItem], shape: BoardShape) -> some View {
        let gap: CGFloat = shape.columns <= 3 ? 8 : 5
        let side = (YearReportCardView.contentWidth - gap * CGFloat(shape.columns - 1)) / CGFloat(shape.columns)
        // Empty rows say nothing on a card.
        let rows = (items.count + (shape.columns == 5 && items.count > BoardShape.middle && items.count < 25 ? 1 : 0) + shape.columns - 1) / shape.columns
        return VStack(spacing: gap) {
            ForEach(0..<max(rows, 1), id: \.self) { row in
                HStack(spacing: gap) {
                    ForEach(0..<shape.columns, id: \.self) { column in
                        let place = row * shape.columns + column
                        square(shape.places.indices.contains(place) ? shape.places[place].map { items[$0] } : nil,
                               isFree: shape.columns == 5 && place == BoardShape.middle && items.count > 20, side: side, columns: shape.columns)
                    }
                }
            }
        }
    }

    private func square(_ item: BoardItem?, isFree: Bool, side: CGFloat, columns: Int) -> some View {
        let shape = RoundedRectangle(cornerRadius: columns <= 3 ? 14 : 10, style: .continuous)
        return ZStack(alignment: .bottom) {
            shape.fill(palette.well)
            if let item {
                Rectangle().fill(item.color.opacity(0.16))
                Rectangle()
                    .fill(item.color.opacity(item.isDone ? 1 : 0.5))
                    .frame(height: side * item.fill)
                // A long name keeps all its words and gives up its glyph.
                ViewThatFits(in: .vertical) {
                    VStack(spacing: columns <= 3 ? 8 : 2) {
                        Image(systemName: item.symbol)
                            .font(.system(size: columns <= 3 ? 26 : columns == 4 ? 17 : 14, weight: .semibold))
                        name(item.title, columns: columns)
                    }
                    name(item.title, columns: columns)
                }
                .foregroundStyle(item.isDone ? Color.white : palette.ink)
                .padding(.horizontal, columns <= 3 ? 6 : 3)
                .padding(.vertical, 2)
                .frame(width: side, height: side)
            } else if isFree {
                Image(systemName: "star.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(palette.secondary)
                    .frame(width: side, height: side)
            }
        }
        .frame(width: side, height: side)
        .clipShape(shape)
    }

    /// A square's words, in the narrower cut of the face where five share a
    /// row, so they stay at a size a message thread can read.
    private func name(_ title: String, columns: Int) -> some View {
        Text(title)
            .font(.system(size: columns >= 5 ? 11 : columns == 4 ? 12 : columns == 3 ? 14 : 17, weight: .semibold))
            .fontWidth(columns >= 5 ? .condensed : .standard)
            .multilineTextAlignment(.center)
            .lineLimit(4)
            .allowsTightening(true)
    }
}
