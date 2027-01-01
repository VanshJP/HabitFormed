import Foundation
import SwiftData
import Testing
@testable import Habit_Formed

extension StoredTests {
    /// Whatever the goal is, there is a way to log it by touch and by saying so, and
    /// one Undo takes either back.
    @MainActor @Suite(.serialized) struct EveryGoalTests {
        init() { Stores.clear() }

        /// The goals it comes with, some way in: a number given for each that has one.
        private func live() {
            Preload.fill()
            let numbers: [String: Double] = ["VO2 max of 50": 43.6, "Bench 225 lb": 185, "Average 7 hours of sleep": 6.8, "Walk 3 million steps": 12_431,
                                             "10,000 users/downloads": 3_400, "Sharp score of 140": 121, "Get to 15% body fat": 19.4]
            for goal in Store.goals() { numbers[goal.title].map { goal.record($0, at: .now.addingTimeInterval(-86_400 * 3)) } }
        }

        /// What the one button of a goal does, as a press of it would.
        private func press(_ goal: Goal) throws -> Receipt? {
            switch GoalFace(goal.climb).act {
            case .add(let leg), .once(let leg), .today(let leg, _): return Logbook.check(goal.id, leg)
            case .number:
                let climb = goal.climb, number = try #require(climb.number), ruler = Ruler(number, near: climb.numberNow, isLift: climb.isLift)
                // One mark on from where it is.
                return Logbook.record(goal.id, ruler.value(at: Int(ruler.place(of: climb.numberNow).rounded()) + 1))
            case .none: return nil
            }
        }

