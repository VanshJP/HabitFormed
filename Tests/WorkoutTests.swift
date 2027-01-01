import Foundation
import HealthKit
import Testing
@testable import Habit_Formed

/// A workout in Apple Health is the log.
struct WorkoutRuleTests {
    private func counts(_ rule: WorkoutRule?, _ types: [HKWorkoutActivityType]) -> [Bool] { types.map { rule?.counts(WorkoutKind($0)) ?? false } }

    @Test func cardioAndStrengthEachHaveTheirOwn() {
        #expect(!counts(.init(.cardio), [.running, .pickleball, .cycling, .swimming, .soccer, .hiking]).contains(false))
        #expect(!counts(.init(.cardio), [.traditionalStrengthTraining, .highIntensityIntervalTraining, .yoga, .walking]).contains(true))
        #expect(!counts(.init(.strength), [.traditionalStrengthTraining, .functionalStrengthTraining, .highIntensityIntervalTraining, .coreTraining, .crossTraining]).contains(false))
        #expect(!counts(.init(.strength), [.running, .pickleball, .yoga, .walking]).contains(true))
    }

    /// No workout is two of the habits that are there from the start.
    @Test func nothingIsBoth() {
        for kind in WorkoutKind.all { #expect(!(WorkoutRule(.cardio).counts(kind) && WorkoutRule(.strength).counts(kind)), "\(kind.name)") }
    }

    @Test func anyWorkoutIsAllButTheQuietOnes() {
        #expect(!counts(.init(.any), [.running, .pickleball, .highIntensityIntervalTraining, .yoga, .golf, .other]).contains(false))
        #expect(!counts(.init(.any), [.walking, .cooldown, .flexibility, .mindAndBody, .preparationAndRecovery]).contains(true))
        #expect(WorkoutRule(.any).counts(WorkoutKind(id: 2_345)), "one Apple adds later")
    }

    @Test func aKindIsTurnedOnAndOff() {
        var rule = WorkoutRule(.cardio)
        rule.set(WorkoutKind(.highIntensityIntervalTraining), to: true)
        rule.set(WorkoutKind(.soccer), to: false)
        #expect(counts(rule, [.highIntensityIntervalTraining, .soccer, .running]) == [true, false, true])
        #expect(rule.label == "Cardio and HIIT, without Soccer" && WorkoutRule(raw: rule.raw) == rule)
        rule.set(WorkoutKind(.highIntensityIntervalTraining), to: false)
        rule.set(WorkoutKind(.soccer), to: true)
        #expect(rule == WorkoutRule(.cardio))
        #expect(WorkoutRule(raw: "") == nil && WorkoutRule(raw: "strength") == WorkoutRule(.strength))
    }

    @Test(arguments: [
        ("Cardio", "cardio"), ("Strength training", "strength"), ("Gym", "strength"), ("Lift weights", "strength"), ("Weight training", "strength"), ("Lift", "strength"),
        ("Workout", "any"), ("Work out 3 times a week", "any"), ("Exercise", "any"), ("Training", "any"), ("Gym and cardio", "any"),
        ("Run", "+37"), ("Morning run", "+37"), ("Go for a run", "+37"), ("Running", "+37"), ("Play pickleball", "+79"), ("Run or play pickleball", "+37,+79"),
        ("HIIT", "+63"), ("Yoga", "+57"), ("Swim", "+46"), ("Bike to work", "+13"), ("Walk", "+52"), ("Boxing", "+8"), ("Cardio and HIIT", "cardio,+63"),
    ]) func aNameSaysWhich(_ name: String, _ raw: String) { #expect(WorkoutRule.read(name)?.raw == raw) }

    @Test(arguments: ["Run errands", "Walk the dog", "Train the dog", "Read", "Floss", "Weigh in", "Weigh myself", "Play piano", "Practice guitar", "Ride the bus", "Write", "Pack gym bag",
                      "Water the plants", "Meditate", "Sleep 8 hours", "Journal", "No sugar", "Call Mom", "Study", ""])
    func otherNamesSayNone(_ name: String) { #expect(WorkoutRule.read(name) == nil) }

    @Test func aMetricOrATimerStaysThat() {
        #expect(HabitGuess.read("10k steps").workouts == nil && HabitGuess.read("Exercise 30 min").workouts == nil && HabitGuess.read("Yoga 20 min").workouts == nil)
        #expect(HabitGuess.read("Cardio 3 times a week").workouts == WorkoutRule(.cardio) && HabitGuess.read("Workout 3x a week").workouts == WorkoutRule(.any))
    }
}

/// What the workouts change, without a store.
struct WorkoutLogTests {
    private let calendar = Calendar.current
    private var monday: Date { calendar.date(from: DateComponents(year: 2027, month: 1, day: 4))! }
    private func day(_ n: Int) -> Date { calendar.date(byAdding: .day, value: n, to: monday)! }
    private func workout(_ type: HKWorkoutActivityType = .running, on n: Int, at hour: Double = 9, minutes: Double = 30, id: UUID = UUID()) -> Workout {
        let start = day(n).addingTimeInterval(hour * 3_600)
        return Workout(id: id, kind: WorkoutKind(type), start: start, end: start.addingTimeInterval(minutes * 60), minutes: minutes)
    }
    private func changes(_ workouts: [Workout], logs: [WorkoutLogs.Log] = [], off: [Date: Date] = [:], deleted: Set<UUID> = [], rule: WorkoutRule = .init(.cardio)) -> [WorkoutLogs.Change] {
        WorkoutLogs.changes(rule, since: monday, off: off, logs: logs, workouts: workouts, deleted: deleted)
    }

    @Test func aWorkoutLogsItsDay() {
        let run = workout(on: 0), game = workout(.pickleball, on: 2)
        #expect(changes([game, run]) == [.add(run, day: day(0)), .add(game, day: day(2))])
        #expect(changes([workout(.traditionalStrengthTraining, on: 0), workout(.walking, on: 1)]).isEmpty, "not its kind")
        #expect(changes([workout(on: 0, minutes: 3)]).isEmpty, "begun by mistake")
        #expect(changes([workout(on: -1)]).isEmpty, "from before it counted")
    }

    @Test func aDayIsOneLog() {
        let run = workout(on: 0, minutes: 20), game = workout(.pickleball, on: 0, at: 18, minutes: 70)
        #expect(changes([run, game]) == [.add(game, day: day(0))], "the longer says what it was")
        #expect(changes([run, game], logs: [.init(day: day(0), workout: run.id)]).isEmpty)
        #expect(changes([run], logs: [.init(day: day(0))]).isEmpty, "one by hand is left alone")
    }

    /// The same workout falls on another day when someone has travelled.
    @Test func oneWorkoutIsNeverTwoLogs() {
        let run = workout(on: 1)
        #expect(changes([run], logs: [.init(day: day(0), workout: run.id)]).isEmpty)
    }

    @Test func aLogTakenBackStaysOff() {
        let run = workout(on: 0), game = workout(.pickleball, on: 0, at: 18), taken = [day(0): day(0).addingTimeInterval(12 * 3_600)]
        #expect(changes([run], off: taken).isEmpty)
        #expect(changes([run, game], off: taken) == [.add(game, day: day(0))], "one done after it still counts")
        #expect(changes([run, game], off: [day(0): day(3)]).isEmpty, "the other one that day does not take its place")
    }

    @Test func onlyADeletedWorkoutTakesItsLog() {
        let run = workout(on: 0), game = workout(.pickleball, on: 0, at: 18), logs = [WorkoutLogs.Log(day: day(0), workout: run.id)]
        #expect(changes([], logs: logs).isEmpty, "a locked phone reads nothing")
        #expect(changes([], logs: logs, deleted: [run.id]) == [.remove(day: day(0))])
        #expect(changes([game], logs: logs, deleted: [run.id]) == [.move(day: day(0), to: game)])
        #expect(changes([], logs: [.init(day: day(0))], deleted: [run.id]).isEmpty)
    }
}

extension StoredTests {
    @MainActor @Suite(.serialized) struct WorkoutHabitTests {
        init() { Stores.clear() }

        private func made(_ title: String, _ perWeek: Int = 3) -> Habit {
            Adding.habit(Plan(title: title, name: title, summitOn: .now, legs: [.init(title: title, times: 0, perWeek: perWeek)]))
            return HabitStore.habits().last!
        }
        private func workout(_ type: HKWorkoutActivityType, minutesAgo: Double = 0, minutes: Double = 45) -> Workout {
            let end = Date.now.addingTimeInterval(-minutesAgo * 60)
            // It began today, however early this is run.
            return Workout(kind: WorkoutKind(type), start: max(end.addingTimeInterval(-minutes * 60), Date.now.startOfDay), end: end, minutes: minutes)
        }

        @Test func aRunIsCardioAndHIITIsStrength() throws {
            let cardio = made("Cardio"), strength = made("Strength training")
            #expect(cardio.trackKind == .workout && strength.trackKind == .workout)
            #expect(WorkoutWatch.take([workout(.pickleball, minutes: 72)]))
            #expect(cardio.todayCompletion?.workoutText == "Pickleball, 1h 12m" && !strength.isCompletedToday && cardio.completionsThisWeek == 1)
            #expect(WorkoutWatch.take([workout(.highIntensityIntervalTraining, minutes: 25)]))
            #expect(strength.todayCompletion?.workoutText == "HIIT, 25m" && cardio.completions?.count == 1)
        }

        @Test func readAgainItChangesNothing() {
            let cardio = made("Cardio"), run = workout(.running)
            #expect(WorkoutWatch.take([run]) && !WorkoutWatch.take([run]) && cardio.completions?.count == 1)
        }

        @Test func undoneItStaysOffAndTheNextOneCounts() throws {
            let cardio = made("Cardio"), run = workout(.running, minutesAgo: 1)
            WorkoutWatch.take([run])
            cardio.removeLog(on: .now, in: HabitStore.context)
            #expect(!WorkoutWatch.take([run]) && !cardio.isCompletedToday)
            var later = workout(.pickleball)
            later.end = .now.addingTimeInterval(60)
            #expect(WorkoutWatch.take([run, later]) && cardio.todayCompletion?.workoutName == "Pickleball")
        }

        @Test func slidByHandItIsNotLoggedAgain() {
            let cardio = made("Cardio")
            cardio.log(in: HabitStore.context)
            #expect(!WorkoutWatch.take([workout(.running)]) && cardio.todayCompletion?.workoutText == nil)
            cardio.removeLog(on: .now, in: HabitStore.context)
            #expect(!WorkoutWatch.take([workout(.running, minutesAgo: 1)]), "and taken back it is not put there by what was already done")
            cardio.log(in: HabitStore.context)
            #expect(cardio.isCompletedToday && cardio.workoutsOff.isEmpty)
        }

        @Test func deletedInHealthItGoesAndMayComeBack() {
            let cardio = made("Cardio"), run = workout(.running), again = workout(.running)
            WorkoutWatch.take([run])
            #expect(!WorkoutWatch.take([]) && cardio.isCompletedToday)
            #expect(WorkoutWatch.take([], deleted: [run.id]) && !cardio.isCompletedToday)
            #expect(WorkoutWatch.take([again]) && cardio.isCompletedToday, "nobody took it back here")
        }

        @Test func aHabitNobodyLinkedIsLeftAlone() {
            let read = Stores.habit("Read"), run = Stores.habit("Run")
            #expect(!WorkoutWatch.take([workout(.running)]) && !read.isCompletedToday && !run.isCompletedToday)
        }

        @Test func theFormKeepsIt() throws {
            var draft = HabitDraft(), named = HabitDraft()
            draft.title = "Gym 3 times a week"
            draft.follow(HabitGuess.read(draft.title), named: &named, base: HabitDraft())
            #expect(draft.kind == .workout && draft.workouts == WorkoutRule(.strength) && draft.weeklyTarget == 3)
            let habit = draft.makeHabit(sortOrder: 0)
            HabitStore.context.insert(habit)
            #expect(habit.workouts == WorkoutRule(.strength) && habit.workoutsSince == Date.startOfWeek(for: .now))
            var edited = HabitDraft(habit: habit)
            #expect(edited.kind == .workout && edited.workouts == WorkoutRule(.strength))
            edited.setKind(.manual)
            edited.apply(to: habit)
            #expect(habit.workouts == nil && habit.workoutsSince == nil && habit.trackKind == .manual)
        }

        /// A kind turned on today says nothing of the weeks before.
        @Test func changingWhatCountsDoesNotFillInThePast() throws {
            let cardio = made("Cardio")
            cardio.workoutsSince = Date.now.startOfDay.adding(days: -50)
            let old = (1...5).map { n in
                let start = Date.now.startOfDay.adding(days: -7 * n - 1).addingTimeInterval(36_000)
                return Workout(kind: WorkoutKind(.highIntensityIntervalTraining), start: start, end: start.addingTimeInterval(1_800), minutes: 30)
            }
            var draft = HabitDraft(habit: cardio)
            draft.apply(to: cardio)
            #expect(cardio.workoutsSince == Date.now.startOfDay.adding(days: -50), "an edit of something else")
            draft.workouts.set(WorkoutKind(.highIntensityIntervalTraining), to: true)
            draft.apply(to: cardio)
            #expect(!WorkoutWatch.take(old) && cardio.completions?.isEmpty != false && cardio.workoutsSince == Date.startOfWeek(for: .now))
        }

        @Test(arguments: [("Gym 3 times a week", "Gym"), ("Run or play pickleball 3 times a week", "Run or play pickleball"), ("iPhone off at 10", "iPhone off at 10"), ("Read 20 min", "Read 20 min"), ("Cardio", "Cardio")])
        func aNewHabitIsCalledWhatItIs(_ typed: String, _ title: String) {
            var draft = HabitDraft(), named = HabitDraft()
            draft.title = typed
            draft.follow(HabitGuess.read(typed), named: &named, base: HabitDraft())
            #expect(draft.newTitle(named: named) == title)
            draft.weeklyTarget = 6
            #expect(draft.newTitle(named: named) == typed, "a plan of their own says something else")
        }

        /// The list where goals are added makes the same habits.
        @Test(arguments: [("Cardio 3 times a week", "cardio", 3), ("Strength training 3x a week", "strength", 3), ("Work out 3 times a week", "any", 3), ("3 workouts a week", "any", 3),
                          ("Pickleball twice a week", "+79", 2), ("Go to the gym 4 times a week", "strength", 4), ("Run 3 times a week", "+37", 3)])
        func typedWithTheGoalsItIsLinked(_ typed: String, _ raw: String, _ times: Int) throws {
            let draft = GoalDraft(typed)
            #expect(draft.isHabit, "\(typed)")
            _ = Adding.add([draft])
            let habit = try #require(HabitStore.habits().first)
            #expect(habit.workouts?.raw == raw && habit.weeklyTarget == times, "\(habit.title), \(habit.workoutsRaw), \(habit.weeklyTarget)")
        }

        @Test func sayingASportLogsTheHabitItCountsFor() {
            Preload.fill()
            let cases = [("I went for a run", "Cardio"), ("played pickleball", "Cardio"), ("played pickleball for an hour", "Cardio"), ("I played soccer", "Cardio"), ("swam this morning", "Cardio"),
                         ("went on a bike ride", "Cardio"), ("did some cardio", "Cardio"), ("did HIIT", "Strength training"), ("did a HIIT workout", "Strength training"), ("lifted weights", "Strength training"),
                         ("went to the gym", "Strength training"), ("did strength training", "Strength training"), ("went to a soccer match", "Go to a soccer match"),
                         ("entered a pickleball tournament", "Enter a pickleball tournament"), ("ran a half marathon", "Run a half marathon"), ("hiked a mountain", "Hike a mountain"),
                         ("rode a horse", "Ride a horse"), ("benched 205", "Bench 225 lb"), ("flossed", "Floss")]
            for (said, title) in cases {
                let heard = HeardParser(Voice.climbs()).read(said)
                #expect(heard.entries.map { Voice.climb($0.goalID)?.title } == [title], "\(said)")
            }
            for said in ["watched soccer on TV", "bought new running shoes", "I didn't run", "going to run tomorrow"] {
                #expect(HeardParser(Voice.climbs()).read(said).entries.isEmpty, "\(said)")
            }
        }
    }
}
