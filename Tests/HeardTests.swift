import Foundation
import Testing
@testable import Habit_Formed

/// Sentences the parser was built against.
struct HeardTests {
    nonisolated static let four: [(String, String)] = [
        ("finished a book, ran this morning and weighed 178", "books+1 half weight=178"),
        ("I finished a book ran this morning and weighed 178", "books+1 half weight=178"),
        ("ran", "half"), ("I ran today", "half"), ("went for a run", "half"), ("went jogging this morning", "half"),
        ("ran 6 miles", "half"), ("ran twice", "half*2"), ("did two runs", "half*2"), ("ran a couple of times", "half*2"),
        ("ran yesterday", "half@1"), ("ran on Sunday", "half@2"), ("I ran last Tuesday", "half@7"),
        ("yesterday I ran and read", "books@1 half@1"), ("ran and weighed 178 yesterday", "half@1 weight=178@1"),
        ("ran yesterday and weighed 178 this morning", "half@1 weight=178"),
        ("finished a book", "books+1"), ("I finished two books", "books+2"), ("finished a couple of books", "books+2"),
        ("read a book", "books+1"), ("finished my book", "books+1"), ("read for half an hour", "books"),
        ("read for 20 minutes", "books"), ("read 30 pages", "books"), ("I'm on 14 books", "books=14"),
        ("almost finished my book", "-"), ("started a new book", "-"),
        ("weighed 178", "weight=178"), ("I weighed in at 177.5", "weight=177.5"), ("I'm 178", "weight=178"),
        ("178", "weight=178"), ("one seventy eight", "weight=178"), ("one seventy eight point five", "weight=178.5"),
        ("the scale said 179", "weight=179"), ("stepped on the scale", "-"), ("that makes twelve books", "books=12"),
        ("dipped into savings for 200", "savings-200"), ("moved 50 bucks to savings actually it was 75", "savings+75"),
        ("stashed another hundred in savings", "savings+100"), ("a hundred bucks went into savings", "savings+100"),
        ("my son has been running", "-"), ("went running two separate times", "half*2"), ("ran on christmas", "half@4"), ("ran the day after Christmas", "half@3"), ("ran on new year's day", "half@362"), ("I didn't run, undo that", "undo:half"), ("weighed myself, 176 pounds", "weight=176"),
        ("I lost 2 pounds", "weight=178"), ("weighed one hundred and seventy eight", "weight=178"),
        ("walked for 30 minutes", "weight"), ("went for a walk", "weight"), ("cooked dinner at home", "weight/cook"),
        ("saved $200", "savings+200"), ("put away $250", "savings+250"), ("moved a hundred bucks to savings", "savings+100"),
        ("put fifty dollars aside", "savings+50"), ("I saved some money", "savings"), ("savings is at $1,500", "savings=1500"),
        ("saved $1.5k", "savings+1500"), ("moved money to savings", "savings"),
        ("I didn't run", "-"), ("I didn't run today", "-"), ("I'll run tomorrow", "-"), ("I'm going to run later", "-"),
        ("thinking about running", "-"), ("I need to weigh myself", "-"), ("skipped my run", "-"),
        ("haven't read anything", "-"), ("I didn't run or read", "-"), ("I didn't run, read, or save", "-"),
        ("didn't run but I read for a bit", "books"), ("I'll run later, weighed 178", "weight=178"),
        ("should I run?", "-"), ("I forgot to move money", "-"), ("I want to run today", "-"),
        ("I want to run a marathon", "wish"), ("I'd like to learn Spanish", "wish"), ("new goal: climb Mount Fuji", "wish"),
        ("my goal is to get to 165 pounds", "wish"),
        ("undo", "undo"), ("take back the run", "undo:half"), ("scratch that", "undo"), ("remove the book", "undo:books"),
        ("um, I had lunch with a friend", "?"), ("it was a great day", "-"), ("fed the cat", "- ?"),
        ("ran this morning and fed the cat", "half ?"), ("", "-"),
    ]

