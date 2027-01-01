import CoreGraphics
import Foundation

/// Lines of writing, put together into goals: a square on a sheet of them, or a
/// line on a list.
nonisolated enum SheetLines {
    struct Line: Equatable, Sendable {
        var text: String
        /// From the top left.
        var box: CGRect
    }

    /// How far apart two lines of one goal are, in lines.
    private static let apart = 1.6

    /// Row by row. With goals beside each other it is a sheet of squares, and
    /// otherwise each line is one.
    static func goals(_ lines: [Line]) -> [[Line]] {
        let squares = squares(lines)
        let isSheet = squares.count > 3 && squares.contains { one in
            squares.contains { other in frame(other).minX > frame(one).maxX && frame(other).minY < frame(one).maxY && frame(other).maxY > frame(one).minY }
        }
        return rows(isSheet ? squares : lines.map { [$0] }).flatMap { isSheet ? $0 : [$0.flatMap(\.self)] }
    }

    private static func squares(_ lines: [Line]) -> [[Line]] {
        let tall = height(lines)
        return lines.sorted { $0.box.minY < $1.box.minY }.reduce(into: []) { squares, line in
            let near = squares.firstIndex { square in
                square.contains { other in
                    other.box.minX < line.box.maxX + tall / 2 && line.box.minX < other.box.maxX + tall / 2 && line.box.minY - other.box.maxY < apart * tall
                }
            }
            if let near { squares[near].append(line) } else { squares.append([line]) }
        }
    }

    /// From the left in each, however crooked the photo.
    private static func rows(_ parts: [[Line]]) -> [[[Line]]] {
        var rows: [(until: Double, parts: [[Line]])] = []
        for part in parts.sorted(by: { frame($0).minY < frame($1).minY }) {
            let frame = frame(part)
            // Half of it is beside the one before.
            if let last = rows.last, frame.midY < last.until {
                rows[rows.count - 1].parts.append(part)
                rows[rows.count - 1].until = max(last.until, frame.maxY)
            } else {
                rows.append((frame.maxY, [part]))
            }
        }
        return rows.map { $0.parts.sorted { frame($0).minX < frame($1).minX } }
    }

    private static func height(_ lines: [Line]) -> Double { lines.map { Double($0.box.height) }.sorted()[safe: lines.count / 2] ?? 0 }

    private static func frame(_ lines: [Line]) -> CGRect { lines.reduce(.null) { $0.union($1.box) } }

    /// All of it, with a little round it.
    static func frame(of lines: [Line]) -> CGRect {
        let tall = height(lines)
        return frame(lines).insetBy(dx: -1.2 * tall, dy: -0.9 * tall)
    }

    private static let marks = Pattern(#"^(?:[\s\-–—•*·◦▪☐☑✓✔□]+|\[[ xX]?\]\s*|\d+[.)]\s+)+"#)
    private static let free = Pattern(#"^\W*free( ?space)?\W*$"#)

    /// The middle of a bingo sheet is free.
    static func isGoal(_ text: String) -> Bool { text.contains(where: \.isLetter) && text.count > 2 && !free.matches(text.lowercased()) }

    private static let oxygen = Pattern(#"\bv ?[o0] ?2\b"#)

    /// The answer on one line. One with far more in it than was seen is not of it.
    static func tidy(_ answer: String, or seen: String) -> String {
        let line = answer.split(whereSeparator: \.isWhitespace).joined(separator: " ").trimmingCharacters(in: CharacterSet(charactersIn: "\"“”.'’ "))
        let said = line.isEmpty || line.count > 2 * seen.count + 12 ? seen : line
        // The small 2 of VO₂.
        return oxygen.replacing(in: said.precomposedStringWithCompatibilityMapping, with: "VO2")
    }

    /// A list pasted or typed, one goal to a line, without what it was ticked with.
    static func list(_ text: String) -> [String] {
        text.split(whereSeparator: \.isNewline).map { marks.replacing(in: String($0), with: "").trimmingCharacters(in: .whitespaces) }.filter(isGoal)
    }
}
