# CLAUDE.md

Guidance for anyone, person or agent, working in this repo.

## What this is

**Habit Formed** is an iOS app for the few big things you want from a year.
A goal is a lot of small steps. The app knows the whole plan, and puts the step
each goal is on in front of you as a real-looking thing you can touch.

The best session lasts five seconds: open, press what you did, leave. Success is
time spent on the goal, not in the app.

## Principles

When two ideas compete, the one higher on this list wins.

1. **Seen and done in the same place.** Every goal is on one page, and what was
   done is logged where it is seen, in one touch: nothing to open, pick or
   confirm first. If it needs a caption to explain it, redesign it.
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
   someone acts, and the picture catches up. Scrolling past, or a swipe back,
   writes nothing. Anything unsure is asked about. Everything can be undone.
8. **Add nothing without taking something out.** No settings screen, tabs,
   dashboards, badges, points, tips or onboarding.
9. **Friends are one tap away.** Sending a card is always in reach, from Home and
   from each goal, never only on some days or behind a menu.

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
- **The board** (`Board.swift`) is Home as plain values: the scales, a key for
  each step the day asks, a key for each of the rest that can wait, and a line
  for each goal. The keys are the ones the day began with, so nothing moves as
  they are pressed.
- **A number given by hand** (weight, body fat, users) is always on its goal, any
  day. Weighing in is never a step, so it never gets a button: an old "Weigh in"
  step counts as done (`isOnlyTheNumber`). The day asks for it about once a week,
  never more. Passing a gate puts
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

## The machine

Home is one object, not a list of widgets. Three parts, and each does one thing:

- **The counter shows.** Every step so far, all goals together. It is never
  touched. Under it the year is a band of dots, where there is room.
- **The key logs.** One wide key to a step, with the step's name on it and a
  lamp. Press anywhere on it: it goes down, stays down, and its lamp lights.
  Press it again and it is taken back.
- **The scale weighs.** Weight and body fat, always. A tape behind a window, and
  a needle. Slide it and let go, or tap it and type. Saved at once.

So what stands up is what is left to do, and a day done is a row of small
lights. A number that is only typed (users, a time) has a key as well: it asks
for the number, then lights. What can wait stands lower, below the day's own.

At the foot three small round keys are tools, not steps: share, say it, new goal.
They come back up by themselves, have no lamp and never turn orange. The
microphone stays down for as long as it listens, and its mark moves with the voice.

A goal's page has two more, for what a key at Home does not say. `Climb.dial` and
`Dial.instrument` pick them; nobody chooses one, and no word on screen names it.

- **The week**: seven small keys, Monday to Sunday or as the calendar has it, for a
  step of every day. Any day of the week so far can be pressed.
- **The wheel**: number drums that count what is left. A pull down counts one
  more, however many times, and a pull up takes one back.

What holds for all of them:

- **On Home only a tap logs, and only the scale slides**, sideways, so a thumb can
  scroll from anywhere. A slide that starts by the edge of the screen is a swipe
  back.
- **They are real things, sticking out of the screen.** They stand out of a dark
  well, with sides, rounded edges and a shadow, seen from a little below as a
  phone is held. Do not flatten them.
- **They are one family.** One material, one light from above, one viewpoint, one
  gap. A new part takes its sizes from `Bench` and `Barrel`, never its own.
- **The shape says what to do.** What is up can be pressed; what is down has
  been. Wide is a step, round is a tool. Fine ridges are turned, and are only
  there where a thumb can turn something.
- **Nothing is there that says nothing.** No tray around a part, no noughts
  before a number. On a drum one digit is read, and the faint edge of the next
  on either side is what says that it turns.
