import Foundation

nonisolated extension Guide {
    static let mindTrails: [Trail] = [
        Trail("meditate", #"\b(meditat\w*|mindful\w*|breathwork)\b"#) { o in
            Outline(name: "Meditate", style: .fills, legs: [
                .often("Breathe for 2 minutes", 7, o.pace(7), "Wandering and coming back is the practice", health: .mindful),
                .often("Meditate for 5 minutes", 21, o.pace(7), "Same spot, same time", health: .mindful),
                .often("Meditate for 10 minutes", 60, o.pace(7), health: .mindful),
                .often("Meditate for 15 minutes", 90, o.pace(7), health: .mindful),
            ])
        },
        Trail("yoga", #"\b(yoga|pilates|flexib\w*|stretch(ing)?|touch my toes|splits|mobility)\b"#, veto: #"\b(stretch goal|budget)\b"#) { o in
            let end: Draft? = o.says("toes") ? .once("Touch your toes") : o.says("splits") ? .once("Sit in the splits", "Never force it") : nil
            let name = o.says("splits") ? "The splits" : o.says("toes") ? "Touch toes" : o.says("pilates") ? "Pilates" : o.says("yoga") ? "Yoga" : "Flexibility"
            let practice = o.says("pilates") ? "Do 30 minutes of pilates" : "Do a 20 minute yoga video"
            return Outline(name: name, style: end == nil ? .fills : .ends, legs: [
                .once("Stretch for 5 minutes", "Ease in, never bounce", health: .yoga),
                .often("Stretch for 10 minutes", 20, o.pace(4), "Hold each one for 30 seconds", health: .yoga),
                .often(practice, 40, o.pace(3), health: .yoga),
            ] + (end.map { [$0] } ?? []))
        },
        Trail("journal", #"\b(journal\w*|gratitude|diary|morning pages)\b"#) { o in
            Outline(name: "Journal", style: .fills, legs: [
                .once("Write three lines about today"),
                .often("Write for 5 minutes", 60, o.pace(5), "No one reads it, write badly"),
            ])
        },
    ]
}
