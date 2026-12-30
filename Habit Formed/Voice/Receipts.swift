import Foundation

/// The last few sentences, kept so an undo still works after the app is gone.
enum Receipts {
    private static let key = "voice.receipts"

    static var all: [Receipt] {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode([Receipt].self, from: $0) } ?? []
    }

    static func find(_ id: UUID) -> Receipt? { all.first { $0.id == id } }

    static func save(_ receipt: Receipt) {
        var kept = all
        if let i = kept.firstIndex(where: { $0.id == receipt.id }) { kept[i] = receipt } else { kept.append(receipt) }
        UserDefaults.standard.set(try? JSONEncoder().encode(Array(kept.suffix(20))), forKey: key)
    }

    /// A step taken back by hand is no longer its sentence's to undo.
    static func forget(_ step: Receipt.Taken) {
        guard var receipt = all.last(where: { $0.changes.contains { $0.holds(step) } }),
              let i = receipt.changes.firstIndex(where: { $0.holds(step) }) else { return }
        receipt.changes[i].steps.removeAll { $0.isSame(step) }
        if receipt.changes[i].steps.isEmpty { receipt.changes[i].isUndone = true }
        save(receipt)
    }

    /// The goal whose number was just written, which "no, 185" means.
    static var lastNumber: UUID? {
        all.last { !$0.isUndone && $0.at.timeIntervalSinceNow > -600 }?.changes.last { $0.written != nil && !$0.isUndone }?.goalID
    }
}
