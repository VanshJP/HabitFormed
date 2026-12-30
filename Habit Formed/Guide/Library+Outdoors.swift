import Foundation

nonisolated extension Guide {
    private static let peaks: [(String, String)] = [
        ("rainier", "Mount Rainier"), ("kilimanjaro|kili\\b", "Kilimanjaro"), ("whitney", "Mount Whitney"), ("fuji", "Mount Fuji"),
        ("everest base|base camp", "Base Camp"), ("everest", "Everest"), ("elbrus", "Elbrus"), ("denali", "Denali"), ("shasta", "Mount Shasta"),
        ("mt hood|mount hood", "Mount Hood"), ("half dome", "Half Dome"), ("mont blanc", "Mont Blanc"), ("matterhorn", "Matterhorn"),
        ("14er|fourteener", "A 14er"),
    ]

    private static func distance(_ o: Order, _ verb: String, unit: String, usual: Double, most: Double, health: HealthKind?) -> Outline {
        let target = o.amount ?? 100
        let start = Camps.start(o.startingAt, toward: target)
        var times = o.pace(3)
        let weeks = max(1, o.weeks - 1)
        var each = max(usual, ((target - start) / (weeks * Double(times))).rounded(.up))
        while each > most, times < 6 { times += 1; each = max(usual, ((target - start) / (weeks * Double(times))).rounded(.up)) }
        let word = unit == "km" ? "km" : each == 1 ? "mile" : "miles"
        var leg = Draft.often("\(verb) \(Int(each)) \(word)", max(1, Int(((target - start) / each).rounded(.up))), times, health: health)
        leg.gate = target
        leg.adds = each
        leg.isSized = true
        let number = Climb.Number(unit: unit, start: start, target: target)
        let first = Draft.once("\(verb) your first \(unit == "km" ? "km" : "mile")", "The first one counts", adds: 1, health: health)
        return Outline(name: number.text(target), style: .fills, legs: [first, leg], number: number)
    }

    static let outdoorTrails: [Trail] = [
        Trail("century", #"\bcentury\b.{0,10}\b(ride|bike|cycl\w*)\b|\b(ride|bike|cycle|biking|cycling) (a )?(century|100 (miles?|mile ride))\b|\b(100 mile|long|century) (bike ride|ride)\b|\bmetric century\b"#,
              veto: #"\b(total|this year|a year)\b"#) { o in
            Outline(name: o.says("century|100") ? "Century ride" : "Long ride", style: .gentle, legs: [
                .once("Check tires and brakes"),
                .often("Ride 10 miles", 9, 3, "Spin easy, eat before you're hungry", health: .ride),
                .often("Ride 20 miles", 12, 3, health: .ride),
                .often("Ride 30 miles", 12, 3, "Make one a week much longer", health: .ride),
                .often("Ride 45 miles", 6, 2, "Practice eating and drinking", health: .ride),
                .once(o.says("century|100") ? "Ride the century" : "Ride the long one", health: .ride),
            ])
        },
        Trail("distance", #"\b(run|walk|bike|ride|cycle|swim|hike|row|jog)\b.{0,12}\b\d[\d,.]* ?k? ?(miles?|km|kilometers?)\b|\b\d[\d,.]* ?(miles?|km)\b.{0,6}\b(run|walked|biked|this year|total)\b"#,
              veto: #"\b(a day|per day|daily|every day|under|sub|minutes?)\b"#) { o in
            let unit = o.unit == "km" || o.says("km|kilomet") ? "km" : "miles"
            if (o.amount ?? 100) < 40, o.says("\\b(run|jog)\\b") {
                return Outline(name: Climb.Number(unit: unit, start: 0, target: o.amount ?? 3).text(o.amount ?? 3), style: .gentle, legs: [
                    .once("Walk fast for 10 minutes", health: .walk),
                    .often("Run and walk for 20 minutes", 9, 3, "Walk before you have to", health: .run),
                    .often("Run 2 miles", 9, 3, "Slow enough to talk", health: .run),
                    .often("Run a bit further", 12, 3, health: .run),
                    .once("Run the whole distance", health: .run),
                ])
            }
            if o.says("\\b(bike|ride|cycle|cycling)\\b") { return distance(o, "Ride", unit: unit, usual: 10, most: 30, health: .ride) }
            if o.says("\\bswim") { return distance(o, "Swim", unit: unit, usual: 1, most: 2, health: .swim) }
            if o.says("\\bwalk") { return distance(o, "Walk", unit: unit, usual: 2, most: 5, health: .walk) }
            if o.says("\\bhike") { return distance(o, "Hike", unit: unit, usual: 4, most: 10, health: .hike) }
            if o.says("\\brow\\b") { return distance(o, "Row", unit: unit, usual: 3, most: 6, health: nil) }
            return distance(o, "Run", unit: unit, usual: 2, most: 6, health: .run)
        },
        Trail("mountain", #"\b(climb|summit|hike up|bag|trek to|get up)\b.{0,20}\b(mount|mt|mountain|peak|rainier|kilimanjaro|kili|whitney|fuji|everest|elbrus|denali|shasta|hood|half dome|mont blanc|matterhorn|14er|fourteener)\b|\b(kilimanjaro|mount rainier|everest base camp|half dome|14er|mount whitney)\b|\bmountaineering\b"#,
              veto: #"\b(ladder|bills|laundry|paperwork|dew|bike)\b"#) { o in
            let named = peaks.first { o.says($0.0) }?.1 ?? Pattern(#"\b(?:mount|mt) ([a-z]+)"#).first(in: o.words).map { "Mount \($0[1].capitalized)" }
            let title = named == "Base Camp" ? "Trek to Everest Base Camp" : named == "A 14er" ? "Climb the 14er"
                : named.map { "Climb \($0)" } ?? "Climb your mountain"
            return Outline(name: named ?? "A mountain", style: .gentle, legs: [
                named == nil ? .once("Pick your mountain")
                    : .once("Read about the route", "Guides and permits fill months ahead"),
                .often("Walk uphill for 30 minutes", 12, 3, "Stairs count", health: .walk),
                .often("Hike with a 20 lb pack", 12, 2, "Water jugs make easy weight", health: .hike),
                .often("Hike with a 30 lb pack", 12, 2, "Add more hill before more weight", health: .hike),
                .often("Hike with a 40 lb pack", 12, 2, "Walk down slowly, it trains knees", health: .hike),
                .once(title, health: .hike),
            ])
        },
        Trail("hike", #"\b(hike|hiking|backpacking|inca trail|camino|appalachian trail|pacific crest)\b"#) { o in
            let big = o.says("inca|camino|trail|backpack|long|miles")
            return Outline(name: o.says("camino") ? "The Camino" : o.says("inca") ? "Inca Trail" : big ? "Big hike" : "Hiking",
                           style: big ? .gentle : .fills, legs: [
                .once("Pick a trail near you"),
                .often("Walk for 30 minutes", 9, 3, "Wear the shoes you'll hike in", health: .walk),
                .often("Hike somewhere new", 20, o.pace(1), "Tell someone where you're going", health: .hike),
            ] + (big ? [.often("Hike 8 miles with a pack", 8, 1, health: .hike), .once("Do the big hike", health: .hike)] : []))
        },
    ]
}
