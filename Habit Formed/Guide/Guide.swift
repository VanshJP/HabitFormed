import Foundation

/// Turns what someone typed into a plan, all on the device.
nonisolated enum Guide {
    /// The plan known by heart, at once. Nil when nothing in the library fits.
    static func known(_ text: String, from start: Date = .now, startingAt number: Double? = nil) -> Plan? {
        let wish = read(text, from: start)
        return trail(for: wish).map { plan($0, for: wish, from: start, startingAt: number) }
    }
}
