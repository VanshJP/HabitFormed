import SwiftUI

/// Changes one stretch of a trail: what it is, how often and how many times.
/// Used on a goal's page and on a plan not yet begun.
struct LegEditor: View {
    @Binding var leg: Climb.Leg
    var number: Climb.Number?
    var remove: (() -> Void)?

    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetPage(detents: [.height(470), .large]) {
            SheetField(label: "Step", text: $leg.title, prompt: "What you will do")
                .focused($isFocused)
                // Return closes the keyboard, it does not start a new line.
                .onChange(of: leg.title) {
                    guard leg.title.contains("\n") else { return }
                    leg.title = leg.title.replacingOccurrences(of: "\n", with: "")
                    isFocused = false
                }
            PerWeekPicker(perWeek: perWeek, allowsOnce: leg.gate == nil)
            if leg.gate != nil, let number {
                GateField(gate: $leg.gate, number: number)
            } else if !leg.isOnce {
                TimesStepper(times: $leg.times, perWeek: leg.perWeek, everyDays: leg.everyDays)
            }
            VStack(spacing: 4) {
                Button("Done") { dismiss() }.buttonStyle(.solid)
                    .disabled(leg.title.trimmed.isEmpty)
                if let remove {
                    Button("Remove this step") {
                        remove()
                        dismiss()
                    }
                    .buttonStyle(.words)
                }
            }
            .padding(.top, 4)
        }
        .onAppear { isFocused = leg.title.isEmpty }
    }

    /// Once is done one time. Going back to a pace starts at four weeks of it.
    private var perWeek: Binding<Int> {
        Binding {
            leg.perWeek
        } set: { new in
            if new == 0 {
                leg.times = 1
            } else if leg.isOnce {
                leg.times = new * 4
            }
            leg.perWeek = new
            leg.everyDays = 0
        }
    }
}
