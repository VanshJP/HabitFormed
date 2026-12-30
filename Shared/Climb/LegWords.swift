import Foundation

nonisolated extension Climb.Leg {
    /// How much of it there is: "Once", "12 times, 3 a week", "5 a week until
    /// 100 users".
    func amount(in number: Climb.Number?) -> String {
        if isOnce { return "Once" }
        let pace = if isSlow {
            rhythm
        } else if perWeek == 7 {
            "every day"
        } else if perWeek == 1 {
            "once a week"
        } else {
            "\(perWeek) a week"
        }
        if let gate, let number {
            return "\(pace) until \(number.isTime ? "you hit " : "")\(number.text(gate))".firstUppercased
        }
        if goesOn { return pace.firstUppercased }
        return times == 1 ? "Once" : "\(times) times, \(pace)"
    }

    /// "about every 3 weeks".
    private var rhythm: String {
        switch everyDays {
        case ...11: "every \(everyDays) days"
        case ...17: "about every 2 weeks"
        case ...24: "about every 3 weeks"
        case ...45: "about once a month"
        default: "about every \(Int((Double(everyDays) / 30.4).rounded())) months"
        }
    }
}

nonisolated extension String {
    var firstUppercased: String { prefix(1).uppercased() + dropFirst() }
}
