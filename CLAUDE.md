# CLAUDE.md

Guidance for anyone, person or agent, working in this repo.

## What this is

**Habit Formed** is an iOS app for one person: the habits they do, and the goals
they have for the year. Two pages, one over the other.

- **Today** has the habits. Each is a tile you slide to log.
- **Goals**, a swipe up from there, says how the year is going.

And what was done can be said out loud, on either page or to Siri.

The best session lasts five seconds: open, log what you did, leave.

## Principles

1. **Only habits are on Today.** What is done once (a comedy show), what is counted
   over a year (20 books) and what comes by itself (VO2 max) never goes there.
2. **Done where it is seen**, in one touch, and taken back in one.
3. **It looks like an iOS app.** System colours, type, lists, sheets and controls.
   No gradients, glows, glass cards or pictures. The only colours of our own are the
   ones habits wear, and what is behind the two pages (`Backdrop`).
4. **Never write what was not meant.** Anything unsure is asked about, and
   everything has an Undo.
5. **Say a thing once** on a screen.
6. **Add nothing without taking something out.** No tips, points or badges.

## Today (`App/`, `Views/`)

- `MainView` is one scroll view with `TodayView` and then `GoalsView`, each at least
  as tall as the screen. `TwoPages` has a swipe rest on one or the other, never
  between, and a hard throw stops where its own page ends. The page off screen fades
  as it goes under a bar. Its height is not taken while the bar at the foot is grown
  (`viewport`), or the page would move as it listens.
- A swipe up may begin on a slide's knob: `SidewaysPan` takes the thumb only when it goes
  to the right.
- `MainBar` is the foot of both: "Say what you did", and the way to the other page.
- A habit is logged once a day. A tile (`HabitTileView`) has the slide
  (`SlideToLogTrack`), a timer, or what Apple Health has of it, by
  `Habit.trackKind`. Done, it is filled with its colour, and says when it was logged or by
  what workout ("Pickleball, 1h 12m").
- Another day is picked in the week at the top or under the month. A day gone by is
  slid too, and loses its log only from the long-press menu.
- `DayLedger` is the only place that says what a day asked for and had. Weekly habits
  ask nothing of a day. An interval habit asks again so many days after its last.
- **Behind both pages** is a `Backdrop`, picked in Settings: contours, waves, ridges, stars,
  dots, stripes or plain. Each is quiet, in lines and flat colour close to its paper, with room
  left empty (`Theme/Backdrops/`), with a
  paper, a card and an ink for light and for dark, and goes up a little slower than the page.
  Words straight on it take `.onPaper()`, which keeps its lines off them, and a card takes its
  colour from it (`.card()`). Lists, sheets and the report have none.
- History, Settings, a habit's page and its form are plain lists. The report
  (`Views/Report/`) is one card each for a day, a week and a year, to send.

## Goals (`Goals/`)

- `GoalFace` is a goal as its tile shows it: its shelf, its line and the one thing its
  button does. Views work nothing out themselves.

| Shelf | What is there | Its button |
|---|---|---|
| In progress | Books, songs, restaurants | One more |
| | Bench, users, body fat | The dial |
| | A month without caffeine | Done today, or not |
| One time | A comedy show, a half marathon | Done, or not |
| From Apple Health | VO2 max, sleep, steps | None. They are readings, and are not counted among the goals |

- `Climb` is the plain value made from a `Goal`, and the only place its sums are done.
  A `Leg` is what is done for it, a `Step` one time it was, a `Reading` its number on a
  day. Its words (climb, leg, summit) are from an earlier version and never show.
- **The dial** (`Number/`): a ruler under a needle, dragged from where the number was, or the
  number typed. `Ruler` says how much a mark is: 0.1 of body fat, 5 lb of a bar, 10 of a few
  thousand users. When nobody has said where a number is, it is empty, the keyboard is open and
  Save is off. A goal's page has it for what is counted too. Its marks are made again for a number
  typed, and never while it is dragged: they would move under the needle, and the two come apart.
- A number that did not begin at nothing says "185 lb, goal 225 lb", since its bar is how
  far it came from where it started. The first number given is where it starts
  (`startIsUnsaid`), and nothing is made up before that.
- **Adding** (`Adding/`): a line for each, typed, pasted, said, or read from a photo.
  Under each is where it goes: what comes round every week is a habit on Today
  (`GoalDraft.isHabit`), and everything else a goal. Nothing is made before Add.
- **The sheet for 2027** (`Preload`): put in once, on the first launch of all. Floss is
  a habit, unless one with that in its name is there, and the other 23 are goals. With it come
  Cardio and Strength training, 3 a week each, and a habit already there with a name about
  working out is linked to workouts and not added twice. What was deleted stays gone. Take it
  out before anyone else has the app.

## The guide (`Guide/`)

`Guide.goal` makes a `Plan` of what was typed, on the device and at once. `Reader` takes
out the day, the number and how often. The words that are left are its name. `Library`
knows which number is meant ("lose 20 pounds") and how often a thing is usually done.

## Apple Health

It is only read, and only asked for what is used, when it is first wanted.

