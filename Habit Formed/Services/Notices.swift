import SwiftUI

/// What was just done, with the way to take it back. One at a time, whoever wrote
/// it: a slide, a sentence or a goal.
struct Notice: Identifiable, Equatable {
    let id = UUID()
    var message: String
    var icon = "checkmark.circle.fill"
    var tint = AppColors.success
    /// The habit it is about, so that undoing it by hand takes this away too.
    var habitID: UUID?
    /// Seconds it stays.
    var stays = 5.0
    var undo: (() -> Void)?

    static func == (one: Notice, other: Notice) -> Bool { one.id == other.id && one.message == other.message }
}

@Observable
final class Notices {
    private(set) var current: Notice?

    func show(_ notice: Notice) { withMotion(AppMotion.settle) { current = notice } }

    func say(_ message: String, icon: String = "info.circle.fill") {
        show(Notice(message: message, icon: icon, tint: .secondary, stays: 3))
    }

    /// What a sentence or a press wrote, with its Undo.
    func tell(_ receipt: Receipt) {
        Haptics.success()
        SoundEffects.logChime()
        show(Notice(message: receipt.words, habitID: receipt.changes.count == 1 ? receipt.changes[0].goalID : nil, stays: 7) { Logbook.undo(receipt.id) })
    }

    func clear(_ id: UUID? = nil) {
        guard id == nil || current?.id == id else { return }
        withMotion(AppMotion.settle) { current = nil }
    }

    func clear(habit: UUID) { if current?.habitID == habit { clear() } }

    func undo() {
        guard let notice = current else { return }
        clear()
        Haptics.undo()
        notice.undo?()
    }
}
