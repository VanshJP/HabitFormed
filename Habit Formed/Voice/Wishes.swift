import Foundation

/// Goals asked for in one breath, each in the words that were said. They are
/// made one after another, and none without its own Start.
nonisolated struct Wishes: Equatable, Sendable, Codable {
    var goals: [String]
    /// "And to do that I'll lift": the others are for the first.
    var areForFirst = false
    /// The goal they are for, once it is made.
    var partOf: UUID?
    /// Which of them the first one here is.
    var place = 1

    /// "Goal 2 of 3". One by itself goes without saying.
    var standing: String? { place + goals.count > 2 ? "Goal \(place) of \(place + goals.count - 1)" : nil }

    /// What is left to make after the first, which is `begun` unless it was
    /// passed over.
    func rest(after begun: Climb?) -> Wishes? {
        guard goals.count > 1 else { return nil }
        let whole = areForFirst ? begun.flatMap { $0.canHaveParts ? $0.id : nil } : partOf
        return Wishes(goals: Array(goals.dropFirst()), partOf: whole, place: place + 1)
    }

    // MARK: - Kept until the app is open

    var saved: String { (try? JSONEncoder().encode(self)).map { String(decoding: $0, as: UTF8.self) } ?? "" }

    init(goals: [String], areForFirst: Bool = false, partOf: UUID? = nil, place: Int = 1) {
        (self.goals, self.areForFirst, self.partOf, self.place) = (goals, areForFirst, partOf, place)
    }

    init?(saved: String) {
        guard let kept = try? JSONDecoder().decode(Wishes.self, from: Data(saved.utf8)), !kept.goals.isEmpty else { return nil }
        self = kept
    }
}

