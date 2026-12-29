import SwiftUI

/// A year's squares, laid out by `BoardShape`: two by two for a couple of
/// goals up to a five by five bingo card, with the next empty place as a
/// plus. Dims everything but `lit` when a month is picked.
struct BoardGrid: View {
    let items: [BoardItem]
    let today: Date
    /// The squares to keep bright, or nil for all of them.
    var lit: Set<UUID>?
    /// The square that would finish a line on a full card.
    var nearID: UUID?
    /// The squares with a ring round them, when the board is a picker.
    var picked: Set<UUID>?
    var onAdd: (() -> Void)?
    let onTap: (BoardItem) -> Void

    var body: some View {
        let shape = BoardShape(count: items.count)
        let gap: CGFloat = shape.columns <= 3 ? 10 : 6
        let next = onAdd == nil ? nil : shape.nextPlace

        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: gap), count: shape.columns), spacing: gap) {
            ForEach(shape.places.indices, id: \.self) { place in
                if let index = shape.places[place] {
                    square(items[index], columns: shape.columns)
                } else {
                    blank(isNext: place == next, isFree: shape.columns == 5 && place == BoardShape.middle && items.count > 20, columns: shape.columns)
                }
            }
        }
        // A board is a picture of the year: its squares keep their size, and
        // VoiceOver reads each in full.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func square(_ item: BoardItem, columns: Int) -> some View {
        let isDim = lit.map { !$0.contains(item.id) } ?? false
        let isPicked = picked?.contains(item.id) ?? false
        return Button { onTap(item) } label: {
            BoardCell(item: item, columns: columns, today: today)
                .overlay {
                    if isPicked || item.id == nearID {
                        RoundedRectangle(cornerRadius: columns <= 3 ? AppLayout.tileRadius : AppLayout.wellRadius, style: .continuous)
                            .strokeBorder(.white.opacity(isPicked ? 1 : 0.6), style: StrokeStyle(lineWidth: isPicked ? 2.5 : 1.5, dash: isPicked ? [] : [4, 4]))
                    }
                }
        }
        .buttonStyle(GlassPressStyle())
        .opacity(isDim ? 0.3 : 1)
        .motion(AppMotion.settle, value: isDim)
        .motion(AppMotion.snap, value: isPicked)
        .accessibilityLabel(item.spoken(today: today))
        .accessibilityAddTraits(isPicked ? [.isButton, .isSelected] : .isButton)
    }

    @ViewBuilder
    private func blank(isNext: Bool, isFree: Bool, columns: Int) -> some View {
        let shape = RoundedRectangle(cornerRadius: columns <= 3 ? AppLayout.tileRadius : AppLayout.wellRadius, style: .continuous)
        if isNext, let onAdd {
            Button(action: onAdd) {
                Color.clear.aspectRatio(1, contentMode: .fit)
                    .overlay {
                        Image(systemName: "plus")
                            .font(columns <= 3 ? .title2.weight(.semibold) : .body.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .overlay { shape.strokeBorder(.white.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [5, 5])) }
                    .contentShape(shape)
            }
            .buttonStyle(GlassPressStyle())
            .accessibilityLabel("Add a goal or habit")
        } else {
            Color.clear.aspectRatio(1, contentMode: .fit)
                .background { shape.fill(AppColors.surfaceLift) }
                .overlay {
                    if isFree {
                        Image(systemName: "star.fill")
                            .font(.body)
                            .foregroundStyle(.white.opacity(0.35))
                    }
                }
                .accessibilityHidden(true)
        }
    }
}
