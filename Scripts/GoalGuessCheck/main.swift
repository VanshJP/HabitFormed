import Foundation

// What people write, and what it should become: the likeliest reading's
// shape, its target, and a word its line or chip must hold.
var failures = 0
func shape(_ reading: GoalReading) -> String {
    switch reading.shape {
    case .habit: return "habit"
    case .goal(let kind): return "\(kind)"
    }
}
let cases: [(text: String, shape: String, target: Double?, says: String)] = [
    // Steps toward a goal, as the add box suggests them
    ("Launch by March 1", "once", nil, "March 1"),
    ("Release the app by February 15", "once", nil, "February 15"),
    ("Post 3 times a week", "habit", nil, "3 times a week"),
    ("Talk to 20 people", "count", 20, "Count to 20"),
    ("Finish a first draft in April", "once", nil, "April 30"),
    ("Practice 20 min", "habit", nil, "20 minute timer"),
    ("Film 100 TikToks", "count", 100, "Count to 100"),
    // Things to do again and again
    ("Read", "habit", nil, "Every day"),
    ("read 20 min", "habit", nil, "20 minute timer"),
    ("Floss ≥2 a week", "habit", nil, "Twice a week"),
    ("Gym Mon Wed Fri", "habit", nil, "3 times a week"),
    ("Water the plants every 3 days", "habit", nil, "Every 3 days"),
    ("10k steps", "habit", nil, "Apple Health"),
    ("sleep 8 hours", "habit", nil, "Apple Health"),
    ("no sugar", "habit", nil, "Every day"),
    ("Quit smoking", "habit", nil, "Every day"),
    ("Keep a plant alive", "habit", nil, "Every day"),
    ("Walk the dog", "habit", nil, "Every day"),
    ("Call mom once a week", "habit", nil, "Once a week"),
    ("50 pushups", "habit", nil, "Every day"),
    ("Drink 8 glasses of water", "habit", nil, "Every day"),
    ("Read 10 pages", "habit", nil, "Every day"),
    ("Yoga", "habit", nil, "Every day"),
    ("Practice guitar", "habit", nil, "Every day"),
    ("Go to bed early", "habit", nil, "Every day"),
    ("Make my bed", "habit", nil, "Every day"),
    // Totals
    ("20 books", "count", 20, "Dec 31"),
    ("Read 30 books by October", "count", 30, "Oct 31"),
    ("3 songs piano", "count", 3, "3"),
    ("Try 15 new restaurants", "count", 15, "15"),
    ("Visit 5 countries", "count", 5, "5"),
    ("12 hikes", "count", 12, "12"),
    ("3 mil Steps", "count", 3_000_000, "Apple Health"),
    ("3M steps", "count", 3_000_000, "3M"),
    ("1,000,000 steps", "count", 1_000_000, "1M"),
    ("Run 500 miles", "count", 500, "Apple Health"),
    ("Watch 50 movies", "count", 50, "50"),
    ("Cook 25 new recipes", "count", 25, "25"),
    // Numbers to get to
    ("225 lb Bench", "reach", 225, "225 lb"),
    ("Bench 100 kg", "reach", 100, "100 kg"),
    ("15% BF", "reach", 15, "15%"),
    ("15% body fat", "reach", 15, "Apple Health"),
    ("≥50 VO2 Max", "reach", 50, "50"),
    ("VO2 max of 52", "reach", 52, "52"),
    ("Weigh 160 lbs", "reach", 160, "160 lb"),
    ("10k users/Downloads", "reach", 10_000, "10k"),
    ("Save $5,000", "reach", 5000, "$5,000"),
    ("Save $10k by June", "reach", 10_000, "Jun 30"),
    ("140 Sharp Score", "reach", 140, "140"),
    ("Chess rating 1500", "reach", 1500, "1,500"),
    // One day
    ("Half Marathon May 16", "once", nil, "May 16"),
    ("Half Marathon", "once", nil, "Once"),
    ("Run a 5k", "once", nil, "Once"),
    ("Run a marathon in October", "once", nil, "October 31"),
    ("Hyrox", "once", nil, "Once"),
    ("1 muscle up", "once", nil, "Once"),
    ("Ride a horse", "once", nil, "Once"),
    ("Hike Kilimanjaro on September 18", "once", nil, "September 18"),
    ("Build a keyboard", "once", nil, "Once"),
    ("Learn to swim", "once", nil, "Once"),
    ("Learn Spanish", "once", nil, "Once"),
    ("Get a new job", "once", nil, "Once"),
    ("Go to a comedy show", "once", nil, "Once"),
    ("Visit a new country", "once", nil, "Once"),
    ("Propose to Sam 14 Feb", "once", nil, "February 14"),
    ("Get my driver's license", "once", nil, "Once"),
    ("Pay off my car", "once", nil, "Once"),
    ("Write a book", "once", nil, "Once"),
    ("March for Babies", "once", nil, "Once"),
    // Averages and runs
    ("Avg ≥7hr sleep", "average", 7, "Apple Health"),
    ("Average 7 hours of sleep", "average", 7, "Apple Health"),
    ("1 month without caffeine", "run", 30, "30 days in a row"),
    ("30 days no sugar", "run", 30, "30 days"),
    ("No alcohol for 90 days", "run", 90, "90 days"),
    ("100 days sober", "run", 100, "100 days"),
]
for test in cases {
    let readings = GoalGuess.read(test.text, year: 2027)
    guard let best = readings.first else { failures += 1; print("NOTHING  \(test.text)"); continue }
    let words = best.choice + " | " + best.line
    let good = shape(best) == test.shape && (test.target.map { abs($0 - best.target) < 0.01 } ?? true) && words.contains(test.says)
    if !good {
        failures += 1
        print("WRONG    \(test.text): \(shape(best)) \(best.target) [\(words)]")
    }
    // Every guess can be put right in one tap.
    if readings.count < 2 { failures += 1; print("NO WAY OUT  \(test.text)") }
    if best.title.isEmpty || Set(readings.map(\.choice)).count != readings.count { failures += 1; print("BAD CHIPS \(test.text)") }
    if CommandLine.arguments.contains("-v") { print("\(test.text)  =>  \(best.title) | \(best.symbol) | \(best.unit) | \(readings.map(\.choice).joined(separator: " / ")) | \(best.line)") }
}
for (text, symbol, unit) in [("10,000 users", "person.3.fill", "users"), ("Film 100 TikToks", "video.fill", "TikToks"), ("Release the app", "paperplane.fill", ""), ("Read 20 Books", "books.vertical.fill", "books")] {
    let best = GoalGuess.read(text, year: 2027).first
    if best?.symbol != symbol || best?.unit != unit { failures += 1; print("WRONG LOOK  \(text): \(best?.symbol ?? "") '\(best?.unit ?? "")'") }
}
for empty in ["", "  ", "!?"] where !GoalGuess.read(empty, year: 2027).isEmpty { failures += 1; print("SHOULD BE NOTHING '\(empty)'") }

