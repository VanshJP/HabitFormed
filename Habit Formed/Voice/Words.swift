import Foundation

/// One word of a clause, or one number however it was said.
nonisolated struct Word: Equatable, Sendable {
    var text: String
    var value: Double?
    var isMoney = false
    /// The word cut to its root, so "ran", "runs" and "running" meet.
    var stem: String { value == nil ? Words.stem(text) : "#" }
}

nonisolated enum Words {
    private static let rewrites: [(Pattern, String)] = [
        ("[’‘]", "'"), ("'", ""), (#"(?<=\d),(?=\d{3})"#, ""), (#"\bpush[ -]?ups?\b"#, "pushup"),
        (#"\bpull[ -]?ups?\b"#, "pullup"), (#"\b(work(ed|ing|s)?)[ -]out\b"#, "workout"),
        (#"\b(put|set|tucked|squirreled) (\S+ )?(\S+ )?(away|aside)\b"#, "saved $2$3"),
        (#"\bweigh(ed|ing)?[ -]in\b"#, "weighed"), (#"\bgot (in|done with) (a|my) "#, "did $2 "),
        (#"\b(made|fixed) (a )?(dinner|lunch|breakfast|meal)\b"#, "cooked $3"), (#"\b(am|are|im|was|feel|felt) (so |totally )?cooked\b"#, "$1 tired"), (#"\bran through\b"#, "practiced"),
        (#"\bsugar[ -]free (gum|soda|drink|syrup|candy|mints?)\b"#, "diet $1"), (#"%"#, " percent "), (#"\$\s?"#, " $"), (#"(?<=\d)(lbs?|kgs?|k|mi|km)\b"#, " $1"),
        (#"[^a-z0-9$. ]|(?<!\d)\.|\.(?!\d)"#, " "),
    ].map { (Pattern($0.0), $0.1) }

    static func plain(_ text: String) -> String {
        let folded = text.lowercased().folding(options: .diacriticInsensitive, locale: nil)
        return rewrites.reduce(folded) { $1.0.replacing(in: $0, with: $1.1) }
            .split(separator: " ").joined(separator: " ")
    }

    static func of(_ text: String) -> [Word] { Spoken.numbers(plain(text).split(separator: " ").map(String.init)) }

    private static let irregular = [
        "ran": "run", "swam": "swim", "swum": "swim", "rode": "ride", "ridden": "ride", "wrote": "write",
        "written": "write", "went": "go", "gone": "go", "did": "do", "done": "do", "slept": "sleep",
        "drank": "drink", "drunk": "drink", "ate": "eat", "sang": "sing", "drew": "draw", "drawn": "draw",
        "spoke": "speak", "spoken": "speak", "rang": "ring", "taught": "teach", "took": "take", "taken": "take",
        "made": "make", "sat": "sit", "met": "meet", "paid": "pay", "sent": "send", "built": "build",
        "swimming": "swim", "books": "book", "booked": "reserve", "booking": "reserve", "lbs": "lb",
        "pounds": "lb", "chat": "talk", "chatted": "talk", "chatting": "talk", "conversation": "talk", "pound": "lb", "kilos": "kg", "bucks": "dollar", "mum": "mom", "weight": "weigh",
    ]

    static func stem(_ word: String) -> String {
        // Pounding the pavement is not a weight.
        if word == "pounded" || word == "pounding" { return "pounded" }
        var root = irregular[word] ?? word
        for suffix in ["ing", "ed", "es", "s"] where root.hasSuffix(suffix) && root.count - suffix.count >= 3 {
            if suffix == "s", root.hasSuffix("ss") { break }
            root.removeLast(suffix.count)
            if suffix.count > 1, let last = root.last, root.dropLast().last == last, !"lsz".contains(last) { root.removeLast() }
            break
        }
        if root.count > 3, root.hasSuffix("e") { root.removeLast() }
        return irregular[root] ?? root
    }
}
