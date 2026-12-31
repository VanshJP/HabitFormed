import SwiftUI

/// The one thing the app cannot work out: where the number is now.
struct GoalStart: View {
    var title: String
    var number: Climb.Number
    /// What Apple Health has it at.
    var known: Double?
    /// It is somewhere already, and only they know where.
    var isUnknown: Bool
    var back: () -> Void
    var use: (Double) -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 3) {
            Button(action: back) { Text(title).font(.face(.small)).foregroundStyle(palette.quiet) }
                .buttonStyle(.plain)
                .accessibilityHint("Changes the goal")
            Text(number.question).font(.face(.title)).accessibilityAddTraits(.isHeader)
            TypedNumber(number: number, start: known ?? (isUnknown ? 0 : number.start), button: "Start", takesStart: known != nil || !isUnknown, isFromHealth: known != nil, use: use)
            Spacer(minLength: 0)
        }
        .multilineTextAlignment(.center)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .padding(.horizontal, Metrics.margin)
        .padding(.top, 44)
        .frame(maxWidth: Metrics.column)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