// A suggestion must itself read as something to do on Today.
for goal in ["20 books", "Half marathon", "225 lb bench", "15% body fat", "Hike Kilimanjaro", "Save $5,000", "Learn Spanish", "3 songs on piano", "10k users", "Average 7 hours of sleep"] {
    guard let habit = GoalCoach.habit(for: goal) else { failures += 1; print("NO PLAN  \(goal)"); continue }
    if GoalGuess.read(habit, year: 2027).first?.isHabit != true { failures += 1; print("PLAN IS NOT A HABIT  \(goal): \(habit)") }
}
if GoalCoach.habit(for: "Go to a comedy show") != nil { failures += 1; print("NEEDLESS PLAN") }
for (goal, plan) in [("Learn Spanish", "Study Spanish 15 min"), ("Lose 10 lb", "Workout 4 times a week"), ("Bench 225 lb", "Lift 3 times a week"), ("Overhead press 135", "Lift 3 times a week"), ("Get featured in press", "Pitch once a week"), ("Run a beta test", "Build 5 times a week"), ("Run 10 user interviews", "Build 5 times a week"), ("Run a 5k", "Run 3 times a week"), ("Run 500 miles", "Run 3 times a week"), ("Pass the bar test", "Study 30 min")] where GoalCoach.habit(for: goal) != plan {
    failures += 1; print("WRONG PLAN  \(goal): \(GoalCoach.habit(for: goal) ?? "none")")
}
print(failures == 0 ? "goal readings match for \(cases.count) goals" : "\(failures) wrong")
exit(failures == 0 ? 0 : 1)