    nonisolated static let many: [(String, String)] = [
        ("meditated", "meditate"), ("I meditated for ten minutes", "meditate"), ("did my duolingo", "spanish"),
        ("practiced Spanish", "spanish"), ("learned 10 new Spanish words", "spanish"), ("called my parents", "call"),
        ("called home", "call"), ("phoned mom", "call"), ("had lunch with mom", "- ?"),
        ("no sugar today", "sugar"), ("didn't have any sugar", "sugar"), ("skipped dessert", "sugar"),
        ("sugar free day", "sugar"), ("I had dessert", "-"), ("didn't drink", "alcohol"), ("stayed sober", "alcohol"),
        ("had a beer", "-"), ("went to the gym", "gym"), ("lifted weights", "gym"), ("hit the gym twice", "gym*2"),
        ("did some pull ups", "pullups"), ("swam laps", "swim/swim"), ("went swimming", "swim/swim"),
        ("booked a swim lesson", "swim"), ("booked a guide for Rainier", "rainier"), ("booked a guide", "rainier"),
        ("hiked with my pack", "rainier/hike"), ("practiced guitar", "guitar"), ("played guitar for half an hour", "guitar"),
        ("posted a video", "videos+1"), ("uploaded two videos", "videos+2"), ("wrote 500 words", "novel+500"),
        ("journaled", "journal"), ("wrote in my journal", "journal"), ("did yoga", "yoga"), ("stretched", "yoga"),
        ("drank a bottle of water", "water"), ("cooked a new recipe", "cooking"), ("took my passport photo", "passport"),
        ("mailed the passport form", "passport/fill"), ("I have 400 users", "users=400"), ("got 3 new users", "users=343"),
        ("we're at 512 users now", "users=512"), ("a new user signed up", "users=341"), ("body fat is 21.4 percent", "fat=21.4"),
        ("twenty one point four percent", "fat=21.4"), ("ran 3 miles toward my 500", "miles+3"),
        ("finished a book and meditated", "books+1 meditate"), ("put the phone outside the bedroom", "phone"),
        ("talked with someone in Spanish", "spanish/talk"), ("moved $100 to savings", "savings+100"),
        ("read a book, did yoga, and called home", "books+1 call yoga"),
        ("I didn't go to the gym but I did meditate", "meditate"),
    ]

    /// Sentence, goal on screen, goal of the last number, what is wanted. From
    /// trying a mock of it on people.
    nonisolated static let tried: [(String, String?, String?, String)] = [
        ("190", "bench", nil, "bench=190"), ("190", "weight", nil, "weight=190"), ("190", nil, nil, "- ?"),
        ("190", "meditate", nil, "- ?"), ("182 pounds", "bench", nil, "bench=182"),
        ("I ran two miles", nil, nil, "half"), ("ran twice", nil, nil, "half*2"),
        ("I ran two miles and I want to stop eating sugar", nil, nil, "half wish"),
        ("I want to learn to swim, weighed 181", nil, nil, "weight=181 wish"),
        ("my weight is one seventy eight point six", nil, nil, "weight=178.6"),
        ("one seventy nine point two", "weight", nil, "weight=179.2"),
        ("bench press 190, weigh in 182", nil, nil, "bench=190 weight=182"),
        ("weighed 178, no, 185", nil, nil, "weight=185"), ("weighed 178 sorry I meant 179.2", nil, nil, "weight=179.2"),
        ("bench 190, actually 195", nil, nil, "bench=195"), ("no, 185", nil, "weight", "weight=185"),
        ("I meant 179.2", nil, "weight", "weight=179.2"), ("make that 187", "weight", "bench", "bench=187"),
        ("no, 185", nil, nil, "- ?"), ("weighed 182 not 180", nil, nil, "weight=182"),
        ("weighed myself, 182", "bench", nil, "weight=182"),
    ]

    @Test(arguments: tried) func asTried(_ said: String, _ focus: String?, _ last: String?, _ expected: String) {
        let got = HeardFixtures.read(said, HeardFixtures.lifter, focus: focus, last: last)
        #expect(got == expected, "FAIL tried «\(said)» focus \(focus ?? "none") want \(expected) got \(got)")
    }

    /// From a review of how people would speak to it. Sentence, goal on screen, wanted.
    nonisolated static let reviewed: [(String, String?, String)] = [
        ("undo the book, I didn't finish it", nil, "undo:books"), ("I didn't finish it, undo the book", nil, "undo:books"),
        ("I saved two hundred dollars", nil, "savings+200"), ("I want to stop smoking", nil, "wish"),
        ("I did it", "meditate", "meditate"), ("done", "half", "half"), ("done", nil, "- ?"),
        ("same as yesterday", "weight", "weight=180"), ("no change", "bench", "bench=185"), ("no change", "weight", "weight=180"),
        ("I didn't stretch today", nil, "-"), ("oh wait I didn't actually run, undo that", nil, "undo:half"),
        ("scratch that last one", nil, "undo"),
    ]

    @Test(arguments: reviewed) func asReviewed(_ said: String, _ focus: String?, _ expected: String) {
        let climbs = HeardFixtures.four + [HeardFixtures.bench, HeardFixtures.many[7]]
        let got = HeardFixtures.read(said, climbs, focus: focus)
        #expect(got == expected, "FAIL reviewed «\(said)» focus \(focus ?? "none") want \(expected) got \(got)")
    }

