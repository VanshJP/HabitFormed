import Foundation
import Testing
@testable import Habit_Formed

/// The two readings set side by side, with the model's part written by hand.
struct HeardAgreementTests {
    static let climbs = HeardFixtures.four

    private static func item(_ part: Int, _ goal: Climb?, _ happened: ModelItem.Happened = .did,
                             _ amount: ModelItem.Amount? = nil) -> ModelItem {
        .init(part: part, goalID: goal?.id, happened: happened, amount: amount)
    }

    /// What is written, then what is asked.
    private static func read(_ said: String, _ model: [ModelItem]?) -> [String] {
        let parser = HeardParser(climbs, date: HeardFixtures.today, calendar: HeardFixtures.calendar)
        let heard = Agreement.of(parser.read(said), model, parser, said)
        return [HeardFixtures.render(Heard(entries: heard.entries), climbs),
                HeardFixtures.render(Heard(entries: heard.guesses), climbs)]
    }

    @Test func whatBothSayIsWritten() {
        let model = [Self.item(0, HeardFixtures.books), Self.item(1, HeardFixtures.half),
                     Self.item(2, HeardFixtures.weight, .did, .total)]
        #expect(Self.read("finished a book, ran this morning and weighed 178", model) == ["books+1 half weight=178", "-"])
    }

    /// The day at the end is the day of all of it, so none of it is today's.
    @Test func aDayNotUnderstoodIsOfTheWholeSentence() {
        let model = [Self.item(0, HeardFixtures.half), Self.item(1, HeardFixtures.books)]
        #expect(Self.read("went for a run and finished a book the other day", model) == ["-", "books+1 half"])
        #expect(Self.read("went for a run and finished a book", model) == ["books+1 half", "-"])
        // One with a day of its own is sure of it.
        #expect(Self.read("went for a run today and finished a book the other day", model) == ["half", "books+1"])
    }

    @Test func whatOneSaysIsAsked() {
        #expect(Self.read("ran this morning", []) == ["-", "half"])
        #expect(Self.read("laced up for a loop", [Self.item(0, HeardFixtures.half)]) == ["-", "half"])
        #expect(Self.read("went for a run", [Self.item(0, HeardFixtures.weight)]) == ["-", "half weight"])
    }

    /// Said in its own words it is that step, though something else is close to it.
    @Test func whatIsSaidByItsNameIsIt() {
        let books = HeardFixtures.goal("Read 20 books", "Books", 0, unit: "books", target: 20, [HeardFixtures.leg("Finish a book", 20, 0, adds: 1)])
        let read = HeardFixtures.goal("Read", "Read", 1, [HeardFixtures.leg("Read", 300, 7)])
        func heard(_ said: String, _ happened: ModelItem.Happened = .did) -> [[UUID]] {
            let parser = HeardParser([books, read], date: HeardFixtures.today, calendar: HeardFixtures.calendar)
            let heard = Agreement.of(parser.read(said), [Self.item(0, read, happened)], parser, said)
            return [heard.entries.map(\.goalID), heard.guesses.map(\.goalID)]
        }
        #expect(heard("finished a book") == [[books.id], []])
        #expect(heard("finished a book", .planned) == [[], [books.id]], "and still only when it was done")
    }

    @Test func aGoalHeardAsNotDoneIsAsked() {
        #expect(Self.read("went for a run", [Self.item(0, HeardFixtures.half, .planned)]) == ["-", "half"])
    }

    @Test func moneyTheModelSawLeaveIsAskedAsTakenOut() {
        let model = [Self.item(0, HeardFixtures.savings, .did, .taken)]
        #expect(Self.read("raided savings for 200", model) == ["-", "savings-200"])
    }

    @Test func whereANumberStandsNeedsOnlyTheSameGoal() {
        #expect(Self.read("I weigh 179", [Self.item(0, HeardFixtures.weight, .not, .taken)]) == ["weight=179", "-"])
        #expect(Self.read("I weigh 179", [Self.item(0, HeardFixtures.weight, .other)]) == ["-", "weight=179"])
        #expect(Self.read("dad says he weighs 179", [Self.item(0, HeardFixtures.weight, .not)]) == ["-", "weight=179"])
    }