- `Shared/Instruments` draws them from plain values. `Tools/Art` traces each once
  for day and once for night, in layers: the well and its shadow, where the part
  is, the light on it, the shine. Colour, digits, words and lamps are drawn live
  between them. `StepKey` is the only one that is stretched: its corners and lamp
  stay as they are while it grows with its words. A shadow may fall past an
  instrument's own box: never clip it.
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
  said and not understood, is asked about at the foot of Home, one at a time. The
  button says what it will write ("Log it for yesterday").
- The note after says the day when it was not today ("Yesterday: Run 4 miles").
- A number is never the model's: it must be in what was said.
- `Logbook` writes every step and number, by touch or by voice, and each act
  leaves one `Receipt` that Undo takes back whole. A second tap takes back that
  step alone.
- Where nothing can be heard (the simulator, or a microphone turned down) the
  same button has the sentence typed.

## Screens

- **Home** (`Home/`): the counter, the scale, the day's keys (a handful at most),
  the keys that can wait, then a line for each goal with how far it has come.
  Tap a goal for its page. At the foot, always: Share, say it, new goal, and over
  them one line for what was just written, with Undo. The page goes in under the
  foot at an edge, not a fade; with nothing under it there is no edge. Nothing
  moves as things are done. `Room` fits the counter to the phone, so the keys come
  up to the thumb. When a goal is reached the page is its own: every step it took,
  lit.
- **New goal** (`NewGoal/`): one question, typed or said, and under it a blank key.
  As soon as the words are understood the key comes up with the first step on it.
  Then the plan, and Start.
- **Goal** (`GoalPage/`): its instrument, large, its year in dots, the plan with
  the current step marked. The day and every step are changed by tapping them.
  Share is in the bar.
- **Share** (`Share/`): a card of the year and one of each goal to swipe between,
  and your friends under it as circles. One tap on a circle and the card is in
  Messages, addressed. People picked together are texted together (`Chat`), and
  are kept on the device. Share sends it any other way.

The widget (`Habit Formed Widget/`) is the same keys, pressed in place: the next
one filling the small size, the next two, or the whole day in the large one,
where a key stays where it is once it is down.

## Look

Quiet objects, lit well, on a plain panel.

- **The panel** is one flat colour, light by day and dark at night. Words sit
  straight on it. No cards, plates, borders or shadows drawn in code: depth
  belongs to the instruments. A hairline may part two rows, and the foot has an
  edge. System sheets, menus and the keyboard keep their system look.
- **Orange is today, and it is small**: the lamp of what you did, the digits it
  changed, today's dot, the needle once you moved it. It is never a field, a bar
  or a button. With nothing done yet there is none on Home. Only a goal
  reached has more: a dot for every step it took.
- **The one button on a sheet** is ink, and there are never two.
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
Habit Formed/           the app: App, Home, Touch, NewGoal, GoalPage, Share, Guide, Voice, Services
Habit Formed Widget/    the widget extension
Tests/                  Swift Testing: Climb, Board, Guide, Heard, drafts, cards, reminders, Health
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
- The widget's key is an intent that runs in the app's process, so there is one
  writer. From iOS 27 it is `PressStepIntent`, which says so by
  `allowedExecutionTargets`. Before that only a `LiveActivityIntent` does, after
  which the simulator took no other key for three seconds.
- A press has the system draw the widget again, and the next press is lost if it is
  still down when that lands. Keep it quick: today and tomorrow only, and nothing
  drawn twice (`WidgetPicture`). It took about 0.2 s in
  the simulator; at 0.4 s, quick presses were lost.

```sh
xcodebuild -project "Habit Formed.xcodeproj" -scheme "Habit Formed" \
  -destination "platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2" build
```

Debug builds take `-demo year` (five goals), `many` (fourteen), `crowd` (twice
that), a number for that many, `new`, `done` or `empty`, and `-open` with a
screen; see `Demo`. Demo data is in memory and never touches the store. The app
makes no sound in a simulator unless launched with `-sound 1`.

Run the tests after touching `Climb`, `Guide` or `Voice`. Look at every visual
change in the simulator, in day and night, before calling it done.