        @Test(arguments: [false, true]) func everyGoalIsLoggedByTouch(isLived: Bool) throws {
            if isLived { live() } else { Preload.fill() }
            for goal in Store.goals() {
                let before = goal.climb, face = GoalFace(before)
                guard face.shelf != .health else { #expect(face.act == .none); continue }
                let receipt = try #require(try press(goal), "\(goal.title)")
                #expect(GoalFace(goal.climb) != face, "\(goal.title) shows it")
                #expect(Logbook.undo(receipt.id), "\(goal.title)")
                #expect(goal.climb == before, "\(goal.title) is as it was")
            }
        }

        /// What is said, its goal, and what it should come to.
        private static let said: [(String, String, String)] = [
            ("built a keyboard", "Build a keyboard", "Done"), ("finished my keyboard build", "Build a keyboard", "Done"),
            ("kept a plant alive", "Keep a plant alive", "Done"),
            ("my VO2 max is 45", "VO2 max of 50", "45"),
            ("benched 190", "Bench 225 lb", "190 lb, goal 225 lb"), ("bench is 195 pounds", "Bench 225 lb", "195 lb, goal 225 lb"),
            ("no caffeine today", "1 month without caffeine", "1 of 30 days"), ("I didn't have any coffee", "1 month without caffeine", "1 of 30 days"),
            ("learned a song on piano", "Learn 3 songs on piano", "1 of 3 songs"),
            ("finished a book", "Read 20 books", "1 of 20"), ("I finished two books", "Read 20 books", "2 of 20"), ("I'm on 5 books", "Read 20 books", "5 of 20"),
            ("did a muscle up", "Do a muscle up", "Done"), ("I got my first muscle-up today", "Do a muscle up", "Done"), ("did 3 muscle ups", "Do a muscle up", "Done"),
            ("ran a half marathon", "Run a half marathon", "Done"),
            ("rode a horse", "Ride a horse", "Done"),
            ("learned a song on guitar", "Learn 2 songs on guitar", "1 of 2 songs"),
            ("finished a Hyrox", "Finish a Hyrox", "Done"), ("did a Hyrox", "Finish a Hyrox", "Done"),
            ("entered a pickleball tournament", "Enter a pickleball tournament", "Done"), ("played in a pickleball tournament", "Enter a pickleball tournament", "Done"),
            ("I have 3,420 users", "10,000 users/downloads", "3,420 of 10,000"), ("we hit 5,000 downloads", "10,000 users/downloads", "5,000 of 10,000"),
            ("users are at 4k", "10,000 users/downloads", "4,000 of 10,000"), ("three thousand five hundred users", "10,000 users/downloads", "3,500 of 10,000"),
            ("sharp score 125", "Sharp score of 140", "125, goal 140"), ("my sharp score is 128", "Sharp score of 140", "128, goal 140"),
            ("body fat is 18%", "Get to 15% body fat", "18%, goal 15%"), ("I'm at 17.5 percent body fat", "Get to 15% body fat", "17.5%, goal 15%"),
            ("went to a soccer match", "Go to a soccer match", "Done"), ("went to a soccer game with my brother", "Go to a soccer match", "Done"),
            ("tried a new restaurant", "Try 15 new restaurants", "1 of 15"),
            ("hiked a mountain", "Hike a mountain", "Done"), ("climbed a mountain", "Hike a mountain", "Done"),
            ("went to a comedy show", "Go to a comedy show", "Done"), ("saw a comedy show last night", "Go to a comedy show", "Done"),
            ("visited a new country", "Visit a new country", "Done"),
        ]

        @Test(arguments: [false, true]) func everyGoalIsLoggedBySayingIt(isLived: Bool) throws {
            if isLived { live() } else { Preload.fill() }
            let goals = Store.goals()
            #expect(Set(Self.said.map(\.1)) == Set(goals.map(\.title)).subtracting(["Average 7 hours of sleep", "Walk 3 million steps"]), "all but what only Apple Health knows")
            for (words, title, line) in Self.said {
                let goal = try #require(goals.first { $0.title == title }), before = goals.map(\.climb)
                let receipt = try #require(Logbook.apply(HeardParser(Voice.climbs()).read(words).entries), "\(words)")
                #expect(receipt.changes.map(\.goalID) == [goal.id], "\(words)")
                let face = GoalFace(goal.climb)
                #expect(face.shelf == .health ? face.now == line : face.line.hasPrefix(line), "\(words): \(face.line)")
                #expect(Logbook.undo(receipt.id) && goals.map(\.climb) == before, "\(words)")
            }
        }

        @Test func flossIsSlidOrSaid() throws {
            Preload.fill()
            let floss = try #require(HabitStore.habits().first), receipt = try #require(Logbook.apply(HeardParser(Voice.climbs()).read("flossed").entries))
            #expect(floss.isCompletedToday && Logbook.undo(receipt.id) && !floss.isCompletedToday)
        }

        /// Close to it, and not it.
        @Test(arguments: ["practiced muscle ups", "almost did a muscle up", "I want to do a muscle up", "trained for a Hyrox", "I didn't go to a comedy show", "going to hike a mountain tomorrow", "had a coffee", "watched the soccer game", "watched a comedy show on TV"])
        func whatWasNotDoneIsNotLogged(words: String) {
            live()
            // Training for it is strength training, and not the thing itself.
            #expect(HeardParser(Voice.climbs()).read(words).entries.allSatisfy { Store.goal($0.goalID) == nil })
        }

        /// The number a goal is made with only says which way it goes.
        @Test func nothingRisesOrFallsFromANumberNobodyGave() throws {
            Preload.fill()
            for (words, title) in [("lost 1 percent body fat", "Get to 15% body fat"), ("gained 2 pounds on bench", "Bench 225 lb"), ("lost 3 users", "10,000 users/downloads")] {
                let goal = try #require(Store.goals().first { $0.title == title }), heard = HeardParser(Voice.climbs()).read(words)
                #expect(heard.entries.isEmpty && heard.unsaid == [goal.id] && Logbook.apply(heard.entries) == nil, "\(words)")
                #expect(Logbook.apply([.init(goalID: goal.id, what: .reading(21), words: words, day: .now, change: -1)]) == nil || goal.climb.number?.start == 0)
            }
            live()
            let fat = try #require(Store.goals().first { $0.unit == "%" })
            #expect(Logbook.apply(HeardParser(Voice.climbs()).read("lost 1 percent body fat").entries) != nil && fat.climb.numberNow == 18.4)
        }

        /// All that the guide can read, made as the list of goals makes it.
        @Test func everyKindOfGoalThatCanBeAddedCanBeLogged() throws {
            var habits = 0, kinds = Set<String>()
            for text in GuideCases.all.map(\.text) + GuideCases.unknown + ["run a mile in 6 minutes", "save $5,000", "squat 315 lb", "100 hours of piano", "VO2 max of 50", "walk 3 million steps", "a month without coffee"] {
                Stores.clear()
                let draft = GoalDraft(text)
                if draft.isFromNow { draft.now = "200" }
                guard draft.isReady else { continue }
                _ = Adding.add([draft])
                guard let goal = Store.goals().first else { habits += 1; #expect(HabitStore.habits().count == 1, "\(text)"); continue }
                let face = GoalFace(goal.climb)
                // Apple Health has it, or its button does something and Undo undoes it.
                guard face.shelf != .health else { kinds.insert("health"); continue }
                let before = goal.climb
                let receipt = try #require(try press(goal), "\(text)")
                #expect(goal.climb != before && GoalFace(goal.climb) != face, "\(text): \(face.line)")
                #expect(Logbook.undo(receipt.id) && goal.climb == before, "\(text)")
                kinds.insert("\(face.act)".prefix { $0 != "(" }.description)
            }
            #expect(habits > 20 && kinds == ["add", "once", "number", "today", "health"], "\(kinds)")
        }

        // MARK: - The dial

        @Test func theDialIsAsFineAsItsNumber() {
            func ruler(_ unit: String, from start: Double = 0, to target: Double, near value: Double, isLift: Bool = false) -> Ruler { Ruler(.init(unit: unit, start: start, target: target), near: value, isLift: isLift) }
            #expect(ruler("users", to: 10_000, near: 340).step == 1)
            #expect(ruler("users", to: 10_000, near: 3_420).step == 10)
            #expect(ruler("steps", to: 3_000_000, near: 12_431).step == 1_000, "no more marks than can be drawn")
            #expect(ruler("%", from: 22, to: 15, near: 19.4).step == 0.1)
            #expect(ruler("lb", from: 135, to: 225, near: 185, isLift: true).step == 5 && ruler("lb", from: 190, to: 170, near: 181.5).step == 0.1)
            #expect(ruler("", from: 100, to: 140, near: 121).step == 1)
            #expect(ruler("$", to: 5_000, near: 1_200).step == 1)
            #expect(ruler(Climb.Number.time, from: 480, to: 360, near: 420).step == 5)
        }

        /// It can pass its goal, never goes under nothing, and says what it is on.
        @Test func theDialHoldsWhatItIsGiven() {
            for square in Preload.sheet {
                guard let number = square.number else { continue }
                for value in [0, number.start, number.target, number.target * 1.02, number.target * 3] {
                    let ruler = Ruler(number, near: value, isLift: false), last = ruler.value(at: ruler.marks)
                    #expect(last >= max(value, number.target) && ruler.marks <= 20_001 && ruler.value(at: -5) == 0, "\(square.title) \(value)")
                    #expect(abs(ruler.value(at: Int(ruler.place(of: value).rounded())) - value) <= ruler.step / 2 + 0.001, "\(square.title) \(value)")
                }
            }
        }
    }
}
