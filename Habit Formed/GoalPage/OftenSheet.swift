import SwiftUI

/// How often something is done.
struct OftenSheet: View {
    var goal: Goal

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetPage(detents: [.height(184)]) {
            PerWeekPicker(perWeek: Binding { goal.trail.first?.perWeek ?? 1 } set: { goal.trail.first?.perWeek = $0 }, allowsOnce: false)
            Button("Done") { dismiss() }.buttonStyle(.solid)
        }
    }
}
