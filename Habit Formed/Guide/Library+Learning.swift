import Foundation

nonisolated extension Guide {
    private static let languages = "spanish|french|german|italian|japanese|korean|mandarin|chinese|cantonese|portuguese|arabic|russian|hindi|gujarati|punjabi|urdu|tamil|hebrew|greek|dutch|swedish|polish|turkish|vietnamese|thai|latin|sign language|asl|english"
    private static let instruments = "guitar|piano|drums?|violin|ukulele|bass|saxophone|sax|flute|cello|trumpet|clarinet|banjo|harmonica|keyboard|tabla"
    private static let codes = "code|coding|programming|python|javascript|swift|swiftui|java|rust|html|sql|web dev\\w*|software"

    static let learningTrails: [Trail] = [
        Trail("language", "\\b(learn|speak|study|practi[cs]e|improve|get fluent in|fluent in|conversational)\\b.{0,16}\\b(\(languages)|(a )?(new )?language)\\b|^(\(languages))$|\\b(\(languages)) (fluently|fluency)\\b|\\bduolingo\\b") { o in
            let name = Pattern("\\b(\(languages))\\b").first(in: o.words).map { $0[1] == "asl" ? "ASL" : $0[1].capitalized } ?? "A language"
            return Outline(name: name, style: .fills, legs: [
                .once("Learn hello and thanks"),
                .often("Learn 10 words", 40, o.pace(5), "Say them out loud"),
                .often("Listen for 15 minutes", 60, o.pace(4), "Shows and podcasts count"),
                .often("Talk with someone", 50, o.pace(3), "Mistakes are the lesson"),
            ])
        },
        Trail("instrument", "\\b(learn|play|practi[cs]e|master)\\b.{0,20}\\b(\(instruments)|an instrument)\\b|\\b(\(instruments)) lessons\\b|\\blearn to sing\\b|\\bsinging\\b") { o in
            let found = Pattern("\\b(\(instruments))\\b").first(in: o.words)?[1]
            let sing = o.says("sing")
            let name = sing ? "Singing" : found.map { $0.prefix(1).uppercased() + $0.dropFirst() } ?? "Music"
            return Outline(name: name, style: .fills, legs: [
                .once(sing ? "Sing one whole song" : "Put it where you see it", sing ? "" : "Borrow one if you don't own it"),
                .often(sing ? "Sing for 10 minutes" : "Practice for 10 minutes", 30, o.pace(5), "Slow and right beats fast and sloppy"),
                .often(sing ? "Learn part of a new song" : "Work on one song you love", 100, o.pace(4)),
                .often("Play it for someone", 6, 1),
            ])
        },
        Trail("code", "\\b(learn|study|get (good|better) at|practi[cs]e|teach myself)\\b.{0,16}\\b(\(codes))\\b|\\b(days of code|leetcode|coding bootcamp|learn to program)\\b") { o in
            Outline(name: o.says("python") ? "Python" : o.says("swift") ? "Swift" : o.says("javascript") ? "JavaScript" : "Code", style: .fills, legs: [
                .once("Run one line of code"),
                .often("Do one lesson", 30, o.pace(4), "Type it yourself, no pasting"),
                .often("Build something tiny", 40, o.pace(4), "Something you would use"),
                .often("Work on your own project", 60, o.pace(3), "Stuck for an hour? Ask someone"),
            ])
        },
        Trail("art", #"\b(draw(ing)?|sketch(ing)?|paint(ing|ings)?|watercolou?rs?|illustrat\w*)\b"#,
              veto: #"\b((draw|sketch|paint) \d+ \w+|paint (the|my) (house|room|wall|fence|bedroom|kitchen|deck)|draw up|drawer|draw blood)\b"#) { o in
            let paint = o.says("paint|water")
            return Outline(name: paint ? "Painting" : "Drawing", style: .fills, legs: [
                .once("Draw what's in front", "Five minutes, no erasing"),
                .often("Sketch for 15 minutes", 30, o.pace(4), "Draw what you see, not what you know"),
                .often(paint ? "Paint for 45 minutes" : "Finish one drawing", 40, o.pace(paint ? 2 : 3), "Copying good work is how you learn"),
                .often("Show one piece to someone", 6, 1),
            ])
        },
        Trail("swim", #"\b(swim(ming)?)\b"#, veto: #"\b(sharks?|pool (install|build)|suit|swim lessons for)\b"#) { o in
            let learn = o.says("learn")
            return Outline(name: learn ? "Swim" : o.says("mile") ? "Swim a mile" : "Swimming", style: o.says("mile|laps non") ? .gentle : .fills, legs: [
                .once(learn ? "Book a swim lesson" : "Find a pool to swim in"),
                .often(learn ? "Practice floating" : "Swim for 20 minutes", 12, o.pace(2), "Breathe out under water", health: .swim),
                .often("Swim 10 lengths with rests", 16, o.pace(3), health: .swim),
                .often("Swim 20 lengths nonstop", 24, o.pace(3), health: .swim),
            ] + (o.says("mile") ? [.once("Swim a mile", health: .swim)] : []))
        },
        Trail("exam", #"\b(pass(ing)?|study(ing)? for|ace|take|prep\w* for)\b.{0,30}\b(exams?|test|certification|finals|bar|boards|mcat|lsat|sat|act|gre|gmat|cpa|cfa|pmp|nclex|licen[cs]e|driving|drivers)\b|\b(mcat|lsat|cpa exam|bar exam|get certified|certification|drivers licen[cs]e)\b"#,
              veto: #"\b(test drive|blood test|medical|pass the salt|bar with)\b"#) { o in
            let code = Pattern(#"\b(mcat|lsat|sat|gre|gmat|cpa|cfa|pmp|nclex|aws)\b"#).first(in: o.words)?[1].uppercased()
            let driving = o.says("driv|licen")
            if driving, o.says("driv") {
                return Outline(name: "License", style: .ends, legs: [
                    .once("Book your test date"),
                    .often("Study the rules 15 min", 15, 4),
                    .often("Drive for 30 minutes", 24, 3, "Practice what makes you nervous"),
                    .once("Take the driving test"),
                ])
            }
            return Outline(name: code ?? (o.says("\\bbar\\b") ? "Bar exam" : o.says("certif") ? "Certification" : "The exam"), style: .ends, legs: [
                .once("Book the exam date", "A date makes it real"),
                .once("List the topics it covers"),
                .often("Study one topic", 60, o.pace(4), "Close the book and recall it"),
                .often("Do 20 practice questions", 30, o.pace(3), "Go over every miss"),
                .often("Take a full practice test", 4, 1, "Time it like the real one"),
                .once("Sit the exam"),
            ])
        },
        Trail("cook", #"\b(learn(ing)? (to )?cook\w*|cook(ing)? (more|at home|better|dinner|meals)|home ?cook\w*|meal prep\w*|cook for)\b|^cook(ing)?$"#) { o in
            Outline(name: "Cooking", style: .fills, legs: [
                .once("Pick this week's recipe"),
                .often("Cook a dinner at home", 30, o.pace(3), "Read the whole recipe first"),
                .often("Try a new recipe", 26, 1),
            ])
        },
    ]
}
