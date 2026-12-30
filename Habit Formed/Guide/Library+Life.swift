import Foundation

nonisolated extension Guide {
    static let lifeTrails: [Trail] = [
        Trail("present", #"^(be|become|being) (a )?(better|more present|good|great)\b.{0,12}\b(dad|mom|mum|father|mother|parent|husband|wife|partner|boyfriend|girlfriend|friend|son|daughter|brother|sister|grand(pa|ma|parent))\b"#) { o in
            let who = Pattern(#"\b(dad|mom|mum|father|mother|parent|husband|wife|partner|boyfriend|girlfriend|friend|son|daughter|brother|sister|grandpa|grandma|grandparent)\b"#).first(in: o.words)?[1] ?? "friend"
            return Outline(name: "Better \(who)", style: .fills, legs: [
                .once("Ask what they'd love", "Then do that one first"),
                .often("Give them 20 minutes", 100, o.pace(4), "Let them lead"),
                .often("Plan a thing together", 26, 1, "Put it on the calendar"),
            ])
        },
        Trail("renovate", #"\b(renovat\w*|remodel\w*|redo|refinish|repaint|paint (the|my|our) (house|room|walls?|fence|bedroom|kitchen|deck))\b"#) { o in
            let room = Pattern(#"\b(kitchen|bathroom|bedroom|basement|garage|deck|backyard|garden|office|house|living room|fence|attic|nursery)\b"#).first(in: o.words)?[1]
            return Outline(name: room.map { "New \($0)" } ?? "Renovation", style: .ends, legs: [
                .once("Photograph the problem"),
                .once("Set a budget", "Add a fifth for surprises"),
                .often("Get one price or quote", 3, 2),
                .often("Work on it for 2 hours", 24, o.pace(2), "Finish one surface at a time"),
                .once("Finish the last detail"),
            ])
        },
        Trail("declutter", #"\b(declutter\w*|tidy|organi[sz]e|minimali[sz]\w*|clean (out|up)|clear out|get rid of (stuff|junk|clutter))\b.{0,30}\b(house|home|room|garage|closet|apartment|basement|attic|desk|wardrobe|life|stuff|office|junk|clutter)\b|\bdeclutter\w*\b|\bclutter\b"#) { o in
            let room = Pattern(#"\b(house|home|garage|closet|apartment|basement|attic|wardrobe|desk|office|room)\b"#).first(in: o.words)?[1]
            return Outline(name: room.map { "Clear \($0)" } ?? "Declutter", style: .ends, legs: [
                .once("Bin ten things right now"),
                .often("Clear one drawer or shelf", 20, o.pace(3), "Keep, give away or bin"),
                .often("Fill one box to give away", 8, 2),
                .often("Drop off the box", 3, 1),
            ])
        },
        Trail("friends", #"\b(make|making|meet|find)\b.{0,16}\b(friends?|new people)\b|\b(be more social|see my friends|join a club)\b"#,
              veto: #"\bmake friends with (my|the) (dog|cat)\b|\b\d"#) { o in
            Outline(name: "New friends", style: .fills, legs: [
                .once("Text an old friend"),
                .often("Show up to the same group", 40, o.pace(1), "Familiar faces become friends"),
                .often("Invite someone out", 26, 1, "Being the one who asks works"),
            ])
        },
        Trail("family", #"\b(call(ing)?|phone|facetime|visit(ing)?|see)\b.{0,14}\b(mom|mum|mother|dad|father|parents?|grand(ma|pa|parents?|mother|father)|family|sister|brother|folks|nana|nani|dadi)\b|\b(family (time|dinners?)|time with (my )?(family|parents|kids))\b"#) { o in
            let who = Pattern(#"\b(mom|mum|dad|parents|grandma|grandpa|family|sister|brother|kids|nana)\b"#).first(in: o.words)?[1]
            let visit = o.says("visit|see |dinner|time with")
            return Outline(name: who.map { visit ? "Time with \($0)" : "Call \($0)" } ?? "Family", style: .fills, legs: [
                .once("Send them a message today"),
                visit ? .often("Plan time together", 50, o.pace(1), "Put it on the calendar")
                      : .often("Call for 10 minutes", 50, o.pace(1), "A walk is a good time to call"),
            ])
        },
        Trail("dates", #"\bdate nights?\b|\b(take|go on dates? with)\b.{0,16}\b(wife|husband|partner|girlfriend|boyfriend)\b|\bdates? with my\b"#,
              veto: #"\b\d+ (date|dates)\b"#) { o in
            Outline(name: "Date nights", style: .fills, legs: [
                .once("Ask them to pick a night"),
                .often("Go on a date night", 24, o.pace(1), "Take turns planning it"),
            ])
        },
        Trail("volunteer", #"\b(volunteer\w*|give back|community service|mentor someone)\b"#) { o in
            Outline(name: "Volunteer", style: .fills, legs: [
                .once("Find 3 places to help"),
                .once("Send one of them a message"),
                .often("Volunteer for a shift", 24, o.pace(1), "The same place each time"),
            ])
        },
        Trail("visit", #"\b(visit|see|travel to|go to)\b.{0,12}\b\d+\b.{0,20}\b(countries|country|states|national parks|parks|places|cities)\b|\b\d+ (new )?(countries|states|national parks)\b"#) { o in
            let unit = o.says("countr") ? "countries" : o.says("state") ? "states" : o.says("park") ? "parks" : o.says("cit") ? "cities" : "places"
            let target = min(max(monthly(o, o.amount ?? 3), 1), 200)
            return tally(o, unit: unit, target: target, first: .once("List \(unit) to visit")) {
                $0 == 1 ? "Visit a new \(Dial.single(unit))" : "Visit \($0) new \(unit)"
            }
        },
        Trail("travel", #"\b(travel(l?ing)?( to| more| around)?|trip to|go to|visit|vacation (in|to)|backpack through|move abroad)\b.{0,6}\b(japan|italy|france|spain|iceland|europe|asia|africa|india|mexico|peru|greece|ireland|scotland|portugal|thailand|korea|china|australia|new zealand|brazil|egypt|switzerland|norway|hawaii|alaska|paris|london|tokyo|rome|bali|abroad)\b|\b(travel more|take a (trip|vacation)|trip to \w+)\b"#,
              veto: #"\b(book a (vacation|doctor|dentist)|school|college|work trip)\b"#) { o in
            let place = Pattern(#"\b(japan|italy|france|spain|iceland|europe|asia|africa|india|mexico|peru|greece|ireland|scotland|portugal|thailand|korea|china|australia|new zealand|brazil|egypt|switzerland|norway|hawaii|alaska|paris|london|tokyo|rome|bali)\b"#).first(in: o.words)?[1]
            return Outline(name: place.map { $0.capitalized } ?? "A trip", style: .ends, legs: [
                .once("Pick rough dates"),
                .once("Check your passport", "Many places want 6 months left on it"),
                .often("Save for the trip", 20, 1),
                .once("Book the flights"),
                .once("Book where you'll sleep"),
                .once("Take the trip"),
            ])
        },
    ]
}
