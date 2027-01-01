import Foundation

nonisolated extension Guide {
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
