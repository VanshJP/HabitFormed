import Foundation

/// Going without: a bead is a day without, counted and never reset.
nonisolated extension Guide {
    /// One or two errands that help, then the days.
    private static func without(_ o: Order, _ name: String, _ thing: String, first: [Draft], note: String = "") -> Outline {
        // "Less" is a few days a week, not all of them.
        let perWeek = o.pace(o.says(#"\b(less|reduce|cut down|limit)\b"#) ? 4 : 7)
        var days = Draft.often(Climb.without + thing, 30, perWeek, note)
        if challengeDays(in: o.words) != nil { (days.times, days.isSized) = (max(o.days - first.count, 1), true) }
        return Outline(name: name, style: .fills, legs: first + [days])
    }

    static let quitTrails: [Trail] = [
        Trail("vaping", #"\b(quit|stop|give up|no more|without|off)\b.{0,14}\b(vaping|vape|vapes|smoking|smoke|cigarettes?|nicotine|zyns?)\b|\b(vape|smoke|nicotine) free\b"#) { o in
            let thing = o.says("smok|cigar") ? "smoking" : o.says("vap") ? "vaping" : "nicotine"
            return without(o, thing == "smoking" ? "Smoke free" : thing == "vaping" ? "Vape free" : "Nicotine free", thing, first: [
                .once("Tell someone you'll quit", "Saying it out loud helps it stick"), .once("Bin your supply"),
            ], note: "A craving peaks and passes in minutes")
        },
        Trail("alcohol", #"\b(quit|stop|give up|cut|less|reduce|no|without)\b.{0,10}\b(drinking$|drinking (alcohol|so|less)|drink alcohol|alcohol|booze|beer|wine)\b|\b(sober|sobriety|dry january)\b|\b(quit|stop) drinking\b|\bdrink less\b"#,
              veto: #"\b(water|coffee|soda|caffeine|tea|milk|juice)\b"#) { o in
            without(o, o.says("dry january") ? "Dry January" : "Alcohol free", "alcohol", first: [
                .once("Buy a drink you like", "Heavy drinkers: see a doctor before stopping"), .once("Tell someone your plan"),
            ], note: "Empty evenings are the hard ones")
        },
        Trail("sugar", #"\b(quit|stop|give up|cut|less|reduce|no|without)\b.{0,16}\b(sugar|sweets|candy|soda|junk food|desserts?)\b|\bsugar free\b"#) { o in
            let thing = o.says("junk") ? "junk food" : o.says("soda") ? "soda" : "sugar"
            return without(o, thing == "junk food" ? "No junk food" : thing == "soda" ? "No soda" : "Less sugar", thing,
                           first: [.once("Move sweets out of sight")], note: "Have fruit ready for after dinner")
        },
        Trail("caffeine", #"\b(quit|stop|give up|cut|less|no|without|off)\b.{0,12}\b(caffeine|coffee|energy drinks?)\b|\bcaffeine free\b"#) { o in
            without(o, "No caffeine", o.says("coffee") ? "coffee" : "caffeine", first: [.once("Buy a decaf drink")], note: "Headaches usually ease in a week")
        },
        Trail("bedphone", #"\b(no|without|stop|quit)\b.{0,16}\bphone\b.{0,12}\bbed\b"#) { o in
            without(o, "Phone free bed", "phone in bed", first: [.once("Move your charger out", "Get a cheap alarm clock if you need one")])
        },
        Trail("phone", #"\b(quit|stop|delete|less|reduce|cut|limit|off|no|detox from)\b.{0,16}\b(social media|instagram|tiktok|twitter|facebook|youtube|reddit|snapchat|scrolling|screen time|phone)\b|\b(digital detox|screen time|doom ?scrolling)\b|\bphone less\b"#,
              veto: #"\b(followers?|subscribers?|views|channel|buy|new phone)\b"#) { o in
            let app = [("instagram", "Instagram"), ("tiktok", "TikTok"), ("twitter", "Twitter"), ("facebook", "Facebook"),
                       ("youtube", "YouTube"), ("reddit", "Reddit"), ("snapchat", "Snapchat")].first { o.says($0.0) }?.1
            return without(o, "Less scrolling", app ?? "scrolling",
                           first: [.once("Delete one app", "You can still use it on a computer")], note: "Put something better within reach")
        },
        Trail("nails", #"\b(stop|quit|no|without)\b.{0,6}\b(biting|bite) (my )?nails\b|\bnail biting\b"#) { o in
            without(o, "No nail biting", "biting", first: [.once("Trim and file your nails")], note: "Notice when your hand goes up")
        },
        Trail("spending", #"\bno (spend|spending|buy)\b|\b(spend less|stop (impulse )?(buying|spending|shopping)|no (online )?shopping)\b"#) { o in
            without(o, "No spending", "spending", first: [.once("Delete your saved cards")], note: "Bills and groceries don't count")
        },
        Trail("habit", #"^(stop|quit|no|no more|give up|less|cut out) (swearing|gambling|snoozing|complaining|gaming|porn|video games|fast food|takeout|gossiping)\b"#) { o in
            let thing = Pattern(#"\b(swearing|gambling|snoozing|complaining|gaming|porn|video games|fast food|takeout|gossiping)\b"#).first(in: o.words)?[1] ?? "it"
            return without(o, "No \(thing)", thing, first: [.once("Pick what to do instead")])
        },
        Trail("daysWithout", #"\b\d{1,3} days? (without|no|off)\b|\b(no|without) \w+ for \d+ days\b"#) { o in
            let thing = Pattern(#"\b(?:without|no|off) ([a-z]+)"#).first(in: o.words)?[1] ?? "it"
            return without(o, "No \(thing)", thing, first: [.once("Pick what to do instead")])
        },
    ]
}
