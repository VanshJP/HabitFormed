import Foundation

/// Someone a card goes to: a name and a number, kept on the device.
nonisolated struct Person: Codable, Equatable, Sendable {
    var name: String
    var number: String

    static func decode(_ json: String) -> [Person] {
        (try? JSONDecoder().decode([Person].self, from: Data(json.utf8))) ?? []
    }

    static func encode(_ people: [Person]) -> String {
        (try? JSONEncoder().encode(people)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }
}

nonisolated extension [Person] {
    /// "Sam, Alex"
    var names: String { map(\.name).joined(separator: ", ") }

    /// "to Sam and Alex", "to Sam, Alex and 2 more"
    var sentence: String {
        let names = map(\.name)
        return switch names.count {
        case 0: ""
        case 1: "to \(names[0])"
        case 2: "to \(names[0]) and \(names[1])"
        case 3: "to \(names[0]), \(names[1]) and \(names[2])"
        default: "to \(names[0]), \(names[1]) and \(names.count - 2) more"
        }
    }
}
