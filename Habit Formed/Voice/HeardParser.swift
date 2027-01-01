import Foundation

/// Reads a sentence against the goals. Rules only, and complete on their own.
nonisolated struct HeardParser: Sendable {
    var matcher: Matcher
    var today: Date
    /// While the app is asking for a new goal, everything said is one.
    enum Mode: Sendable { case log, newGoal }

    /// The goal of the last number written, which "no, 185" puts right.
    var lastNumber: UUID?
    var mode: Mode

    /// `focus` is the goal on screen: a number said by itself is its.
    init(_ climbs: [Climb], date: Date = .now, focus: UUID? = nil, lastNumber: UUID? = nil, mode: Mode = .log, calendar: Calendar = .current) {
        self.mode = mode
        matcher = Matcher(climbs, date: date, focus: focus, calendar: calendar)
        today = calendar.startOfDay(for: date)
        self.lastNumber = lastNumber
    }

    static func read(_ text: String, climbs: [Climb], date: Date = .now, focus: UUID? = nil, lastNumber: UUID? = nil, mode: Mode = .log,
                     calendar: Calendar = .current) -> Heard {
        HeardParser(climbs, date: date, focus: focus, lastNumber: lastNumber, mode: mode, calendar: calendar).read(text)
    }

    func read(_ text: String) -> Heard {
        let typed = String(text.prefix(400)).trimmingCharacters(in: .whitespacesAndNewlines)
        if mode == .newGoal { return Heard(wish: typed.isEmpty ? nil : typed) }
        return takingBack(typed) ?? log(typed)
    }

    private static let wanting = Pattern(#"^(?:so |oh |(?:this|next) year,? )?(i want to|i wanna|i would like to|id like to|id love to|i also want to|my (new )?goal is|new goal|add (a|the) goal|i want|im going to (?=.*\b(this|next) year\b))"#)
    static let soon = Pattern(#"\b(today|tonight|tomorrow|later|this (morning|afternoon|evening|week))\b"#)

    /// "I want to ...", and not only for today.
    static func isWish(_ text: String) -> Bool {
        let plain = Words.plain(text)
        return wanting.matches(plain) && !soon.matches(plain)
    }

    private func log(_ text: String) -> Heard {
        let groups = Clause.split(text).map { $0.map(Clause.init) }
        let days = days(of: Array(groups.joined()))
        var heard = Heard()
        var index = 0
        var pending: UUID?
        var correcting = false
        var mentioned: UUID?
        for group in groups {
            var refused: (negated: Bool, intended: Bool) = (false, false)
            var wishing = false
            for var clause in group {
                let day = days[index]
                index += 1
                if Self.isWish(clause.plain) {
                    heard.wish = clause.said
                    wishing = true
                    continue
                }
                if clause.standsAlone { (refused, wishing) = ((false, false), false) }
                // "I want to run a marathon and swim the channel" is all one wish.
                if wishing { heard.wish = (heard.wish ?? "") + " and " + clause.said; continue }
                if let same = asBefore(clause, on: day, mentioned: mentioned ?? pending) {
                    merge(same, into: &heard.entries)
                    if same.isEmpty, heard.entries.isEmpty { heard.unplaced.append(clause.said) }
                    continue
                }
                if !clause.isNegated, !clause.isIntended, let more = repeated(clause, on: day, after: heard.entries.last) {
                    merge([more], into: &heard.entries)
                    continue
                }
                if isTakingItBack(clause) { correcting = true; continue }
                if let fixed = correction(clause, on: day, after: pending, correcting: correcting, last: heard.entries.last) {
                    correcting = false
                    refused = (false, false)
                    heard.entries.removeAll { $0.goalID == fixed.goalID && $0.isReading == fixed.isReading && $0.day == fixed.day }
                    heard.entries.append(fixed)
                    continue
                }
                clause.isNegated = clause.isNegated || refused.negated
                clause.isIntended = clause.isIntended || refused.intended
                refused = (clause.isNegated, clause.isIntended)
                // Named even when refused, for "did do it this morning though".
                mentioned = matcher.best(clause).first?.climb.id ?? mentioned
                // "Shot a video but haven't posted it yet" is no video.
                if clause.isNegated, clause.words.contains(where: { $0.text == "it" }), let undone = matcher.best(clause).first?.climb.id {
                    heard.entries.removeAll { $0.goalID == undone && $0.day == day }
                }
                if clause.isIntended || clause.isSomeoneElses { continue }
                switch place(clause, on: day, pending: &pending) {
                case .found(let found): merge(found, into: &heard.entries)
                case .nothing: break
                case .unsaid(let id): heard.unsaid.append(id)
                case .lost: heard.unplaced.append(clause.said)
                }
            }
        }
        return heard
    }

    /// The day each part of a sentence counts for. A day named goes on until
    /// another is, and one day said last is the day of all of it.
    func days(of clauses: [Clause]) -> [Date] {
        var found = clauses.map { HeardDay.find(in: $0.whole, today: today, calendar: matcher.calendar) }
        if found.compactMap({ $0 }).count == 1, let last = found.last ?? nil, last.atEnd, !last.atStart {
            found = found.map { _ in last }
        }
        var ago = 0
        return found.map { day in
            ago = day?.ago ?? ago
            return matcher.calendar.date(byAdding: .day, value: -ago, to: today) ?? today
        }
    }

    /// "Ran and lifted the other day": a day it cannot place, said last with no
    /// other named, is the day of all of it.
    func isAdrift(_ text: String) -> Bool {
        let clauses = Clause.split(text).joined().map(Clause.init)
        guard let last = clauses.last, HeardDay.isUnsure(last.whole) else { return false }
        return clauses.allSatisfy { HeardDay.find(in: $0.whole, today: today, calendar: matcher.calendar) == nil }
    }

    /// The same thing said twice is one thing, unless it was "again". A later
    /// number for a goal replaces the earlier one.
    private func merge(_ new: [Heard.Entry], into entries: inout [Heard.Entry]) {
        for entry in new {
            guard let i = entries.firstIndex(where: { old in
                guard old.goalID == entry.goalID, old.day == entry.day else { return false }
                switch (old.what, entry.what) {
                case (.step(let a, _, _), .step(let b, _, _)): return a == b
                case (.reading, .reading): return true
                default: return false
                }
            }) else { entries.append(entry); continue }
            if case .step(let leg, let count, let amount) = entries[i].what, case .step(_, let more, let extra) = entry.what {
                let again = entry.words.lowercased().contains("again") || entry.words.lowercased().contains("another")
                let total = amount == nil && extra == nil ? nil : (amount ?? 0) + (extra ?? 0)
                entries[i].what = .step(legID: leg, count: again ? count + more : max(count, more), amount: total)
                entries[i].words += ", " + entry.words
            } else if let one = entries[i].change, let more = entry.change, let goal = matcher.profile(entry.goalID)?.climb {
                (entries[i].what, entries[i].change) = (.reading(max(0, goal.numberNow + one + more)), one + more)
                entries[i].words += ", " + entry.words
            } else {
                entries[i] = entry
            }
        }
    }
}
