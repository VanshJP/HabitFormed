import Foundation

nonisolated extension Guide {
    /// Something useful for anything at all.
    static func plainDrafts(for wish: Wish) -> Outline {
        let words = wish.words
        func says(_ pattern: String) -> Bool { Pattern(pattern).matches(words) }
        let legs: [Draft]
        if isWithout(words) {
            let thing = words.replacingOccurrences(of: #"^(stop|quit|no more|no|less|give up|cut out|avoid) "#, with: "", options: .regularExpression)
                .replacingOccurrences(of: "my ", with: "")
            // "Interrupting people" can lose whom; other phrases cannot be cut.
            let title = [thing, thing.replacingOccurrences(of: #" (people|others)$"#, with: "", options: .regularExpression)]
                .map { Climb.without + $0 }.first { $0.count <= 29 } ?? "A day without giving in"
            legs = [.once("Pick what to do instead"),
                    .often(title, 60, wish.perWeek ?? (words.hasPrefix("less ") ? 4 : 7))]
            return Outline(name: shortName(wish.title), style: .fills, legs: legs)
        }
        if let amount = wish.amount, isStanding(amount.unit) {
            legs = [.once("Write where you are now"), .often("Spend 30 minutes on it", 60, wish.perWeek ?? 3)]
        } else if says(#"\b(fix|build|make|finish|repair|restore|set ?up|plan|clean|sort)\b"#) {
            legs = [.once("List what needs doing", "Circle the smallest one"),
                    .often("Work on it for 30 minutes", 30, wish.perWeek ?? 2, "Stop at a clean place")]
        } else {
            legs = [.once("Say what done looks like", "One sentence is enough"),
                    .often("Spend 20 minutes on it", 60, wish.perWeek ?? 3, "Same days each week helps")]
        }
        return Outline(name: shortName(wish.title), style: says(#"\b(finish|fix|build|make|repair|restore|clean|sort)\b"#) ? .ends : .fills, legs: legs)
    }

    /// A unit something can stand at. "2 hours" or "500 words" is one sitting.
    static func isStanding(_ unit: String) -> Bool { !["", "hours", "minutes", "words", "pages"].contains(unit) }

    /// Giving something up, which "quit my job" is not.
    static func isWithout(_ words: String) -> Bool {
        Pattern(#"^(stop [a-z]+ing|quit [a-z]+ing|no [a-z]+|less [a-z]+|(give up|cut out|avoid) (?!my |the )[a-z]+)\b"#).matches(words)
    }

    /// Two or three words of the title, for under a mountain.
    static func shortName(_ title: String) -> String {
        let skip: Set<String> = ["a", "an", "the", "my", "our", "be", "become", "get", "to", "do", "make", "more", "some",
                                 "start", "stop", "learn", "have", "finish", "fix", "up", "of", "i",
                                 "better", "at", "good", "run", "give", "keep", "plan", "knit"]
        var words = title.split(separator: " ").map { $0.trimmingCharacters(in: .punctuationCharacters) }.filter { !$0.isEmpty }
        while words.count > 1, let first = words.first, skip.contains(first.lowercased()) { words.removeFirst() }
        var name = ""
        for word in words.prefix(3) {
            let longer = name.isEmpty ? word : "\(name) \(word)"
            if longer.count > 16 { break }
            name = longer
        }
        while let last = name.split(separator: " ").last, name.contains(" "), ["a", "an", "the", "my", "to", "and", "of", "for", "with", "in", "on", "at"].contains(last.lowercased()) {
            name = String(name.dropLast(last.count)).trimmingCharacters(in: .whitespaces)
        }
        if name.isEmpty { name = String((words.first ?? "My goal").prefix(16)) }
        return name.prefix(1).uppercased() + name.dropFirst()
    }
}
