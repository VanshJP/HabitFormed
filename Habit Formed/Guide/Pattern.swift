import Foundation

/// A regular expression compiled once, case blind.
nonisolated struct Pattern: Sendable {
    private let expression: NSRegularExpression?

    init(_ pattern: String) {
        expression = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive)
    }

    struct Match {
        var range: Range<String.Index>
        /// The whole match, then each group. Empty when a group took no part.
        var groups: [String]
        subscript(_ index: Int) -> String { index < groups.count ? groups[index] : "" }
    }

    func first(in text: String) -> Match? {
        guard let found = expression?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(found.range, in: text) else { return nil }
        let groups = (0..<found.numberOfRanges).map { Range(found.range(at: $0), in: text).map { String(text[$0]) } ?? "" }
        return Match(range: range, groups: groups)
    }

    func matches(_ text: String) -> Bool { first(in: text) != nil }

    func replacing(in text: String, with template: String) -> String {
        expression?.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: template) ?? text
    }
}
