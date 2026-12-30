import Foundation

/// Someone a card goes to: a name and a number, kept on the device.
nonisolated struct Person: Codable, Equatable, Sendable {
    var name: String
    var number: String
}

/// Who gets one text together: a friend, or a few of them.
nonisolated struct Chat: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var people: [Person]
    /// What a group was called, when it had a name of its own.
    var title = ""

    /// "Sam", "Sam, Alex", "Run club"
    var name: String { title.isEmpty ? people.map(\.name).joined(separator: ", ") : title }
    var numbers: [String] { people.map(\.number) }

    static func encode(_ chats: [Chat]) -> String {
        (try? JSONEncoder().encode(chats)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    static func decode(_ json: String) -> [Chat] {
        (try? JSONDecoder().decode([Chat].self, from: Data(json.utf8))) ?? []
    }

    /// The friends someone had before there were chats, in this app and in the
    /// one it grew out of, so nobody is picked twice.
    static func kept(in defaults: UserDefaults = .standard) -> [Chat] {
        struct Group: Decodable {
            struct Member: Decodable { var name: String, handle: String }
            var name: String, members: [Member]
        }
        func read<T: Decodable>(_ key: String, _ type: T.Type) -> T? {
            defaults.string(forKey: key).flatMap { try? JSONDecoder().decode(type, from: Data($0.utf8)) }
        }
        var chats: [Chat] = []
        if let people = read("share.people", [Person].self), !people.isEmpty { chats.append(Chat(people: people)) }
        for group in read("accountability.groups", [Group].self) ?? [] {
            let people = group.members.filter { !$0.handle.isEmpty }.map { Person(name: $0.name, number: $0.handle) }
            if !people.isEmpty, !chats.contains(where: { $0.people == people }) { chats.append(Chat(people: people, title: group.name)) }
        }
        return chats
    }
}
