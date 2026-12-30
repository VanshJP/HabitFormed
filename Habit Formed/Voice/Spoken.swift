import Foundation

/// Numbers as people say them: "one seventy eight", "twenty one point four",
/// "a couple of", "two and a half", "$1.5k".
nonisolated enum Spoken {
    private static let ones = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten",
                               "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
    private static let tens = ["twenty": 20.0, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90]
    private static let scales = ["hundred": 100.0, "thousand": 1_000, "grand": 1_000, "million": 1_000_000]

    private static func small(_ word: String) -> Double? { ones.firstIndex(of: word).map(Double.init) ?? tens[word] }

    static func numbers(_ words: [String]) -> [Word] {
        var out: [Word] = []
        var i = 0
        func at(_ index: Int) -> String { index < words.count ? words[index] : "" }
        while i < words.count {
            let word = words[i]
            var money = false
            var body = word
            if body.hasPrefix("$") { money = true; body.removeFirst() }
            if body.isEmpty { i += 1; continue }
            var value: Double?
            if let digits = Double(body), digits.isFinite, body.first?.isNumber == true {
                value = digits
                i += 1
            } else if ["a", "an"].contains(word), ["couple", "dozen"].contains(at(i + 1)) {
                value = at(i + 1) == "couple" ? 2 : 12
                i += at(i + 2) == "of" ? 3 : 2
            } else if ["a", "an", "another"].contains(word), let scale = scales[at(i + 1)] {
                // "Another" stays a word: it says this is one more.
                if word == "another" { out.append(Word(text: word, value: nil)) }
                value = scale
                i += 2
                value! += rest(words, &i)
            } else if small(word) != nil {
                value = whole(words, &i)
            }
            guard var number = value else {
                out.append(Word(text: word, value: nil))
                i += 1
                continue
            }
            if at(i) == "point", small(at(i + 1)) != nil || Int(at(i + 1)) != nil {
                i += 1
                var place = 0.1
                while let digit = small(at(i)).flatMap({ $0 < 10 ? $0 : nil }) ?? Double(at(i)), digit < 10 {
                    number += digit * place
                    place /= 10
                    i += 1
                }
            }
            if at(i) == "and", at(i + 1) == "a", at(i + 2) == "half" { number += 0.5; i += 3 }
            if let scale = scales[at(i)] { number *= scale; i += 1 }
            if money, at(i) == "k" { number *= 1_000; i += 1 }
            if ["dollar", "dollars", "bucks", "euros", "quid"].contains(at(i)) { money = true; i += 1 }
            out.append(Word(text: format(number), value: number, isMoney: money))
        }
        return out
    }

    /// What follows a scale: "and seventy eight".
    private static func rest(_ words: [String], _ i: inout Int) -> Double {
        var j = i
        if j < words.count, words[j] == "and" { j += 1 }
        guard j < words.count, small(words[j]) != nil else { return 0 }
        i = j
        return whole(words, &i)
    }

    private static func whole(_ words: [String], _ i: inout Int) -> Double {
        func next() -> Double? { i < words.count ? small(words[i]) : nil }
        var total = 0.0
        var group = next() ?? 0
        i += 1
        if group >= 20, let unit = next(), unit > 0, unit < 10 { group += unit; i += 1 }
        // "one seventy eight", "one oh five", "twelve fifty".
        if group > 0, group < 20, i + 1 < words.count, words[i] == "oh", let unit = small(words[i + 1]), unit < 10 {
            group = group * 100 + unit
            i += 2
        } else if group > 0, group < 100, let pair = next(), pair >= 10 {
            i += 1
            var tail = pair
            if pair >= 20, let unit = next(), unit > 0, unit < 10 { tail += unit; i += 1 }
            group = group * 100 + tail
        }
        while i < words.count, let scale = scales[words[i]] {
            i += 1
            if scale == 100 {
                group *= 100
                group += rest(words, &i)
            } else {
                total += group * scale
                group = rest(words, &i)
            }
        }
        return total + group
    }

    static func format(_ value: Double) -> String {
        value == value.rounded() && abs(value) < 1e12 ? String(Int(value)) : String(value)
    }

    /// A number typed or spoken on its own, as into a notification.
    static func value(in text: String) -> Double? {
        if let typed = try? Double(text.trimmingCharacters(in: .whitespaces), format: .number) { return typed }
        let found = Words.of(text).compactMap(\.value)
        return found.count == 1 ? found[0] : nil
    }
}
