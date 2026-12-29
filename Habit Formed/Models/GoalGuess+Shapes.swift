import Foundation

extension GoalGuess {
    /// The typed words, read once, and each shape they could take.
    nonisolated struct Context {
        /// As typed, less the date: a goal keeps the person's own words.
        let typed: String
        let phrase: String
        let words: String
        let guess: HabitGuess
        let date: Date?
        let year: Int
        let calendar: Calendar

        private func says(_ pattern: String) -> Bool { GoalGuess.first("\\b(?:\(pattern))\\b", in: words) != nil }

        private var title: String { typed.prefix(1).uppercased() + typed.dropFirst() }

        private var byLine: String {
            let last = date ?? calendar.date(from: DateComponents(year: year, month: 12, day: 31)) ?? .now
            return "by " + last.formatted(.dateTime.month(.abbreviated).day())
        }

        // MARK: - What the words are like

        /// A race is a day, not a distance to walk every day.
        var isRace: Bool {
            says("marathon|triathlon|ironman|hyrox|spartan|race|tournament|tourney")
                || says(#"an? (?:\d+(?:\.\d+)?\s*(?:k|km|mile|miles))"#)
                || (date != nil && says(#"\d+\s*k"#) && guess.source == .walkingDistance)
        }

        /// A number that is one day's worth of something.
        var isDaysWorth: Bool {
            says("pages?|push ?-?ups?|sit ?-?ups?|pull ?-?ups?|crunches|burpees|squats|reps|laps|glasses|cups|oz|ounces|ml|liters?|litres?|grams?|g|words|servings|minutes|breaths")
        }

        /// Things people do again and again, said without a schedule.
        var isRoutine: Bool {
            if says("an?|the first|new|to|learn|go|visit|build|finish|launch|get|buy|start|try|enter|win|move|see|host|plan") {
                return GoalGuess.first("^(?:keep|no|quit|stop|avoid|less|walk the|water the|feed the|make (?:the|my) bed|go to (?:bed|the gym|church))\\b", in: words) != nil
            }
            let stems = "read|reading|meditate|meditation|floss|workouts?|work ?outs?|gym|journal|journaling|stretch|stretching|yoga|pilates|walk|walking|run|running|jog|swim|swimming|bike|cycling|lift|lifting|pray|prayer|study|studying|practice|vitamins?|creatine|skincare|sunscreen|brush|water|hydrate|sleep|wake|bed|cook|cooking|clean|cleaning|tidy|dishes|laundry|call|text|write|writing|draw|drawing|paint|duolingo|code|coding|gratitude|breathe|breathwork|plank|cardio|protein|vegetables|greens|budget|pushups?|no|quit|stop|avoid|keep|less|plants?|dog|cat|piano|guitar|spanish|french"
            return GoalGuess.first("^(?:\(stems))\\b", in: words) != nil || GoalGuess.first("\\b(?:\(stems))$", in: words) != nil
        }

        // MARK: - Shapes

        func habit(_ phrase: String) -> GoalReading {
            let guess = HabitGuess.read(phrase)
            let often: String = switch guess.frequency {
            case .weekly: guess.weeklyTarget.map { $0 == 1 ? "Once a week" : $0 == 2 ? "Twice a week" : "\($0) times a week" } ?? "Every week"
            case .interval: "Every \(guess.intervalDays ?? 3) days"
            default: "Every day"
            }
            let how = guess.source != nil ? ", checked off by Apple Health"
                : guess.minutes.map { ", with a \($0) minute timer" } ?? ""
            return GoalReading(
                shape: .habit, title: guess.title, symbol: guess.symbol ?? "circle.hexagongrid", habitPhrase: phrase,
                choice: often, line: "On Today \(often.prefix(1).lowercased() + often.dropFirst())\(how)"
            )
        }

        /// The same words three times a week, for something not said to be daily.
        func weekly() -> GoalReading? {
            guard guess.source == nil || isRace else { return nil }
            return habit(phrase + " 3 times a week")
        }

        func once() -> GoalReading {
            GoalReading(
                shape: .goal(.once), title: title, symbol: symbol("flag.fill"), date: date, choice: "Once",
                line: date.map { "A goal for \($0.formatted(.dateTime.month(.wide).day()))" } ?? "A goal, any time this year"
            )
        }

        /// "30 days without caffeine", "a month of no sugar".
        func run() -> GoalReading? {
            guard let match = GoalGuess.first(#"\b(\d+|an?|one|two|three)\s+(days?|weeks?|months?)\s+(?:(?:in a row|straight)\s+)?(?:(?:of|with)\s+)?(no|without|off|sober)\b\s*(.*)$"#, in: phrase)
                ?? GoalGuess.first(#"\b(?:no|without)\s+(.+?)\s+for\s+(\d+|an?|one|two|three)\s+(days?|weeks?|months?)\b"#, in: phrase) else { return nil }
            let leadsWithCount = match.groups.count == 4
            let count = (leadsWithCount ? match.groups[0] : match.groups[1])?.lowercased() ?? ""
            let span = (leadsWithCount ? match.groups[1] : match.groups[2])?.lowercased() ?? ""
            let word = leadsWithCount ? match.groups[2]?.lowercased() : "no"
            let thing = (leadsWithCount ? match.groups[3] : match.groups[0])?.trimmingCharacters(in: .whitespaces) ?? ""
            let number = Double(["a": 1, "an": 1, "one": 1, "two": 2, "three": 3][count] ?? Int(count) ?? 1)
            let days = number * (span.hasPrefix("week") ? 7 : span.hasPrefix("month") ? 30 : 1)
            guard (2...366).contains(days) else { return nil }
            return run(days: days, title: title, habit: word == "sober" ? "Stay sober" : "No \(thing.isEmpty ? "slips" : thing)")
        }

        /// "No sugar" or "Quit smoking" as thirty days of it.
        func abstaining() -> GoalReading? {
            guard GoalGuess.first("^(?:no|quit|stop|avoid)\\b", in: words) != nil else { return nil }
            return run(days: 30, title: "30 days: \(title.prefix(1).lowercased() + title.dropFirst())", habit: title)
        }

        private func run(days: Double, title: String, habit: String) -> GoalReading {
            GoalReading(
                shape: .goal(.run), title: title, symbol: "nosign", target: days, unit: "days", date: date, habitPhrase: habit,
                choice: "\(Int(days)) days in a row", line: "On Today, until you make \(Int(days)) days in a row"
            )
        }

        /// "Average 7 hours of sleep".
        func average() -> GoalReading? {
            guard says("avg|average"), let match = GoalGuess.first(#"(\d+(?:\.\d+)?)\s*(k)?\s*([a-z]*)"#, in: words),
                  let value = match.groups[0].flatMap(Double.init), value > 0 else { return nil }
            let sleeps = says("sleep|slept|sleeping|night")
            let target = value * (match.groups[1] == nil ? 1 : 1000)
            let unit = sleeps ? "hours" : match.groups[2] ?? ""
            return GoalReading(
                shape: .goal(.average), title: title, symbol: symbol(sleeps ? "bed.double.fill" : "waveform.path.ecg"), target: target,
                unit: unit, health: sleeps ? .ytdAvgSleep : .none, choice: "Average \(GoalMath.number(target))",
                line: sleeps ? "Apple Health keeps the average all year" : "Log it when you like, the average is kept for you"
            )
        }

        /// A number to count up to, or one to get to.
        func number() -> GoalReading? {
            guard let match = GoalGuess.first(#"(\$)?(\d+(?:\.\d+)?)\s*(k\b)?\s*(%)?"#, in: words),
                  let value = match.groups[1].flatMap(Double.init), value > 0 else { return nil }
            let isRunDistance = match.groups[2] != nil && isRace
            guard !isRunDistance else { return nil }
            let target = value * (match.groups[2] == nil ? 1 : 1000)
            var noun = phrase
            if let found = GoalGuess.first(#"\$?\d+(?:\.\d+)?\s*(?:k\b)?\s*%?"#, in: phrase) {
                // The words after the number name it; with none, those before.
                let after = phrase[found.range.upperBound...].trimmingCharacters(in: .whitespaces)
                noun = after.isEmpty ? String(phrase[..<found.range.lowerBound]) : after
            }
            noun = GoalGuess.replace(#"^(?:of|different|to|for)\s+|\s+(?:to|at|under|below)$"#, in: noun.trimmingCharacters(in: .whitespaces), with: "")

            if says("vo2(?: ?max)?") {
                // The 2 in VO2 is not the goal.
                guard let goal = GoalGuess.first(#"(?<![o0-9])(\d{2}(?:\.\d+)?)\b"#, in: words)?.groups[0].flatMap(Double.init) else { return nil }
                return reach(goal, unit: "VO2 max", symbol: "lungs.fill", health: .vo2Max, shown: "\(GoalMath.number(goal, span: 10))")
            }
            if match.groups[3] != nil {
                let isBodyFat = says("body ?fat|bf|fat")
                return reach(target, unit: "%", symbol: isBodyFat ? "figure.arms.open" : symbol("percent"),
                             health: isBodyFat ? .bodyFatPercentage : .none, shown: "\(GoalMath.number(target, span: 10))%")
            }
            if match.groups[0] != nil || says("dollars?|bucks|euros?|pounds? saved") {
                return reach(target, unit: "", symbol: "dollarsign.circle.fill", shown: "$\(GoalMath.number(target))")
            }
            if says(#"\d+\s*(?:lbs?|pounds|kgs?|kilos?)|bpm|score|elo|rating|wpm|gpa"#) || says("weigh|bench|squat|deadlift|(?:overhead|shoulder|military|leg) press|users?|downloads|followers|subscribers|customers|mrr|members") {
                let kilos = says(#"\d+\s*(?:kgs?|kilos?)"#), pounds = says(#"\d+\s*(?:lbs?|pounds)"#)
                let unit = kilos ? "kg" : pounds ? "lb" : GoalGuess.replace(#"^(?:weigh|hit|reach|get to|have)\s+"#, in: noun, with: "")
                let fallback = says("bench|squat|deadlift|(?:overhead|shoulder|military|leg) press|weigh|lbs?|pounds|kgs?") ? "dumbbell.fill" : "chart.line.uptrend.xyaxis"
                return reach(target, unit: unit, symbol: says("weigh") ? "scalemass.fill" : symbol(fallback),
                             shown: GoalMath.number(target) + (kilos ? " kg" : pounds ? " lb" : ""))
            }
            if says("steps?"), target >= 100_000 { return count(target, unit: "steps", symbol: "figure.walk", health: .ytdSteps) }
            if says("miles?|mi|km|kms|kilomet(?:er|re)s?"), target >= 30, says("run|walk|hike|jog|on foot|running|walking") {
                return count(target, unit: says("miles?|mi") ? "miles" : "km", symbol: symbol("figure.run"), health: .ytdDistanceKm)
            }
            // "1 muscle up" is a thing to do once.
            guard target >= 2, !noun.isEmpty else { return nil }
            // "songs on piano" counts songs: the noun ends at its first plural.
            let names = GoalGuess.replace("^(?:new|different|more) ", in: Self.lowered(noun), with: "").split(separator: " ")
            let plural = names.firstIndex { $0.hasSuffix("s") && !$0.hasSuffix("ss") } ?? names.count - 1
            return count(target, unit: names.prefix(plural + 1).joined(separator: " "), symbol: symbol("number"))
        }

        /// Small letters, but for a name spelled its own way ("TikToks").
        private static func lowered(_ noun: String) -> String {
            noun.split(separator: " ").map { word in
                word.contains(where: \.isLowercase) && word.dropFirst().contains(where: \.isUppercase) ? String(word) : word.lowercased()
            }.joined(separator: " ")
        }

        private func count(_ target: Double, unit: String, symbol: String, health: GoalHealthSource = .none) -> GoalReading {
            let total = GoalMath.number(target)
            return GoalReading(
                shape: .goal(.count), title: title, symbol: symbol, target: target, unit: unit, health: health, date: date,
                choice: "Count to \(total)", line: health == .none ? "Count to \(total), \(byLine)" : "Apple Health counts to \(total), \(byLine)"
            )
        }

        private func reach(_ target: Double, unit: String, symbol: String, health: GoalHealthSource = .none, shown: String) -> GoalReading {
            GoalReading(
                shape: .goal(.reach), title: title, symbol: symbol, target: target, unit: unit, health: health, date: date,
                choice: "Get to \(shown)", line: health == .none ? "Get to \(shown), \(byLine)" : "Get to \(shown), read from Apple Health"
            )
        }

        // MARK: - Glyphs

        /// Goals name things habits never do, so those are looked up first.
        private func symbol(_ fallback: String) -> String {
            Self.glyphs.first { says($0.words) }?.symbol ?? guess.symbol ?? fallback
        }

        // ponytail: first row that matches wins. Add a row when a common goal
        // lands on the flag.
        private static let glyphs: [(symbol: String, words: String)] = [
            ("paperplane.fill", "launch|release|ship|publish"),
            ("newspaper.fill", "(?:in|the) press|featured|magazine|newspaper"),
            ("video.fill", "tik ?toks?|youtube|videos?|reels?|vlogs?"),
            ("photo.fill", "photos?|screenshots?"),
            ("person.3.fill", "users?|followers|subscribers|customers|members|testers|people"),
            ("arrow.down.app.fill", "downloads|app"),
            ("mountain.2.fill", "mountains?|kilimanjaro|everest|summit|peak|hikes?|hiking|trail"),
            ("medal.fill", "hyrox|spartan|triathlon|ironman|race|competition|tournament|tourney|win"),
            ("figure.run", "marathon|5k|10k"),
            ("figure.strengthtraining.traditional", "muscle ?-?ups?|pull ?-?ups?|handstand"),
            ("figure.equestrian.sports", "horses?|equestrian"),
            ("figure.pickleball", "pickleball"),
            ("figure.tennis", "tennis|padel"),
            ("soccerball", "soccer|football match|world cup"),
            ("basketball.fill", "basketball|nba"),
            ("figure.skiing.downhill", "ski|skiing|snowboard"),
            ("figure.surfing", "surf|surfing"),
            ("parachute.fill", "skydive|skydiving|paraglide"),
            ("theatermasks.fill", "comedy|theat(?:er|re)|play|show|musical|broadway"),
            ("music.mic", "concert|festival|gig"),
            ("airplane", "countr(?:y|ies)|travel|trip|visit|fly|vacation|abroad|passport"),
            ("fork.knife", "restaurants?|recipes?"),
            ("keyboard.fill", "keyboard"),
            ("hammer.fill", "build|renovate|fix"),
            ("briefcase.fill", "job|promotion|business|startup|career"),
            ("graduationcap.fill", "graduate|degree|certificate|certification|gpa|exam"),
            ("car.fill", "car|licen[cs]e|drive"),
            ("house.fill", "house|apartment|home"),
            ("heart.fill", "wedding|marry|propose|engaged|volunteer|donate"),
            ("film.fill", "movies?|films?"),
            ("books.vertical.fill", "books"),
            ("text.book.closed.fill", "novel|memoir"),
            ("cup.and.saucer.fill", "caffeine"),
        ]
    }
}
