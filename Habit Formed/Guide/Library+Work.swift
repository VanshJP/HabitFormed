import Foundation

nonisolated extension Guide {
    static let workTrails: [Trail] = [
        Trail("promotion", #"\b(promot(ed|ion)|get a (pay )?raise|a raise at|pay raise|salary increase|make (senior|manager|partner|director))\b"#) { o in
            let raise = o.says("raise|salary")
            return Outline(name: raise ? "A raise" : "Promotion", style: .ends, legs: [
                .once("Write your last 3 wins"),
                .once("Ask what it takes", "Get the answer in writing"),
                .often("Work on the gap they named", 40, o.pace(3)),
                .often("Note one win this week", 26, 1),
                .once(raise ? "Ask for the raise" : "Ask for the promotion"),
            ])
        },
        Trail("job", #"\b(get|find|land|getting|finding|start|switch)\b.{0,24}\b(job|internship|role|career|position|gig)\b|\b(new job|dream job|job hunt\w*|change careers?)\b"#,
              veto: #"\b(quit|better at my job|side gig)\b"#) { o in
            let intern = o.says("intern")
            return Outline(name: intern ? "Internship" : "New job", style: .ends, legs: [
                .once("Write the job you want"),
                .once("Update your resume", "One page, results over duties"),
                .often("Message someone doing it", 12, o.pace(2), "Ask for advice, not a job"),
                .often("Apply to one good fit", 48, o.pace(4), "Tailor the top third"),
                .often("Practice an answer", 12, o.pace(3), "Out loud"),
                .once("Sign the offer"),
            ])
        },
        Trail("launch", #"\b(launch(ing)?|ship(ping)?|release|publish|build(ing)?|make|finish|create|start(ing)?)\b.{0,30}\b(app|game|website|web site|product|saas|podcast|youtube channel|channel|online (store|shop|course)|etsy|side project|mvp|album|course)\b"#,
              veto: #"\b(learn|clean|delete)\b"#) { o in
            if o.says("podcast|channel") {
                let pod = o.says("podcast")
                return Outline(name: pod ? "Podcast" : "Channel", style: .fills, legs: [
                    .once("List ten episode ideas"),
                    .once("Record two test minutes", "A phone is enough to start"),
                    .often("Record one episode", 40, 1, "Done beats polished"),
                    .often("Edit and publish one", 40, 1, "Same day each week"),
                ])
            }
            if o.says("album") {
                return Outline(name: "Album", style: .ends, legs: [
                    .once("Pick the song to finish first"),
                    .often("Write for 30 minutes", 80, 4),
                    .often("Record one song", 10, 1),
                    .often("Mix one song", 10, 1),
                    .once("Release the album"),
                ])
            }
            let noun = Pattern(#"\b(app|game|website|web site|product|saas|store|shop|course|side project|mvp)\b"#).first(in: o.words)?[1] ?? "product"
            let name = ["app": "App", "game": "Game", "website": "Website", "web site": "Website", "store": "Shop", "shop": "Shop", "course": "Course"][noun] ?? "Launch"
            return Outline(name: name == "Launch" ? "Launch" : "\(name) launch", style: .ends, legs: [
                .once("Write what it does"),
                .once("Sketch a small version", "Cut it in half, then cut again"),
                .often("Build one small piece", 60, o.pace(4), "Finish it before starting another"),
                .often("Show it to one person", 8, 2, "Watch, don't explain"),
                .often("Fix what tripped them up", 12, 4),
                .once("Launch it"),
            ])
        },
        Trail("business", #"\b(start(ing)?|open(ing)?|launch(ing)?|build(ing)?|grow(ing)?)\b.{0,24}\b(business|company|startup|start up|side hustle|llc|agency|shop|bakery|cafe|coffee shop|restaurant|food truck|brand|studio|salon|gym of my own)\b|\b(side hustle|my own business)\b"#) { o in
            Outline(name: o.says("side hustle") ? "Side hustle" : o.says("bakery") ? "Bakery" : o.says("cafe|coffee") ? "Coffee shop" : "Business", style: .ends, legs: [
                .once("Write the problem"),
                .often("Talk to a customer", 15, o.pace(3), "Ask what they pay for today"),
                .often("Make a rough first version", 16, o.pace(3)),
                .often("Ask someone to pay for it", 24, o.pace(3), "A yes with money is the real test"),
                .once("Register the business"),
                .often("Do one thing for a sale", 60, o.pace(4)),
            ])
        },
    ]
}
