import Foundation

nonisolated extension Guide {
    static let readingTrails: [Trail] = [
        Trail("writebook", #"\b(write|writing|finish|publish|draft)\b.{0,24}\b(book|novel|memoir|screenplay|manuscript)\b"#, veto: #"\bread\b"#) { o in
            let thing = o.says("screenplay") ? "screenplay" : o.says("novel") ? "novel" : o.says("memoir") ? "memoir" : "book"
            let publish = o.says("publish")
            return Outline(name: "Your \(thing)", style: .ends, legs: [
                .once("Sum the story in a line"),
                .once("Outline it on one page", "It is allowed to change"),
                .often("Write 500 words", 120, o.pace(5), "Don't edit yet"),
                .often("Edit one chapter", 30, 3, "Read it out loud"),
                .often("Ask a reader for notes", 3, 1),
                .once(publish ? "Publish it" : "Finish the last page"),
            ])
        },
        Trail("read", #"\bread(ing)?\b.{0,20}\b(books?|novels?)\b|\b\d+ books\b|\bread (more|daily|every ?day|every (night|morning))\b|\bread for \d+\b|^read(ing)?$|\bread the (bible|quran|gita)\b"#,
              veto: #"\b(room|mind|lips|write)\b"#) { o in
            if let count = o.amount, count >= 1, o.unit == "books" || o.unit.isEmpty, o.says("book|novel") {
                let target = min(monthly(o, count), 1_000)
                return tally(o, unit: "books", target: target, first: .once("Pick your first book"), note: { left in
                    "About \(max(Int((left * 300 / Double(max(o.days, 1))).rounded()), 1)) pages a day"
                }) { $0 == 1 ? "Finish a book" : "Finish \($0) books" }
            }
            let holy = o.says("bible|quran|gita")
            return Outline(name: holy ? "Scripture" : "Read more", style: .fills, legs: [
                .once(holy ? "Read one page" : "Put a book by your bed"),
                .often("Read for 10 minutes", 21, o.pace(7), "Swap it for the last scroll of the day"),
                .often("Read for 20 minutes", 120, o.pace(7)),
            ])
        },
        Trail("blog", #"\b(blog\w*|newsletter|substack|write (online|articles?|essays?|posts?|every ?day|daily|more))\b"#) { o in
            Outline(name: o.says("newsletter|substack") ? "Newsletter" : o.says("blog") ? "Blog" : "Writing", style: .fills, legs: [
                .once("List ten things to write"),
                .often("Write for 30 minutes", 80, o.pace(3), "Draft first, fix later"),
                .often("Publish one post", 26, 1, "Short and done beats long and waiting"),
            ])
        },
    ]
}
