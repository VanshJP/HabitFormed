import SwiftUI

/// The number that ends a gated leg.
struct GateField: View {
    @Binding var gate: Double?
    var number: Climb.Number

    @State private var text = ""

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(number.isMoney ? "Until \(number.unit)" : "Until")
            TextField("", text: $text)
                .onAppear { text = typed }
                // As it goes in, so Done never leaves the last of it behind.
                // Clearing the field keeps the number, so the leg stays gated.
                .onChange(of: text) { if text != typed, let new = number.value(typed: text) { gate = new } }
                .accessibilityLabel("Number")
                .keyboardType(number.isTime ? .numbersAndPunctuation : .decimalPad)
                .fixedSize()
                .underline(pattern: .dot)
            if !number.isMoney, !number.isTime { Text(number.unit) }
        }
        .font(.face(.step))
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
    }

    private var typed: String { number.typed(gate ?? number.target) }
}