    @Test(arguments: ["I ran two miles", "weighed 178", "undo", "done", "run a marathon"])
    func whileAskingForAGoalAllIsAWish(_ said: String) {
        #expect(HeardFixtures.read(said, HeardFixtures.four, mode: .newGoal) == "wish")
    }

    /// With no steps to its name a number is set, or moved, by what was said.
    nonisolated static let plainly: [(String, String)] = [
        ("weighed 178", "weight=178"), ("I lost 2 pounds", "weight=178"), ("stepped on the scale", "-"),
        ("I have 400 users", "users=400"), ("got 3 new users", "users=343"), ("we're at 512 users now", "users=512"),
        ("saved $200", "savings=1400"), ("savings is at $1,500", "savings=1500"), ("dipped into savings for 200", "savings=1000"),
        ("saved $200 and moved another $50 to savings", "savings=1450"), ("wrote 500 words", "novel=18000"),
        ("lifted", "gym"), ("lifted for 30 minutes", "gym"), ("went to the gym twice", "gym*2"), ("made a TikTok", "tiktok"),
        ("lifted and weighed 178", "gym weight=178"), ("created two TikToks and got 10 new users", "tiktok*2 users=350"),
        ("cooked dinner", "- ?"),
    ]

    @Test(arguments: plainly) func aNumberWithNoSteps(_ said: String, _ expected: String) {
        let got = HeardFixtures.read(said, HeardFixtures.plain)
        #expect(got == expected, "FAIL plain «\(said)» want \(expected) got \(got)")
    }

    @Test func aLegThatIsTheBookItself() {
        let goal = HeardFixtures.goal("Read 24 books", "24 books", 0, unit: "books", target: 24, now: 9, [
            HeardFixtures.leg("Finish a book", 15, 1, gate: 24, adds: 1),
        ])
        #expect(HeardFixtures.read("read for 20 minutes", [goal]) == "-")
        #expect(HeardFixtures.read("finished a book", [goal]) == "books+1")
    }

    /// A step said back is that step, though it has a number and "users" in it.
    @Test func aStepWithANumberInIt() {
        let goal = HeardFixtures.goal("Get my app to 10,000 users", "10,000 users", 0, unit: "users", target: 10_000, now: 340, [
            HeardFixtures.leg("Ship one thing users asked for", 30, 2, gate: 1_000), HeardFixtures.leg("Ask users to invite one", 30, 2, gate: 10_000),
        ])
        #expect(HeardFixtures.read("shipped one thing users asked for", [goal]) == "users")
        #expect(HeardFixtures.read("ran 4 miles and shipped one thing users asked for", [HeardFixtures.half, goal]) == "half users")
        #expect(HeardFixtures.read("got one new user", [goal]) == "users=341")
        #expect(HeardFixtures.read("we have 512 users", [goal]) == "users=512")
    }

    /// "Log this goal": asked how many now, the answer is the total.
    @Test func theLogRule() {
        let words = HeardFixtures.many.first { $0.name == "Novel" }!
        func rule(_ climb: Climb, _ amount: Double?) -> String {
            switch LogRule.entry(climb, amount: amount, date: HeardFixtures.today, calendar: HeardFixtures.calendar) {
            case .ask: "ask"
            case .entry(let entry): HeardFixtures.render(Heard(entries: [entry]), [climb])
            }
        }
        for climb in HeardFixtures.plain.prefix(4) { #expect(rule(climb, nil) == "ask" && rule(climb, 300) == HeardFixtures.key(climb) + "=300") }
        #expect(rule(HeardFixtures.plain[4], nil) == "gym")
        #expect(rule(words, nil) == "ask")
        #expect(rule(words, 18_000) == "novel=18000")
        #expect(rule(HeardFixtures.weight, nil) == "ask")
        #expect(rule(HeardFixtures.weight, 178) == "weight=178")
        #expect(rule(HeardFixtures.books, nil) == "books+1")
        #expect(rule(HeardFixtures.books, 2) == "books+2")
        #expect(rule(HeardFixtures.savings, nil) == "savings")
        #expect(rule(HeardFixtures.savings, 250) == "savings+250")
        #expect(rule(HeardFixtures.half, nil) == "half")
    }

    @Test(arguments: four) func withFourGoals(_ said: String, _ expected: String) {
        let got = HeardFixtures.read(said, HeardFixtures.four)
        #expect(expected == "?" || got == expected, "FAIL four «\(said)» want \(expected) got \(got)")
    }

    @Test(arguments: many) func withManyGoals(_ said: String, _ expected: String) {
        let got = HeardFixtures.read(said, HeardFixtures.many)
        #expect(got == expected, "FAIL many «\(said)» want \(expected) got \(got)")
    }
}