/// What the model wrote down, held against what was said. It may leave words
/// out, and never put one in.
nonisolated extension Wishes {
    private static let none = Pattern(#"^\W*none\W*$"#)
    private static let marks = Pattern(#"^[\s\-•*]+|^\d+[.)]\s+|[\s.!,;]+$"#)
    /// The start of the end of another line: "before our trip in October".
    private static let hanging = Pattern(#"^(by|before|in|on|for|at|until|every|per)\b"#)
    private static let correcting = Pattern(#"\b(no|wait|actually|sorry|i mean|i meant|make it|make that|scratch that)\b"#)
    private static let linking = Pattern(#"\b(to do (that|this|it)|to get there|to help( (me )?with (that|it))?|to make (that|it) happen|for (that|it)|with that)\b"#)
    private static let means = Pattern(#"\bby \w+ing\b"#)

    /// None for "NONE", and all of what was said when nothing in the answer is
    /// theirs: it heard a goal and put it in words of its own.
    static func read(_ answer: String, of said: String) -> Wishes? {
        let lines = answer.split(whereSeparator: \.isNewline).map { marks.replacing(in: marks.replacing(in: String($0), with: ""), with: "") }.filter { !$0.isEmpty }
        guard !lines.allSatisfy(none.matches) else { return nil }
        let theirs = inOrder(lines.filter { !none.matches($0) && isTheirs($0, in: said) }, of: said)
        var goals: [String] = []
        for line in theirs {
            if let last = goals.last, repeats(line, last) {
                continue
            } else if let last = goals.last, hanging.matches(line) || Pause.isTrailing(last) {
                goals[goals.count - 1] = last + " " + line.prefix(1).lowercased() + line.dropFirst()
            } else if let last = goals.last, correcting.matches(Words.plain(said)), corrects(line, last) {
                goals[goals.count - 1] = corrected(last, by: line)
            } else if let line = whole(line, among: theirs, in: said) {
                goals.append(line)
            }
        }
        guard !goals.isEmpty, !dropsDay(goals, of: said) else { return parted(said) }
        return made(goals, of: said)
    }

    /// Without the model: parted only where a part plainly has a goal of its own,
    /// and otherwise one goal, in the words said.
    static func parted(_ said: String) -> Wishes {
        var goals: [String] = []
        for part in Clause.split(said).joined() {
            let goal = Guide.tidy(linking.replacing(in: part, with: ""))
            if goals.isEmpty || !isBare(goal) && !telling.matches(goal) && (linking.matches(part) || isMeasured(goal) && isMeasured(goals[goals.count - 1])) {
                goals.append(goal)
            } else {
                goals[goals.count - 1] += " and " + part.trimmingCharacters(in: .whitespaces)
            }
        }
        return goals.count > 1 && !correcting.matches(Words.plain(said)) ? made(goals, of: said) : Wishes(goals: [said])
    }

    private static func made(_ goals: [String], of said: String) -> Wishes {
        Wishes(goals: goals.map { $0.prefix(1).uppercased() + $0.dropFirst() }, areForFirst: goals.count > 1 && [linking, means].contains { $0.matches(Words.plain(said)) })
    }

    /// "I'm at 22 right now" is how it stands, and not what is wanted.
    private static let telling = Pattern(#"^(i|im|i'm|ive|i've|my|it|its|it's)\b"#)

    /// It has a number or how often, or something to do by a day: "Italy and Spain
    /// by June" is one trip.
    private static func isMeasured(_ goal: String) -> Bool {
        let words = Words.of(goal)
        return times(in: goal) != nil || words.contains { $0.value != nil } || day(in: goal).0 != nil && !Lexicon.tags(words.first?.stem ?? "").isEmpty
    }

    /// The goal comes before what is for it, as it was said. A line is where the
    /// part of the sentence that holds all of it is.
    private static func inOrder(_ lines: [String], of said: String) -> [String] {
        let parts = Array(Clause.split(said).joined())
        var last = 0
        let places = lines.map { line in
            let own = parts.indices.filter { isTheirs(line, in: parts[$0]) }
            last = own.first { $0 >= last } ?? own.first ?? last
            return last
        }
        return lines.indices.sorted { (places[$0], $0) < (places[$1], $1) }.map { lines[$0] }
    }

    private static func same(_ one: Word, _ other: Word) -> Bool { one.value == nil ? one.stem == other.stem : one.value == other.value }

    /// Every number, and every word that means something, was said.
    static func isTheirs(_ line: String, in said: String) -> Bool {
        let all = Words.of(said), words = content(of: line)
        return !words.isEmpty && words.allSatisfy { word in all.contains { same($0, word) } }
    }

    /// "170" lost what it is about, and "Lose 20 pounds" may have lost its day or
    /// how often: it is then the part of the sentence it came from. Nil when a
    /// number or a day is all there is, and no part is its own.
    private static func whole(_ line: String, among lines: [String], in said: String) -> String? {
        let parts = Clause.split(said).joined().filter { isTheirs(line, in: $0) }
        let isOwn = parts.count == 1 && lines.filter { isTheirs($0, in: parts[0]) }.count == 1
        let part = isOwn ? Guide.tidy(linking.replacing(in: parts[0], with: "")) : nil
        if isBare(line) { return part }
        guard let part else { return line }
        let lostDay = day(in: line).0 == nil && day(in: part).0 != nil
        return lostDay || times(in: line) == nil && times(in: part) != nil ? part : line
    }

    /// A number or a day, and nothing to do about it.
    private static func isBare(_ line: String) -> Bool {
        Words.of(line).first?.value != nil || !content(of: day(in: line).1).contains { $0.value == nil }
    }

    private static func day(in line: String) -> (Date?, String) { Guide.takeDay(from: line, start: .now, calendar: .current) }

    /// "Reach" is the one word it may put in: with a number it says nothing more.
    private static func content(of line: String) -> [Word] {
        Words.of(line).filter { $0.value != nil || !Lexicon.stops.contains($0.stem) && $0.stem != "reach" }
    }

    /// The end of the last one again. "Run every day" is not that to a marathon.
    private static func repeats(_ line: String, _ last: String) -> Bool {
        isTheirs(line, in: last) && (times(in: line) == nil || times(in: line) == times(in: last)) && (day(in: line).0 == nil || day(in: line).0 == day(in: last).0)
    }

    /// "10,000 users, no, make it 20,000" is one goal, and so is "swim twice a
    /// week, actually three times": it says nothing new but a number, how often or
    /// a day, in place of the one there was.
    private static func corrects(_ line: String, _ last: String) -> Bool {
        func words(_ text: String) -> Set<String> { Set(content(of: day(in: text).1).filter { $0.value == nil }.map(\.stem)) }
        guard words(line).isSubset(of: words(last)) else { return false }
        if times(in: line) != nil { return times(in: last) != nil }
        return figure.matches(line) ? figure.matches(last) : day(in: line).0 != nil && day(in: last).0 != nil
    }

    private static func times(in line: String) -> Int? { Guide.cadence(in: Guide.bare(line)) }

    private static let figure = Pattern(#"\d[\d,.]*"#)
    private static let remaking = Pattern(#"^make (it|that)\b"#)

    /// The last number said goes where the first one was.
    private static func corrected(_ last: String, by line: String) -> String {
        guard isBare(line) || remaking.matches(line), let old = figure.first(in: last), let new = figure.first(in: line) else { return line }
        return last.replacingCharacters(in: old.range, with: new.groups[0])
    }

    /// One goal, with a day that got lost on the way.
    private static func dropsDay(_ goals: [String], of said: String) -> Bool {
        goals.count == 1 && Guide.read(said, from: .now).saidDay && !Guide.read(goals[0], from: .now).saidDay
    }
}
