import SwiftUI

/// A row of Home on the last day of the week, for anyone who has sent a card
/// before and not yet this week. Empty at any other time.
struct SendWeekRow: View {
    var now: Date
    var tap: () -> Void

    @AppStorage(Setting.lastSent) private var lastSent = 0.0
    @AppStorage(Setting.people) private var peopleJSON = ""
    @Environment(\.palette) private var palette

    var body: some View {
        if state != .hidden { row }
    }

    private var state: SendWeek {
        #if DEBUG
        // `-sendRow due` or `sent` shows the row on any day.
        switch UserDefaults.standard.string(forKey: "sendRow") {
        case "due": return .due
        case "sent": return .sent
        default: break
        }
        #endif
        return SendWeek.state(on: now, lastSent: lastSent)
    }

    private var row: some View {
        let people = Person.decode(peopleJSON)
        let isSent = state == .sent
        return Button(action: tap) {
            HStack(spacing: 10) {
                Text(people.isEmpty ? "Send your week" : "Send your week \(people.sentence)").multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                Image(systemName: isSent ? "checkmark" : "arrow.up").font(.face(.tiny)).fontWeight(.bold)
            }
            .font(.face(.body))
            .frame(minHeight: 46)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isSent ? "Sent" : "Not sent")
    }
}
