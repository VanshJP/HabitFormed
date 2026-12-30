import SwiftUI

/// The one thing the app cannot work out: where the number is now.
struct GoalStart: View {
    var draft: GoalDraft
    var number: Climb.Number

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 3) {
            Text(draft.trimmed).font(.face(.small)).foregroundStyle(palette.quiet)
            Text(number.question).font(.face(.title)).accessibilityAddTraits(.isHeader)
            TypedNumber(number: number, start: draft.start ?? 0, button: "Next") { value in
                withMotion(Motion.quick) { draft.begin(at: value) }
            }
            Spacer(minLength: 0)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Metrics.margin)
        .padding(.top, 44)
        .frame(maxWidth: Metrics.column)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
