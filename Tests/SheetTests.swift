import CoreGraphics
import Testing
@testable import Habit_Formed

/// Goals on paper, and in a list.
@Suite struct SheetTests {
    private func line(_ text: String, _ x: Double, _ y: Double, _ width: Double = 90, _ height: Double = 26) -> SheetLines.Line {
        .init(text: text, box: CGRect(x: x, y: y, width: width, height: height))
    }

    private func words(_ goals: [[SheetLines.Line]]) -> [String] { goals.map { $0.map(\.text).joined(separator: " ") } }

    /// Five to a row by hand, none of them level, and as the words were found: in columns.
    @Test func squaresAreReadRowByRow() {
        let lines = [
            line("Build", 70, 89, 50), line("keyboard", 80, 127), line("Keep a", 250, 76, 80, 60), line("plant", 260, 152, 60), line("alive", 270, 178, 60),
            line("3 songs", 70, 331), line("piano", 80, 382, 60), line("20", 280, 344, 60, 38), line("books", 280, 394, 70, 38),
            line("Go to", 90, 1_108), line("match", 100, 1_172), line("Try 15 new", 270, 1_083), line("restaurants", 260, 1_133, 130, 38),
            line("225 lb", 620, 102, 70), line("bench", 630, 140, 70), line("Half", 610, 318, 70, 38), line("marathon", 620, 369),
            line("Go to", 630, 1_070, 100, 50), line("show", 640, 1_121),
        ]
        #expect(words(SheetLines.goals(lines)) == ["Build keyboard", "Keep a plant alive", "225 lb bench", "3 songs piano", "20 books", "Half marathon",
                                                    "Go to match", "Try 15 new restaurants", "Go to show"])
    }

    @Test func aListIsALineEach() {
        let lines = [line("Read 20 books", 60, 100, 400), line("Run a half marathon", 62, 140, 500), line("Floss", 58, 182, 120), line("Visit a new country", 61, 221, 480)]
        #expect(words(SheetLines.goals(lines)) == lines.map(\.text))
        // A mark before each is on the line, and a date in the corner is beside only one.
        #expect(words(SheetLines.goals([line("1.", 20, 100, 20), line("Read 20 books", 60, 101, 400), line("2.", 20, 140, 20), line("Floss", 60, 141, 120)])) == ["1. Read 20 books", "2. Floss"])
        #expect(SheetLines.goals([]).isEmpty)
    }

    @Test func aPastedListLosesItsMarks() {
        #expect(SheetLines.list("Read 12 books\n- Run a marathon\n\n2. Floss 3 times a week\n[ ] Lose 20 pounds\n• ≥ 50 VO2 max\n☐ 10 pull ups\nFree space\n  \n20 books")
            == ["Read 12 books", "Run a marathon", "Floss 3 times a week", "Lose 20 pounds", "≥ 50 VO2 max", "10 pull ups", "20 books"])
    }

    @Test func whatTheModelSaysIsKeptToOneLine() {
        #expect(SheetLines.tidy("\"3 songs\npiano.\"", or: "3 sangs piano") == "3 songs piano")
        #expect(SheetLines.tidy("≥ 50 V O₂ Max", or: "VOz Mix") == "≥ 50 VO2 Max")
        #expect(SheetLines.tidy("≥ 50\nV₀₂ Max", or: "≥ 50 VOz Mix") == "≥ 50 VO2 Max")
        #expect(SheetLines.tidy("", or: "Hyrox") == "Hyrox")
        #expect(SheetLines.tidy("I am not able to read what this photo of handwriting says", or: "Hyrox") == "Hyrox")
        #expect(!SheetLines.isGoal("Free Space") && !SheetLines.isGoal("FREE") && SheetLines.isGoal("Free solo a mountain") && !SheetLines.isGoal("12"))
    }
}
