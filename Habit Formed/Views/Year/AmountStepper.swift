import SwiftUI

/// A number to set before the slide: tap a step either way, or the number
/// itself to type it.
struct AmountStepper: View {
    @Binding var value: Double
    let step: Double
    let unit: String

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            nudge("minus", by: -step)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                TextField("", value: $value, format: .number.precision(.fractionLength(0...2)))
                    .keyboardType(.decimalPad)
                    .focused($isFocused)
                    .multilineTextAlignment(.center)
                    .font(.ringNumeral)
                    .foregroundStyle(.white)
                    .fixedSize()
                    .accessibilityLabel("Amount")
                if !unit.isEmpty {
                    Text(unit).font(.headline).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
            .onTapGesture { isFocused = true }
            nudge("plus", by: step)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isFocused = false }
            }
        }
    }

    private func nudge(_ symbol: String, by amount: Double) -> some View {
        Button {
            Haptics.selection()
            isFocused = false
            // On the step's own grid, so 18.4 less 0.1 is 18.3.
            value = max(((value + amount) / step).rounded() * step, 0)
        } label: {
            Image(systemName: symbol)
                .font(.body.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: AppLayout.minHitTarget, height: AppLayout.minHitTarget)
                .plateChrome(in: Circle())
        }
        .buttonStyle(GlassPressStyle())
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(symbol == "plus" ? "More" : "Less")
    }
}
