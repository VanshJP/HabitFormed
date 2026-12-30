# CLAUDE.md

Guidance for anyone, person or agent, working in this repo.

## What this is

**Habit Formed** is an iOS app for the few big things you want from a year.
A goal is a lot of small steps. The app knows the whole plan, and puts one
step in front of you as one real-looking thing you can touch.

The best session lasts five seconds: open, press or turn it, leave. Success is
time spent on the goal, not in the app.

## Principles

When two ideas compete, the one higher on this list wins.

1. **One thing at a time.** A screen asks one thing or says one thing. If it
   needs a caption to explain it, redesign it.
2. **The app does the thinking.** Never ask for what can be worked out. Every
   goal starts with a plan already written; the person only corrects it.
3. **Reasons not to open it.** Anything that can happen in the widget, by
   voice, in the reminder or by itself (Apple Health) should.
4. **Every step counts and none is ever taken away.** No streaks, no misses,
   no overdue, no red. A day with nothing looks like a day still to come.
5. **Say a thing once.** A fact appears in one place on a screen.
6. **The same with thirty goals as with three.** A day asks for a handful of
   steps, however many goals there are. What must grow grows downward.
7. **Never write what was not meant.** What is saved changes the moment
   someone acts, and the picture catches up. Anything unsure waits for Set.
   Everything can be undone.
8. **Add nothing without taking something out.** No settings screen, tabs,
   dashboards, badges, points, tips or onboarding.

## The model

One shape fits every goal. There is no goal type to choose, and none is named.

- **`Goal`**: a title, the day it is for (`summitOn`), the day it starts
  (`startsOn`), and sometimes a number to reach (10,000 users, 170 lb, a time).
- **`Leg`**: one stretch of the plan, in order. "Run 2 miles", 12 times, 3 a
  week. `perWeek == 0` is done once ("Book a guide"). `everyDays` is for what
  comes round less than weekly ("Finish a book", every 14 days). A leg with a
  `gate` ends when the goal's number gets there (100 users), not when the times
  are done. A leg with `adds` moves the number by itself ("Move $100").
- **`Step`**: one time a leg was done, on a day. A day can hold several.
- **`Reading`**: the goal's number as the person gave it, on a day.

`Climb` is the plain value made from a goal, and the only place its sums are
done: current leg, altitude, what a day asks, pace, weeks, dial. Views, the
widget, the card, the reminder and voice all read `Climb`; none works anything
out itself. Its words (climb, camp, summit, trail, altitude) come from an
earlier look. They never show on screen; do not add more.

- **Altitude** (0 to 1) is how much of the plan is behind you, each leg sized
  by its weeks. Steps carry you toward a gate but only the number lets you in,
  so altitude there is capped just below it.
- **A day asks** for the current leg only. Times a week are spread out by the
  app (3 a week leaves a day between), and once the week's are done the leg
  rests until the next week. Any step can still be taken from its goal.
- **A day across goals** (`Today.swift`) holds at most `handful` (5) steps: what
  cannot be put off without losing its week, then whatever was left longest,
  then whatever had the fewest steps lately. The choice does not change as the
  day is lived. The rest is `waiting`, never lost. Read a day through these,
  never goal by goal.
- **The last leg**, when it is done once, is the thing itself and waits for its
  day.
- **A number** is asked for about once a week, never more. Passing a gate puts
  every leg before it behind you, and the last gate is always the goal's
  number. `Climb+Trail` keeps both true when a plan is edited.

Example plans, which every change to the model must still fit:

| Goal | Plan |
|---|---|
| Half marathon in May | Pick your race, run 2 miles x12 (3 a week), run 3 miles x12, ... run the half marathon |
| Climb Mount Rainier | Book a guide, hike with a pack x8 (2 a week), ... climb Mount Rainier |
| 10,000 users | Ask one person to try it until 10 users, post where your users are until 100, ... |
| Read 15 books | Finish a book x15 (every 24 days, adds 1) |
| Weigh 170 lb | Walk for 30 minutes until 179, cook dinner at home until 170 |
| Save $5,000 | Move $100 to savings (1 a week, adds 100) |
| Quit sugar | A day without sugar x30 (7 a week), ... |
| Meditate every day | Meditate for 5 minutes x30 (7 a week), 10 minutes x60, ... |

## The four instruments

The app picks one for the step in front of you (`Climb.dial`, `Dial.instrument`).
Nobody chooses one and no word on screen names them.

| Instrument | When | How it works |
|---|---|---|
| **Wheel** | Counting down, and numbers with no better thing | Number drums. Pull or tap to count one. A number you give is turned digit by digit, or tapped and typed, then Set |
| **Key** | Something done once | Press, and it stays down |
| **Week** | Every day | Seven keys, Monday to Sunday or as the calendar has it. Today's stands up to be pressed; a blank one from this week still can be |
| **Scale** | Weight and body fat | A tape behind a window, and a needle. Drag it, then Set |

- One instrument on a screen, and it never leaves: it rolls or changes to the next.
- **A tap checks off, a second tap takes it back.** A pull down always counts
  one more, a pull up takes one back. A step of once a day refuses a second.
- **They are real things, sticking out of the screen.** What is pressed or
  pulled stands out of a dark well, with sides, rounded edges and a shadow,
  seen from a little below as a phone is held. Only the scale, which is read,
  turns behind its window. Do not flatten them.
- **They are one family.** One material, one light from above, one viewpoint.
  Two sizes of opening, one widest width, one gap, and whatever stands out
  stands out by the same amount. A new part takes its sizes from `Bench` and
  `Barrel`, never its own.
- **The shape says what to do.** A dish is pressed. Fine ridges are turned, and
  are only there where a thumb can turn something. What is up can be pressed;
  what is down has been. In a week today's key stands highest, a done one is
  down, and the rest are in between.
