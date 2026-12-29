import Foundation

/// The small repeated thing that gets a goal done: "Read every day" for
/// twenty books. Offered once a goal is added, written the way a person would
/// type it, so the same reader (`HabitGuess`) turns it into a habit.
nonisolated enum GoalCoach {
    static func habit(for title: String) -> String? {
        let words = title.lowercased()
        for plan in plans {
            guard let match = GoalGuess.first("\\b(?:\(plan.words))\\b", in: words) else { continue }
            // "Study Spanish", not "Study language".
            let isNamed = match.text != "language" && match.text != "fluent"
            return isNamed ? plan.habit.replacingOccurrences(of: "language", with: match.text.capitalized) : plan.habit
        }
        return nil
    }

    // ponytail: first row that matches wins, narrow ones first. A goal with
    // no row simply gets no suggestion.
    private static let plans: [(words: String, habit: String)] = [
        ("swim|triathlon|ironman", "Swim twice a week"),
        ("marathon|half marathon|5k|10k|race|run(?! (?:an? |the |\\d+ )?(?:ads?|beta|user|tests?|workshops?|business|shop|store|campaigns?|events?|interviews?))|miles", "Run 3 times a week"),
        ("vo2(?: ?max)?|hyrox|spartan", "Cardio 3 times a week"),
        ("body ?fat|bf|weigh|weight|lose|abs|fit|shape", "Workout 4 times a week"),
        ("bench|squat|deadlift|(?:overhead|shoulder|military|leg) press|muscle ?-?ups?|pull ?-?ups?|handstand|lbs?|kgs?", "Lift 3 times a week"),
        ("mountains?|kilimanjaro|hike|hikes|climb|summit|trail", "Hike once a week"),
        ("steps?|walk", "Walk 30 min"),
        ("sleep", "In bed by 10:30 every day"),
        ("write|novel|memoir|blog|thesis|newsletter", "Write 20 min"),
        ("books?|read|reading", "Read 20 min"),
        ("piano", "Practice piano 20 min"),
        ("guitar", "Practice guitar 20 min"),
        ("songs?|sing|violin|drums?|instrument", "Practice music 20 min"),
        ("spanish|french|german|italian|japanese|korean|chinese|mandarin|portuguese|arabic|hindi|language|fluent", "Study language 15 min"),
        ("exam|(?<!beta )(?<!user )test|certification|certificate|degree|course|learn|gpa|score", "Study 30 min"),
        ("save|savings|debt|budget|invest|money|\\$", "Check spending once a week"),
        ("followers|subscribers|views|youtube|tiktoks?|instagram|podcast", "Post 3 times a week"),
        ("press|featured|magazine|newspaper", "Pitch once a week"),
        ("app|beta|users?|downloads|launch|startup|business|website|side project|customers", "Build 5 times a week"),
        ("build|renovate|garage|workshop", "Work on it once a week"),
        ("tennis|padel|pickleball|basketball|soccer|golf|surf|ski|chess", "Practice once a week"),
        ("draw|paint|painting|photos?|photography", "Make art twice a week"),
        ("job|promotion|career", "Apply twice a week"),
        ("cook|recipes?", "Cook 3 times a week"),
        ("meditat\\w*|calm|stress", "Meditate 10 min"),
    ]
}
