import SwiftUI

/// The card at its drawn size, 360 by 450. Drawn by `ImageRenderer` too, so
/// nothing on it moves or blurs.
struct CardView: View {
    var card: Card
    var scheme: ColorScheme

    static let size = CGSize(width: 360, height: 450)
    static let margin: CGFloat = 26

    var body: some View {
        let palette = Palette.of(scheme)
        ZStack {
            palette.panel
            if card.goal == nil { YearCard(card: card) } else { GoalCard(card: card) }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
        .foregroundStyle(palette.ink)
        .environment(\.palette, palette)
        .environment(\.colorScheme, scheme)
        .environment(\.dynamicTypeSize, .large)
        .environment(\.layoutDirection, .leftToRight)
        // One element, read whole, with nothing under it.
        .accessibilityRepresentation { Text(card.spoken) }
    }
}

/// Every goal together: the days of the year, and what was done this week.
private struct YearCard: View {
    var card: Card
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(card.title).font(.faceFixed(25, .semibold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
            YearDots(year: card.year).padding(.horizontal, -3).padding(.top, 14)
            Spacer(minLength: 12)
            if !card.week.isEmpty {
                Text("This week").font(.faceFixed(14, .medium)).foregroundStyle(palette.quiet).padding(.bottom, 4)
                ForEach(card.shownWeek) { line in
                    Text("\(line.title)\(Text(line.count).foregroundStyle(palette.quiet))")
                        .font(.faceFixed(16, .medium))
                        .lineLimit(1)
                        .frame(height: 22)
                }
                if card.moreLines > 0 {
                    Text("and \(card.moreLines) more").font(.faceFixed(16, .medium)).foregroundStyle(palette.quiet).frame(height: 22)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, CardView.margin)
        .padding(.top, 24)
        .padding(.bottom, 22)
    }
}

/// One goal: the instrument it is on, and its own days.
private struct GoalCard: View {
    var card: Card
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            Text(card.title)
                .font(.faceFixed(27, .semibold))
                .lineLimit(3)
                .minimumScaleFactor(0.6)
                .multilineTextAlignment(.center)
            if let step = card.step {
                Text(step).font(.faceFixed(15, .medium)).foregroundStyle(palette.quiet).lineLimit(1).padding(.top, 3)
            }
            if let dial = card.dial {
                Spacer(minLength: 0)
                InstrumentFace(instrument: dial.instrument, unit: 72).frame(height: 158)
                Text(dial.caption).font(.faceFixed(15, .medium)).foregroundStyle(palette.quiet)
            }
            Spacer(minLength: 14)
            YearDots(year: card.year, columns: card.dial == nil ? 25 : 37, isLit: card.isReached)
            Spacer(minLength: 12)
            if let standing = card.standing {
                Text(standing).font(.faceFixed(15, .medium)).lineLimit(1).minimumScaleFactor(0.7)
            }
        }
        .padding(.horizontal, CardView.margin)
        .padding(.top, 26)
        .padding(.bottom, 22)
    }
}