- **Nothing is there that says nothing.** No tray around a part, no noughts
  before a number. On a drum one digit is read, and the faint edge of the next
  on either side is what says that it turns.
- `Shared/Instruments` draws all four from plain values. `Tools/Art` traces each
  once for day and once for night, in layers: the well and its shadow, where the
  part is, the light on it, the shine. Colour, digits and marks are drawn live
  between them, so the art suits any panel. The app, widget and card use the
  same views. A shadow may fall past an instrument's own box: never clip it.
- In the widget a picture is swapped, never faded or stretched into the next.

## The guide

`Guide` turns what someone typed or said into a `Plan`, on the device. No
servers, no accounts, no analytics, ever.

1. `Reader` takes out the day and the number.
2. `Library` has plans written by hand for common goals, and one shape for
   anything counted ("post 100 videos"). It always wins.
3. Apple's on-device model writes a plan for anything else. Its reply is
   checked and trimmed like any input.
4. A plain plan that suits anything, when there is no model.

The first leg is always something a person could do today, in minutes. What
someone corrects in a plan is kept when they move its day.

## Voice

One sentence can log several goals, correct a number, take something back or
start a goal. `Voice.hear` is the one way in, for the microphone, Siri and the
control.

- The on-device model and the rules (`HeardParser`) both read the sentence.
  What they agree on is written. Anything else, and any number or day that was
  said and not understood, waits on its instrument for one tap. The button says
  what it will write ("Log it for yesterday").
- A number is never the model's: it must be in what was said.
- `Logbook` writes every step and number, by touch or by voice, and each act
  leaves one `Receipt` that Undo takes back whole. A second tap takes back that
  step alone.
- Where nothing can be heard (the simulator, or a microphone turned down) the
  same button has the sentence typed.

## Screens

- **Home** (`Home/`): what you want, today's step, its instrument, then the other
  steps of today as rows, then every other goal. Tap a row and the instrument
  becomes its. When a step is done it goes to the next by itself; when all are,
  orange fills the screen with the year so far, a dot for each day. At the foot:
  Undo, say it, new goal.
- **New goal** (`NewGoal/`): one question, typed or said. Then the plan: how
  many steps it is on the wheel, each of them under it, Start.
- **Goal** (`GoalPage/`): its year in dots, the plan with the current step
  marked. The number, the day and every step are changed by tapping them.
- **Share** (`Share/`): a card of the year or one goal, texted to your people.

The widget (`Habit Formed Widget/`) is the instrument of the next step, pressed in
place.

## Look

One quiet object, lit well, on a plain panel.

- **The panel** is one flat colour, light by day and dark at night. Words sit
  straight on it. No cards, plates, borders or shadows drawn in code: depth
  belongs to the instruments. A hairline may part two rows. System sheets, menus
  and the keyboard keep their system look.
- **Orange is you**: what you did, and the one button that keeps it. Never
  anything else, so an instrument has none until it is touched. A wheel turns
  orange only on the digits today changed, a scale only along what it moved.
- **Type** is the system font through `Font.face(_:)`, which scales with
  Dynamic Type.
- **Motion** has weight. Drums roll and land, and rest in each digit. A key goes
  down as fast as a finger and comes up on its spring. Everything holds still
  under Reduce Motion: use the `Motion` tokens through `withMotion` and
  `.motion(_:value:)`, never `.animation` alone.
- **Touch** goes through `Haptics`, with its small sounds (`Clicks`), which
  follow the silent switch. A press is felt on the way down, a lift on the way
  up, and a finger can slide off a key to change its mind.

## Copy

Plain, short, sentence case. Say what a thing is, not how to feel about it:
"goal", "step", "9 left", "Done for today". No exclamation marks, no em dashes,
no "we miss you", nothing about falling behind.

## Code

```
Shared/                 app and widget: Model, Climb, Instruments, Look, Intents
Habit Formed/           the app: App, Home, NewGoal, GoalPage, Share, Guide, Voice, Services
Habit Formed Widget/    the widget extension
Tests/                  Swift Testing: Climb, Guide, Heard, drafts, cards, reminders, Health
Tools/                  what bakes the art and the sounds; not part of any target
```

- iOS 26, SwiftUI, SwiftData, Swift 5 mode with main-actor default isolation
  in every target. Pure values are `nonisolated` and `Sendable`.
- Folders are synchronized groups: add a file and it is in the target. Do not
  edit `project.pbxproj` to add files.
- The store is `Summits.store` in the App Group, so the widget reads it
  directly (`Store`). The old app's `default.store` is left alone; never open,
  migrate or delete it. New stored properties need a default; never rename or
  remove one.
- Steps and numbers are written by `Logbook`, so they can be undone, and by
  Apple Health. A plan is changed by `Goal`'s own methods, then
  `Store.didChange()`, which saves, reloads the widget and rebuilds the reminder.
- Days are kept as `DayKey` numbers (20270531), so May 31 stays May 31 when
  someone travels. Never store a midnight.
- One main type per file, views under about 150 lines, comments only for what
  the code cannot say.
- The widget's button is a `LiveActivityIntent` so it runs in the app's
  process and there is one writer.

```sh
xcodebuild -project "Habit Formed.xcodeproj" -scheme "Habit Formed" \
  -destination "platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2" build
```

Debug builds take `-demo year` (five goals), `many` (fourteen), `crowd` (twice
that), a number for that many, `new`, `done` or `empty`, and `-open` with a
screen; see `Demo`. Demo data is in memory and never touches the store.

Run the tests after touching `Climb`, `Guide` or `Voice`. Look at every visual
change in the simulator, in day and night, before calling it done.
