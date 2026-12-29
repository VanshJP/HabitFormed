import Foundation

/// One saved friend or iMessage group a report can be sent to in one tap. Stored as
/// lightweight JSON in `@AppStorage(AppPreferences.accountabilityGroups)`.
nonisolated struct AccountabilityGroup: Codable, Identifiable, Hashable, Sendable {
    struct Member: Codable, Identifiable, Hashable, Sendable {
        var id: UUID = UUID()
        var name: String
        /// Phone number or iMessage email passed to `MessageComposer.recipients`.
        var handle: String
    }

    var id: UUID = UUID()
    var name: String
    var members: [Member]

    var handles: [String] {
        members
            .map { $0.handle.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var summary: String {
        if members.isEmpty { return "Nobody yet" }
        if members.count == 1 { return members[0].handle.isEmpty ? members[0].name : members[0].handle }
        return members.map(\.name).joined(separator: ", ")
    }
}

nonisolated enum AccountabilityGroupStore {
    static func decode(_ raw: String) -> [AccountabilityGroup] {
        guard let data = raw.data(using: .utf8), !raw.isEmpty else { return [] }
        return (try? JSONDecoder().decode([AccountabilityGroup].self, from: data)) ?? []
    }

    static func encode(_ groups: [AccountabilityGroup]) -> String {
        guard let data = try? JSONEncoder().encode(groups),
              let text = String(data: data, encoding: .utf8) else { return "" }
        return text
    }
}
