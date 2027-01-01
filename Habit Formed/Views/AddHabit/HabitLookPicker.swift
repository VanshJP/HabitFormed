import SwiftUI

/// A habit's colour and icon.
struct HabitLookPicker: View {
    @Binding var draft: HabitDraft

    private static let symbols = [
        "book.fill", "figure.run", "drop.fill", "leaf.fill", "moon.fill", "sun.max.fill",
        "brain.head.profile", "dumbbell.fill", "heart.fill", "music.note", "pianokeys", "pencil",
        "fork.knife", "bed.double.fill", "figure.walk", "timer", "flame.fill", "bolt.fill",
        "star.fill", "trophy.fill", "bicycle", "figure.yoga", "pills.fill", "cup.and.saucer.fill",
        "paintbrush.fill", "camera.fill", "gamecontroller.fill", "laptopcomputer", "figure.hiking", "figure.stand",
        "figure.stairs", "phone.fill", "graduationcap.fill", "dollarsign.circle.fill", "house.fill", "pawprint.fill",
        "guitars.fill", "globe", "mouth.fill", "hand.raised.fill", "nosign", "circle.hexagongrid",
    ]

    var body: some View {
        let symbols = Self.symbols.contains(draft.symbol) ? Self.symbols : [draft.symbol] + Self.symbols
        Form {
            Section("Color") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 8) {
                    ForEach(AppColors.tilePalette, id: \.hexString) { color in
                        choice(color.hexString == draft.colorHex, "Color \(color.hexString)") { draft.colorHex = color.hexString } label: {
                            Circle().fill(color).frame(width: 32, height: 32)
                        }
                    }
                }
            }
            Section("Icon") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 8) {
                    ForEach(symbols, id: \.self) { symbol in
                        choice(symbol == draft.symbol, symbol.replacing(".fill", with: "").replacing(".", with: " ")) { draft.symbol = symbol } label: {
                            Image(systemName: symbol).font(.title3).foregroundStyle(symbol == draft.symbol ? Color(hex: draft.colorHex).glyphTone : .secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Icon and color")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func choice(_ isOn: Bool, _ name: String, pick: @escaping () -> Void, @ViewBuilder label: () -> some View) -> some View {
        let face = label()
        return Button { Haptics.selection(); pick() } label: {
            face
                .frame(width: AppLayout.minHitTarget, height: AppLayout.minHitTarget)
                .overlay { if isOn { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.tint, lineWidth: 2) } }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
