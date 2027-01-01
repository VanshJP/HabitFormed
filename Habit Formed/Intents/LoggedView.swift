import AppIntents
import SwiftUI

struct LoggedView: View {
    var receipt: Receipt?

    var body: some View {
        if let receipt {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(receipt.changes) { change in
                    Text(change.line).strikethrough(change.isUndone)
                }
                if receipt.isUndone {
                    Text("Taken back").foregroundStyle(.secondary)
                } else {
                    Button("Undo", intent: UndoLogIntent(receipt: receipt.id))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
    }
}
