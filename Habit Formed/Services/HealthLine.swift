import SwiftUI

/// On a goal's page, under a step Apple Health could check off: offers to let
/// it, or says that it does. Nothing for any other step.
struct HealthLine: View {
    var leg: Climb.Leg

    @AppStorage(Setting.healthIsOn) private var isOn = false
    @Environment(\.palette) private var palette

    var body: some View {
        if leg.health == nil || !HealthWatch.isAvailable {
            EmptyView()
        } else if isOn {
            // Health never says whether reading was allowed, so no promise.
            Text("Checks off when Apple Health sees it")
                .font(.face(.small))
                .foregroundStyle(palette.quiet)
                .frame(minHeight: Metrics.touch)
        } else {
            Button("Let Apple Health check this off") {
                Task { await HealthWatch.allow() }
            }
            .buttonStyle(.words)
        }
    }
}