- **A workout is a log** (`Workouts/`): one from the watch, or any app that writes to Health, of
  5 minutes or more logs its day for each habit it counts for, and nobody has to. The slide
  stays, for a day without the watch.
  - `WorkoutRule` says which count: any, cardio, strength, or some picked. HIIT is strength, and
    walks count for nothing unless picked. The group is kept, not its kinds, so that a new one counts.
    `WorkoutRule.read` takes it from the name, and only from one that is all about working out.
  - `WorkoutLogs.changes` decides everything and is pure. A day taken back stays off for what had
    ended by then (`workoutsOff`). A log goes only when Health says its workout was deleted, and
    another of that day takes its place. One by hand is never touched. It starts with the week
    the habit was linked in.
  - `WorkoutWatch` reads, and is the only part that needs Health. `-workouts "pickleball 72|hiit 25"`
    shows it in the demo, and the simulator's Health app can add one by hand.
- `HealthKitService` checks off the habits that are a total (steps, sleep), and fills in the report.
- `HealthWatch` reads the numbers of goals (`HealthNumber`), where the goal's own switch is
  on. Steps are all since the goal began, and sleep an average of its nights, reached only
  when its last day is over.
- What is lifted is in pounds too: "Bench 225" is never what you weigh (`Guide.health`).
- A day given by hand stays as it was given. A reading goes when Health says it was
  deleted, and never because it is missing. Half or twice the goal is someone else.

## Voice (`Voice/`)

One sentence can log several habits and goals, correct a number, take something back or
ask for new things. `Voice.hear` is the one way in, for the microphone, Siri and the control.

- A habit is read as a `Climb` too (`Habit.climb`), so one parser reads everything. What
  is a total in Apple Health is left out (`Voice.climbs`). One that workouts log also answers to
  their names (`WorkoutRule.spoken`): "played pickleball" is Cardio.
- The on-device model and the rules (`HeardParser`) both read the sentence. What they agree
  on is written. The rest is asked about at the foot of the page, one at a time. Said by its
  own name ("finished a book"), it is that, whatever else the model thinks is close.
- A number is never the model's: it must be in what was said. Nothing rises or falls from a
  number nobody gave: "lost 1%" is then answered with "Body fat has no number yet".
- `Logbook` writes every step, number and spoken habit. Each act leaves one `Receipt`, which
  Undo takes back whole. A yes to what was asked joins the receipt of its sentence. It takes a habit's log only if that is still the one it wrote.
- New things said (`Wishes`) open the list where goals are added. The model may leave
  words out, and never put one in.
- `Ear` listens. How long a pause ends the sentence goes by its words (`Pause`).
- Where nothing can be heard (the simulator, or a microphone turned down), it is typed.

## What is kept

- **Habits** are in `default.store` in the App Group (`HabitStore`), the same file since the
  first versions. It has years in it: never rename or delete it. If it will not open the app
  says so, and does not go on with an empty one.
- **Goals** are in `Summits.store`, beside it (`Store`).
- New stored properties need a default. Never rename or remove one. `YearGoal` is what
  goals were in December: nothing shows it, and it stays so that the file opens.
- A goal's days are `DayKey` numbers (20270531), so May 31 stays May 31 when someone travels.
- The widget is drawn whole each time (`.id(page)`), never faded from one to the next: in the
  simulator the small one stayed as it was after its own press.
- The widget reads a snapshot (`WidgetStore`), and its button runs in the app
  (`LogHabitIntent`), so there is one writer.

## Copy

Plain, short, sentence case. Say what a thing is, not how to feel about it. No
exclamation marks, no em dashes, nothing about falling behind.

## Code

```
Shared/                 app and widget
Habit Formed/           App, Views, Workouts, Goals, Guide, Voice, Intents, Models, Services, Theme, Extensions
Habit Formed Widget/    the widget, the timer's Live Activity, the control that listens
Tests/                  Swift Testing
```

- iOS 26, SwiftUI, SwiftData, Swift 5 mode with main-actor default isolation in every
  target. Pure values are `nonisolated` and `Sendable`.
- Folders are synchronized groups: add a file and it is in the target. Do not edit
  `project.pbxproj` to add files.
- One main type per file, views under about 150 lines, comments only for what the code
  cannot say.
- Sizes are in `AppLayout`, motion goes through `withMotion` and `.motion(_:value:)`, which
  hold still under Reduce Motion, and touch through `Haptics`.
- The bar at the top has nothing in it over the goals, and is kept visible all the same. Without
  that it went, the page grew, turned back to Today, and the app froze going round.
- An `onGeometryChange` that flips back within one frame loses the second change. `MainView`
  has the goals wait until the page has its height for that reason.

```sh
xcodebuild -project "Habit Formed.xcodeproj" -scheme "Habit Formed" \
  -destination "platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2" build
```

Debug builds take `-demo sheet` (the goals it comes with, and habits with two months behind
them; with `-lived 1` some numbers too), `year`, `plans`, `done`, `empty`, and `-open` with a
screen: see `Demo`. `-pref.backdrop waves` has that behind it. Demo data is in memory and never touches the stores, and neither do the
tests. The simulator has no speech recognition: `-speak "flossed and ran"` plays the words, and
`-say` logs what came of a sentence.

Run the tests after touching `Climb`, `Guide`, `Voice` or `Workouts`. `EveryGoalTests` logs and undoes every
goal there is, by touch and by saying it: a new kind of goal goes in there. `-open goals` turns the
page as the button does, so look that the app is still after it. Look at every visual change in the
simulator, light and dark, before calling it done, and once with no arguments: a store with
one habit in it shows what the demo does not.
