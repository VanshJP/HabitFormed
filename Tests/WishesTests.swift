import Foundation
import Testing
@testable import Habit_Formed

/// Goals said out loud: what the on-device model wrote down, as it did, held
/// against what was said.
@MainActor @Suite struct WishesTests {
    /// What was said, what the model answered, and what is made of it. Nil when
    /// nothing was asked for.
    nonisolated static let answers: [(String, String, [String]?)] = [
        ("I want to lose twenty pounds by June and to do that I'm gonna lift twice a week and walk every day",
         "Lose twenty pounds by June  \nLift twice a week  \nWalk every day", ["Lose twenty pounds by June", "Lift twice a week", "Walk every day"]),
        ("call my mom every week and also save five thousand dollars", "call my mom every week\nsave five thousand dollars", ["Call my mom every week", "Save five thousand dollars"]),
        ("okay so I wanna save up like ten grand for a house by next December", "Save $10,000 for a house by next December.", ["Save $10,000 for a house by next December"]),
        ("I ran four miles this morning", "NONE", nil), ("what's the weather like tomorrow", "None.", nil), ("never mind", "NONE", nil),
        // An afterthought of its own.
        ("run a half marathon in May", "run a half marathon in May\nNONE", ["Run a half marathon in May"]),
        // Cut in two where it was one.
        ("learn Spanish before our trip to Mexico in October", "learn Spanish before\nour trip to Mexico in October", ["Learn Spanish before our trip to Mexico in October"]),
        ("learn Spanish before our trip to Mexico in October", "learn Spanish\nbefore our trip to Mexico in October", ["Learn Spanish before our trip to Mexico in October"]),
        // "Reach" says no more than the number does.
        ("I want to get my app to 10,000 users no wait make it 20,000", "Reach 20,000 users", ["Reach 20,000 users"]),
        ("My goals are 180 pounds by July and 12% body fat by September", "Reach 180 pounds by July   \nReach 12% body fat by September",
         ["Reach 180 pounds by July", "Reach 12% body fat by September"]),
        // Only the number or the day was left of it.
        ("I want to weigh 170 by summer and run a half marathon in October", "170\nOctober\nNONE", ["Weigh 170 by summer", "Run a half marathon in October"]),
        ("I need to weigh 170 by summer and hit the gym four days a week to help with that", "170  \nfour days a week",
         ["Weigh 170 by summer", "Hit the gym four days a week"]),
        // Its day was lost, or how often.
        ("I want to lose 20 pounds by June and to do that I'm gonna lift twice a week", "Lose 20 pounds\nLift twice a week", ["Lose 20 pounds by June", "Lift twice a week"]),
        ("learn Spanish before our trip to Mexico in October", "learn Spanish", ["Learn Spanish before our trip to Mexico in October"]),
        ("Post 3 times a week on Instagram", "Post on Instagram", ["Post 3 times a week on Instagram"]),
        // The goal comes before what is for it.
        ("I want to get to 5,000 followers and to get there I'm going to post every day", "post every day\nget to 5,000 followers", ["Get to 5,000 followers", "Post every day"]),
        ("I want to get my app to 10,000 users and to do that I'm gonna post about my app every day", "Reach 10,000 users\nPost about my app every day",
         ["Reach 10,000 users", "Post about my app every day"]),
        // The same thing to do is not the same goal.
        ("I actually want to run a marathon in May and run every day", "Run a marathon in May\nRun every day", ["Run a marathon in May", "Run every day"]),
        ("run a marathon in May, hit the gym twice a week and run every day", "Run a marathon in May\nHit the gym twice a week\nRun every day",
         ["Run a marathon in May", "Hit the gym twice a week", "Run every day"]),
        ("I actually want to read 12 books and read 3 times a week", "Read 12 books\nRead 3 times a week", ["Read 12 books", "Read 3 times a week"]),
        // It began at the number, and lost what it is about.
        ("I want to weigh 170 by summer and to do that I'm gonna hit the gym four days a week", "170 by summer\nhit the gym four days a week",
         ["Weigh 170 by summer", "Hit the gym four days a week"]),
        ("I want to save up like $10,000 for a house", "$10,000 for a house", ["Save up like $10,000 for a house"]),
        // A change of mind is one goal.
        ("swim twice a week no actually three times a week", "swim twice a week\nswim three times a week", ["Swim three times a week"]),
        ("get my app to 10,000 users no wait make it 20,000", "Get my app to 10,000 users\nMake it 20,000 users", ["Get my app to 20,000 users"]),
        ("run a marathon in May no wait in June", "Run a marathon in May\nRun a marathon in June", ["Run a marathon in June"]),
        ("lose 20 pounds no wait 25 pounds and lift twice a week", "Lose 20 pounds\nLose 25 pounds\nLift twice a week", ["Lose 25 pounds", "Lift twice a week"]),
    ]

    @Test(arguments: answers) func whatWasAskedFor(_ said: String, _ answer: String, _ goals: [String]?) {
        #expect(Wishes.read(answer, of: said)?.goals == goals)
    }

