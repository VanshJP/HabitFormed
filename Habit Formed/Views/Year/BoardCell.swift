import SwiftUI

/// One square of the board: its glyph and name over a fill that rises from
/// the bottom as it gets done, half strength on the way and its full color
/// once finished. A small tick on the edge marks where the fill would be
/// today if it went evenly, so a square under its tick is behind.
struct BoardCell: View {
    let item: BoardItem
    /// Squares in a row: the more there are, the less each one says.
    let columns: Int
    let today: Date

    @Environment(\.horizontalSizeClass) private var widthClass

    /// Room for a line about how it stands: few squares, or a wide screen.
    private var isRoomy: Bool { columns <= 3 || widthClass == .regular }
    private var radius: CGFloat { isRoomy ? AppLayout.tileRadius : AppLayout.wellRadius }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .background { shape.fill(item.color.opacity(0.14)) }
            .background { shape.fill(AppColors.wellFill) }
            .overlay { fill }
            .overlay { tick }
            .overlay { label.padding(isRoomy ? 12 : 5) }
            .clipShape(shape)
            .overlay { shape.strokeBorder(AppColors.cardStroke, lineWidth: 1) }
            .contentShape(shape)
            .motion(AppMotion.settle, value: item.fill)
            .motion(AppMotion.settle, value: item.isDone)
    }

    private var fill: some View {
        GeometryReader { proxy in
            Rectangle()
                .fill(item.color.opacity(item.isDone ? 1 : 0.5))
                .frame(height: proxy.size.height * item.fill)
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private var tick: some View {
        if let expected = item.expected {
            GeometryReader { proxy in
                Capsule()
                    .fill(.white.opacity(0.7))
                    .frame(width: isRoomy ? 9 : 6, height: 2)
                    .position(x: proxy.size.width - (isRoomy ? 4.5 : 3), y: proxy.size.height * (1 - expected))
            }
            .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var label: some View {
        if isRoomy {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    glyph(size: columns == 2 || widthClass == .regular ? 26 : 20)
                    Spacer()
                    if item.isDone { check }
                }
                Spacer(minLength: 0)
                Text(item.title)
                    .font(columns == 2 ? .headline : .footnote.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                if !item.isDone {
                    Text(item.status(today: today))
                        .font(columns == 2 ? .caption : .caption2)
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
            VStack(spacing: 4) {
                glyph(size: 17)
                Text(item.title)
                    .font(.system(size: 11, weight: .semibold))
                    .fontWidth(columns == 4 ? .standard : .condensed)
                    .foregroundStyle(.white.opacity(0.95))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func glyph(size: CGFloat) -> some View {
        Image(systemName: item.symbol)
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(item.isDone ? .white : item.color.glyphTone)
            .frame(height: size + 3)
    }

    private var check: some View {
        Image(systemName: "checkmark")
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
    }
}
