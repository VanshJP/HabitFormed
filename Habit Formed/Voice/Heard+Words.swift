import Foundation

extension Heard.Entry {
    /// What saying yes will write, when that is more than one step today:
    /// "Log it", "Log $100", "Log it for yesterday".
    func yes(_ climb: Climb?) -> String {
        let what = switch what {
        case .step(_, _, let amount?): climb?.number.map { "\(amount < 0 ? "Take out" : "Log") \($0.text(abs(amount)))" } ?? "Log it"
        case .step(_, let count, nil): count > 1 ? "Log \(count)" : "Log it"
        case .reading(let value): "Set \(climb?.number?.text(value) ?? "it")"
        }
        return what + forDay
    }

    /// " for yesterday". Today goes without saying, unless the day was not
    /// understood and today is only a guess.
    var forDay: String {
        let ago = Calendar.current.dateComponents([.day], from: day, to: Calendar.current.startOfDay(for: .now)).day ?? 0
        return switch ago {
        case ...0: HeardDay.isUnsure(Clause(words).whole) ? " for today" : ""
        case 1: " for yesterday"
        case ..<7: " for \(day.formatted(.dateTime.weekday(.wide)))"
        default: " for \(day.dayName)"
        }
    }
}