    /// Words and numbers nobody said. With nothing else to go by it is what they
    /// said, whole.
    nonisolated static let made: [(String, String)] = [
        ("I'd like to get to the point where I can do ten pull ups", "Perform ten pull ups."),
        ("quit vaping", "stop vaping"),
        ("I really need to start going to bed earlier", "Go to bed 30 minutes earlier every night for 60 days."),
        ("I'm trying to get to 15% body fat and I'm at 22 right now", "- Lose 7 percent body fat"),
    ]

    @Test(arguments: made) func nothingIsPutInTheirMouth(_ said: String, _ answer: String) {
        #expect(Wishes.read(answer, of: said) == Wishes(goals: [said]))
    }

    /// Without the model, or when it is late.
    nonisolated static let alone: [(String, [String])] = [
        ("I want to weigh 170 by summer and to do that I'm gonna hit the gym four days a week", ["Weigh 170 by summer", "Hit the gym four days a week"]),
        ("I want to lose 20 pounds by June and to do that I'm gonna lift twice a week and walk every day", ["Lose 20 pounds by June", "Lift twice a week", "Walk every day"]),
        ("I want to weigh 170 by summer and run a half marathon in October", ["Weigh 170 by summer", "Run a half marathon in October"]),
        ("Call my mom every week and also save $5,000", ["Call my mom every week", "Save $5,000"]),
    ]

    @Test(arguments: alone) func theRulesPartWhatIsPlain(_ said: String, _ goals: [String]) { #expect(Wishes.parted(said).goals == goals) }

    @Test(arguments: ["read and journal every day", "climb Mount Rainier and Mount Hood", "read 10 books and 5 papers", "drink more water and floss every night",
                      "save $5,000 for a trip to Italy and Spain by June", "I'm trying to get to 15% body fat and I'm at 22 right now", "run a marathon in May no wait in June"])
    func whatMayBeOneIsOne(_ said: String) { #expect(Wishes.parted(said) == Wishes(goals: [said])) }

    @Test func oneMadeUpAmongTheirsIsLeftOut() {
        #expect(Wishes.read("floss every night\nDrink 8 glasses of water", of: "drink more water and floss every night")?.goals == ["Floss every night"])
    }

    @Test func theOthersAreForTheFirst() throws {
        #expect(Wishes.read("Weigh 170 by summer\nHit the gym four days a week", of: "I need to weigh 170 by summer and hit the gym four days a week to help with that")?.areForFirst == true)
        #expect(Wishes.read("drink more water\nfloss every night", of: "drink more water and floss every night")?.areForFirst == false)
        let wishes = Wishes(goals: ["Weigh 170", "Lift", "Walk"], areForFirst: true)
        let weight = Climb(title: "Weigh 170", name: "170 lb", startsOn: .now, summitOn: .now, number: .init(unit: "lb", start: 190, target: 170), legs: [])
        let rest = try #require(wishes.rest(after: weight))
        #expect(rest == Wishes(goals: ["Lift", "Walk"], partOf: weight.id, place: 2))
        #expect(rest.rest(after: nil) == Wishes(goals: ["Walk"], partOf: weight.id, place: 3))
        #expect(wishes.standing == "Goal 1 of 3" && rest.standing == "Goal 2 of 3" && Wishes(goals: ["Lift"]).standing == nil)
        #expect(wishes.rest(after: nil)?.partOf == nil && Wishes(goals: ["Lift"]).rest(after: weight) == nil)
        // It waits for the app to be open, as it was.
        #expect(Wishes(saved: rest.saved) == rest && Wishes(saved: "") == nil)
    }

    // MARK: - When to ask, and when it is over

    @Test func whatMayBeAWishIsAsked() {
        let parser = HeardParser(HeardFixtures.four, date: HeardFixtures.today, calendar: HeardFixtures.calendar)
        #expect(parser.mayBeWish("start meditating every day") && parser.mayBeWish("I'm gonna start flossing"))
        for said in ["178", "done", "I didn't run", "I'm going to run later today", "my wife ran a marathon", "My wife wants to run a marathon"] { #expect(!parser.mayBeWish(said), "\(said)") }
    }

    /// A pause in the middle of saying something is not the end of it.
    @Test(arguments: ["I want to", "I want to lose 20 pounds by", "Ran this morning and", "my goal is", "I weighed", "um"])
    func aSentenceThatTrailsOffIsWaitedFor(_ words: String) { #expect(Pause.seconds(after: words, isGoal: false) == Pause.trailing) }

    @Test func aWishIsGivenLongerThanALog() {
        #expect(Pause.seconds(after: "Ran this morning and weighed 178", isGoal: false) == Pause.finished)
        #expect(Pause.seconds(after: "I want to lose 20 pounds by June", isGoal: false) == Pause.wishing)
        #expect(Pause.seconds(after: "lose 20 pounds by June", isGoal: true) == Pause.wishing)
    }

    @Test func threeOrFourTimesAWeekIsOffItsName() {
        let plan = Guide.goal("Hit the gym three or four times a week")
        #expect(plan?.title == "Hit the gym" && plan?.legs.first?.perWeek == 4)
        #expect(Guide.goal("Run 2 to 3 times a week")?.title == "Run")
    }
}