    @Test(arguments: ["I used to weigh 200", "my target weight is 170", "back in march I weighed 195", "ideal weight for my height is 165"])
    func aNumberThatIsNotNowIsAsked(_ said: String) {
        for happened in [ModelItem.Happened.did, .not] {
            #expect(Self.read(said, [Self.item(0, HeardFixtures.weight, happened, .total)]).first == "-")
        }
    }

    @Test func aNumberOrDayNotUnderstoodIsAsked() {
        #expect(Self.read("ran on new year\u{2019}s day", [Self.item(0, HeardFixtures.half)]) == ["-", "half@362"])
        #expect(Self.read("ran the other day", [Self.item(0, HeardFixtures.half)]) == ["-", "half"])
        #expect(Self.read("did two separate runs today", [Self.item(0, HeardFixtures.half)]) == ["half*2", "-"])
    }

    @Test func theButtonSaysWhatItWillWrite() {
        let today = Calendar.current.startOfDay(for: .now)
        func yes(_ what: Heard.What, _ climb: Climb, _ words: String = "", ago: Int = 0) -> String {
            Heard.Entry(goalID: climb.id, what: what, words: words, day: Calendar.current.date(byAdding: .day, value: -ago, to: today)!).yes(climb)
        }
        let leg = UUID()
        #expect(yes(.step(legID: leg, count: 1, amount: nil), HeardFixtures.half) == "Log it")
        #expect(yes(.step(legID: leg, count: 1, amount: nil), HeardFixtures.half, ago: 1) == "Log it for yesterday")
        #expect(yes(.step(legID: leg, count: 1, amount: nil), HeardFixtures.half, "ran the other day") == "Log it for today")
        #expect(yes(.step(legID: leg, count: 2, amount: nil), HeardFixtures.half) == "Log 2")
        #expect(yes(.step(legID: leg, count: 1, amount: 100), HeardFixtures.savings) == "Log $100")
        #expect(yes(.step(legID: leg, count: 1, amount: 1), HeardFixtures.savings) == "Log $1")
        #expect(yes(.step(legID: leg, count: 1, amount: 1), HeardFixtures.books) == "Log it")
        #expect(yes(.step(legID: leg, count: 1, amount: 3), HeardFixtures.books) == "Log 3 books")
        #expect(yes(.step(legID: leg, count: 1, amount: -200), HeardFixtures.savings) == "Take out $200")
    }

    @Test func aTakeBackIsNeverAsked() {
        #expect(Self.read("undo that", [Self.item(0, HeardFixtures.half)]) == ["-", "-"])
    }

    @Test func whatOnlyPointsIsTheRulesToRead() {
        #expect(Self.read("178", []) == ["weight=178", "-"])
        #expect(Self.read("make that 178", nil) == ["-", "-"])
    }

    @Test func withNoModelAPlainSentenceIsWritten() {
        #expect(Self.read("ran this morning", nil) == ["half", "-"])
        #expect(Self.read("skipped the walk but ran", nil) == ["-", "half"])
        #expect(Self.read("ran and fed the cat", nil) == ["-", "half"])
    }

    /// A number with no steps is moved by what was said, and the model may take
    /// it for something else.
    @Test func aNumberWithNoStepsIsMovedOrAsked() {
        func read(_ said: String, _ amount: ModelItem.Amount) -> [String] {
            let climbs = HeardFixtures.plain, parser = HeardParser(climbs, date: HeardFixtures.today, calendar: HeardFixtures.calendar)
            let heard = Agreement.of(parser.read(said), [Self.item(0, climbs[2], .did, amount)], parser, said)
            return [heard.entries, heard.guesses].map { HeardFixtures.render(Heard(entries: $0), climbs) }
        }
        #expect(read("saved $200", .added) == ["savings=1400", "-"])
        #expect(read("saved $200", .total) == ["-", "savings=200"])
        #expect(read("raided savings for 200", .taken) == ["-", "savings=1000"])
    }
}
