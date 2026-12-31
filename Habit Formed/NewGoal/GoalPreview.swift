import SwiftUI

/// What a goal will be at Home, while it is being typed.
struct GoalPreview: View {
    var draft: GoalDraft
    /// Nothing to show yet: it is still being said.
    var isBlank = false

    var body: some View {
        if !isBlank, let number = draft.plan?.number, draft.step == nil {
            // Only what they typed: a target supposed for them is not shown as theirs.
            if let aim = draft.aim {
                WheelFace(drums: Drums(aim, isTime: number.isTime), unit: 54)
                    .frame(height: 1.5 * 54)
                    .accessibilityElement()
                    .accessibilityLabel(number.text(aim))
            }
        } else {
            let group = isBlank ? nil : draft.group, key = group?.keys.first
            VStack(spacing: 12) {
                // For another goal it is only a key, under that one's name.
                if let group, draft.partOf == nil { GoalRow(row: group.row) {}.allowsHitTesting(false) }
                if group == nil || key != nil {
                    // Blank and down until there is something to do.
                    StepKey(words: (draft.partOf == nil ? key?.did : key?.title) ?? "", detail: draft.partOf == nil ? nil : key?.detail,
                            press: key == nil ? 1 : 0, lamp: 0, isPart: true)
                        .contentTransition(.opacity)
                        .motion(Motion.lift, value: key == nil)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityHidden(group == nil)
        }
    }
}
