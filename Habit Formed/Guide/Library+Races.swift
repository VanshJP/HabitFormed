import Foundation

nonisolated extension Guide {
    private static let notARace = #"\b(save|savings|debt|users?|followers?|subscribers?|customers?|revenue|downloads?|steps|mrr|arr|money|earn|make|raise|invest|sales|views|dollars|salary|emergency)\b|[$€£]"#

    static let raceTrails: [Trail] = [
        Trail("triathlon", #"\b(triathlon|tri$|iron ?man|half iron ?man|sprint tri|70\.3)\b"#) { o in
            let long = o.says("iron ?man|70\\.3")
            return Outline(name: long ? (o.says("half|70") ? "Half Ironman" : "Ironman") : "Triathlon", style: .gentle, legs: [
                .once("Sign up for a race", "A short one first is a fine idea"),
                .often("Swim for 20 minutes", 12, 3, "Count breaks, then take fewer", health: .swim),
                .often("Ride for 45 minutes", 12, 3, health: .ride),
                .often("Run for 30 minutes", 12, 3, "Slow enough to talk", health: .run),
                .often(long ? "Ride 2 hours, then run" : "Ride, then run", long ? 24 : 10, 3, "Legs feel odd at first, that passes"),
                .once("Race the triathlon"),
            ])
        },
        Trail("half", #"\b(half marathon|half mary|13\.1|21 ?k|21\.1)\b|\b(run|do|finish|race) a half$"#) { o in
            Outline(name: "Half marathon", style: .gentle, legs: [
                .once("Pick your race"),
                .often("Run 2 miles", 12, 3, "Slow enough to talk", health: .run, most: 24),
                .often("Run 3 miles", 12, 3, "Make one a week a little longer", health: .run, most: 24),
                .often("Run 4 miles", 12, 3, "Stretch the weekly long run to 6", health: .run, most: 24),
                .often("Run 5 miles", 12, 3, "Stretch the weekly long run to 8", health: .run, most: 24),
                .often("Run 6 miles", 9, 3, "Long run of 10, then ease off", health: .run, most: 18),
                .once("Run the half marathon", health: .run),
            ])
        },
        Trail("marathon", #"\b(marathon|26\.2|42 ?k)\b"#,
              veto: #"\b(movie|film|netflix|tv|show|gaming|study|ultra|read|half|watch|binge)\b"#) { o in
            Outline(name: "Marathon", style: .gentle, legs: [
                .once("Pick your race"),
                .often("Run 3 miles", 16, 4, "Slow enough to talk", health: .run, most: 40),
                .often("Run 5 miles", 16, 4, "Make one a week a little longer", health: .run, most: 40),
                .often("Run 6 miles", 16, 4, "Stretch the weekly long run to 12", health: .run, most: 40),
                .often("Run 8 miles", 16, 4, "Long runs of 16 to 20, then ease off", health: .run, most: 40),
                .once("Run the marathon", health: .run),
            ])
        },
        Trail("10k", #"\b10 ?(k|km|kilometers?)\b"#, veto: notARace) { o in
            Outline(name: "10k", style: .gentle, legs: [
                .once("Lay out your running shoes"),
                .often("Run and walk 25 minutes", 9, 3, "Walk before you have to", health: .run),
                .often("Run 3 miles", 12, 3, "Slow enough to talk", health: .run),
                .often("Run 4 miles", 9, 3, health: .run),
                .often("Run 5 miles", 6, 3, health: .run),
                .once("Run the 10k", health: .run),
            ])
        },
        Trail("5k", #"\b5 ?(k|km|kilometers?)\b|\bcouch to 5\b|\b(start|learn to) (run|running|jog|jogging)\b|\brun (a|my first) (mile|3 miles)\b"#, veto: notARace) { o in
            let mile = o.says("mile$") && !o.says("5 ?k")
            return Outline(name: mile ? "A mile" : o.says("5 ?(k|km)|couch") ? "5k" : "Running", style: .gentle, legs: [
                .once("Walk fast for 10 minutes", health: .walk),
                .often("Run 1, walk 2, 8 times", 9, 3, "A day off in between is part of it", health: .run),
                .often("Run 3, walk 1, 6 times", 9, 3, health: .run),
                .often("Run 15 minutes nonstop", mile ? 3 : 6, 3, "Slow is fine", health: .run),
            ] + (mile ? [.once("Run a mile", health: .run)] : [
                .often("Run 2.5 miles", 6, 3, health: .run),
                .once("Run the 5k", health: .run),
            ]))
        },
    ]
}
