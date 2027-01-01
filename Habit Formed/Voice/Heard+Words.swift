import Foundation

extension Heard.Entry {
    /// What saying yes will write, when that is more than one step today:
    /// "Log it", "Log $100", "Log it for yesterday".
    func yes(_ climb: Climb?) -> String {
        let what = switch what {
        case .step(_, _, 1?) where climb?.number?.isMoney == false: "Log it"
        case .step(_, _, let amount?): climb?.number.map { "\(amount < 0 ? "Take out" : "Log") \($0.text(abs(amount)))" } ?? "Log it"
        case .step(_, let count, nil): count > 1 ? "Log \(count)" : "Log it"
        case .reading(let value): "Set \(climb?.number?.text(value) ?? "it")"
        }
        return what + forDay
    }

    /// " for yesterday". Today goes without saying, unless the day was not
    /// understood and today is only a guess.
    var forDay: String { day.pastName.map { " for \($0)" } ?? (isAdrift || HeardDay.isUnsure(Clause(words).whole) ? " for today" : "") }
}

extension Date {
    /// "yesterday", "Sunday", "May 3". Nothing for today.
    var pastName: String? {
        let ago = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: self), to: Calendar.current.startOfDay(for: .now)).day ?? 0
        return switch ago {
        case ...0: nil
        case 1: "yesterday"
        case ..<7: formatted(.dateTime.weekday(.wide))
        default: dayName
        }
    }
}

extension Receipt {
    /// "Run 4 miles", "Run 4 miles, twice", "Weight 182.4 to 181.6", "Run 4
    /// miles, Weight", "Yesterday: Run 4 miles".
    var words: String {
        let isOne = changes.count == 1
        var days: [String] = []
        var said: [String: [String]] = [:]
        for change in changes {
            let day = change.day?.pastName ?? ""
            if said[day] == nil { days.append(day) }
            let times = change.steps.count
            said[day, default: []].append(
                isOne && change.step == nil ? change.line
                    : (change.step ?? change.label.trimmingCharacters(in: .punctuationCharacters)) + (times > 1 ? times == 2 ? ", twice" : ", \(times) times" : "")
            )
        }
        return days.sorted { $0.isEmpty && !$1.isEmpty }.map { day in
            let list = said[day, default: []].joined(separator: ", ")
            return day.isEmpty ? list : "\(day.prefix(1).uppercased())\(day.dropFirst()): \(list)"
        }
        .joined(separator: ". ")
    }
}
