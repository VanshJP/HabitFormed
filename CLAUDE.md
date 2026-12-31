# CLAUDE.md

Guidance for anyone, person or agent, working in this repo.

## What this is

**Habit Formed** is an iOS app for the few big things you want from a year.
A goal is a number to reach, or one thing to do. What you do for a goal is a goal
of its own, connected to it. Each is a real-looking thing in front of you that
you can touch.

The best session lasts five seconds: open, press what you did, leave. Success is
time spent on the goal, not in the app.

## Principles

When two ideas compete, the one higher on this list wins.

1. **Seen and done in the same place.** Every goal is on one page, and what was
   done is logged where it is seen, in one touch: nothing to open, pick or
   confirm first. If it needs a caption to explain it, redesign it.
2. **The goals are the person's own.** The app reads what was typed and never
   adds a step of its own. It works out the number, the day and how often, shows
   them, and one tap corrects them. Never ask for what can be worked out, and
   never say when: three times a week is any three times, on any days, and no
   screen asks which or names the next one.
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
What is made today is one of these:

| Typed | Comes to |
|---|---|
| Get 10,000 users, weigh 170 lb, save $5,000 | A number and no legs (`isOnlyNumber`). Given by hand, reached by the number alone |
| Lift for 30 minutes two times a week | One key, "Lift for 30 minutes", that goes on (`times == 0`) |
| Create five TikToks a week | One key, "Create a TikTok", 5 a week |
| Read 15 books | One key, "Finish a book", each adding 1 |
| Run a half marathon in May | Its name and the days left. One key, done once, in its last week |

- **`partOf`** connects one to another: lifting is for the weight, TikToks are for
  the users. It is optional and only one deep. Something to get to can have parts
  (`canHaveParts`); one thing to do can be a part (`canBePart`). A part does not
  move its goal's number. When its goal is gone it stands by itself.
- **A goal made before** may have a plan of many legs (`hasPlan`). It works as it
  always did, and "Remove these steps" on its page makes it as one is now
  (`simplified`). Nothing is changed unasked, and what was done still counts.

- **`Goal`**: a title, the day it is for (`summitOn`), the day it starts
  (`startsOn`), and sometimes a number to reach (10,000 users, 170 lb, a time).
- **`Leg`**: one stretch of the plan, in order. "Run 2 miles", 12 times, 3 a
  week. `perWeek == 0` is done once ("Book a guide"). `times == 0` goes on week
  after week and never ends. `everyDays` is for what
  comes round less than weekly ("Finish a book", every 14 days). A leg with a
  `gate` ends when the goal's number gets there (100 users), not when the times
  are done. A leg with `adds` moves the number by itself ("Move $100").
- **`Step`**: one time a leg was done, on a day. A day can hold several.
- **`Reading`**: the goal's number as the person gave it, on a day, or as Apple
  Health had it (`healthID`).

`Climb` is the plain value made from a goal, and the only place its sums are
done: current leg, altitude, what a day asks, pace, weeks, dial. Views, the
widget, the card, the reminder and voice all read `Climb`; none works anything
out itself. Its words (climb, camp, summit, trail, altitude) come from an
earlier look. They never show on screen; do not add more.

- **Altitude** (0 to 1) is how much of the plan is behind you, each leg sized
  by its weeks. Steps carry you toward a gate but only the number lets you in,
  so altitude there is capped just below it.
- **A day asks** for the current leg only. Times a week are never spread out: a
  leg is open every day until the week's are done, and rests until the next week.
  Any step can still be taken from its goal.
- **A day across goals** (`Today.swift`) holds at most `handful` (5) steps: what
  cannot be put off without losing its week, then whatever was left longest,
  then whatever had the fewest steps lately. The choice does not change as the
  day is lived. The rest is `waiting`, never lost. Read a day through these,
  never goal by goal.
- **The last leg**, when it is done once, is the thing itself and waits for its
  day. A goal that is only that has no key until its last week (`isAhead`), or one
  press would finish it months early. Done sooner, it is "Mark as done" in the menu
  of its page. What is done once for another goal is a step, and always has a key.
  So has one with no day said (`isUndated`): it counts down to nothing, and is
  never asked for.
- **The board** (`Board.swift`) is Home as plain values. `groups` is the page: each
  goal once, with its number, its own key and the keys of what is for it. What is
  weighed is first. With more than a handful of goals, those the day asks come
  next. Every goal has its name over it, and a key that would say it again says that
  it was done (`Ask.did`: "Did it today"), never that it is to be. The keys are the
  ones the day began with, so nothing moves as they are pressed.
- **A number given by hand** (weight, body fat, users) is always on its goal, any
  day. Weighing in is never a step, so it never gets a button: an old "Weigh in"
  step counts as done (`isOnlyTheNumber`). The day asks for it about once a week,
  never more. Passing a gate puts
  every leg before it behind you, and the last gate is always the goal's
  number. `Climb+Trail` keeps both true when a plan is edited.

Plans goals were made with before, which every change to the model must still fit:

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

- **The counter shows.** Every step so far, all goals together, at the top left.
  It is the smallest number on the page, and is never touched.
- **The key logs.** One wide key to a step, with the step's name on it, how the
  week stands under that, and a lamp. It works like the key of a tape deck: a push
  goes in past where it catches (`StepKey.deep`), then rests down with its lamp
  lit. Pushed again, it goes in a little and pops out, and the step is taken back.
  Held, it opens its goal.
- **The scale weighs.** Weight and body fat, always. A tape behind a window, and
  a needle, and the figure in words beside its goal's name (`WeightNow`), which
  changes as it is slid. Slide it and let go, or tap it and type. Saved at once. It turns like a
  good coffee grinder: stiff to start, geared down, with a seat at every tenth, and
  it stops where it is let go (`Collar`). It never coasts.

So what stands up is what is left to do, and a day done is a row of small
lights. A key has two heights, up and down, and no third. Any other number (users, dollars, a time) has
a strip under its goal's name (`NumberStrip`): drums, and marks beside them like
the level of a tape deck for how far it has come, orange for what today added. Turn
a digit right there, or tap anywhere on it and the number comes up large, to be
typed.

Every goal reads the same way down: its name, with how it stands beside it, its
number, its keys. The name is the largest word there is, and tapping it opens its
page. Goals are parted by space, not lines.

At the foot three small round keys are tools, not steps: share, say it, new goal.
They come back up by themselves, have no lamp and never turn orange. The
microphone stays down for as long as it listens, and its mark moves with the voice.

A goal's page has more, for what a key at Home does not say. `Climb.dial` and
`Dial.instrument` pick them; nobody chooses one, and no word on screen names it.

- **The week**: seven small keys, Monday to Sunday or as the calendar has it, for a
  step of every day, each with a lamp. Any day of the week so far can be pressed.
  A lit lamp is orange for today and ink for a day before; the key itself never
  takes a colour. A day with nothing looks like a day still to come.
- **The wheel** (`WheelTouch`): a drum that counts what was done, "1 of 3 this
  week", "9 of 24 books", with a round key for one less and one more on either
  side. Turn it up or down as far as you like, and it stops at nothing and at all
  there is to do (`Dial.room`), but not at a week's; a tap is one more. Up is done
  today. Down takes back the last ones it counts, whatever day they are of
  (`Climb.counted`), and up again straight after puts back those very ones.
- **The number drums** (`FlipDrums`): a number given by hand, with a drum for every
  digit of where it is going, each turned by itself.

A drum is turned the same way everywhere (`Spin`, `Slide`). Up is more. It stays
under the thumb however far that goes, rests in each digit, and lands where it is
left: a flick carries it into the next and never runs on. One turn is one act, with
one Undo, on the page it was turned on. A page does not scroll while its drum is
held, and a swipe that starts on a large drum turns it. The small drums at Home
share the page (`isShared`): a swipe that starts on them scrolls it, only a slower
turn is theirs, and one that goes on past a few digits writes nothing.

What holds for all of them:

- **What turns takes the thumb, and nothing else does.** On Home that is the scale,
  sideways, and the small drums of a number, up and down. Everywhere else, also
  beside them, a thumb scrolls the page. A finger that stops a page on its way
  turns nothing, and a slide that starts by the edge of the screen is a swipe back.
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

`Guide.goal` turns what someone typed or said into a `Plan`, on the device and at
once. No servers, no accounts, no analytics, ever.

1. `Reader` takes out the day, the number and how often.
2. The words that are left are the key. "Create five TikToks" is "Create a TikTok".
3. `Library` knows which number is meant ("lose 20 pounds") and how often a thing
   is usually done when nobody said. Its steps are not used.

What is picked by hand wins until the words say otherwise. Only a last day that was
given ends something done every week.

**Apple Health** checks off what it can see being done: a run, a walk, a hike, a
ride, a swim, strength, yoga, mindful minutes (`Lexicon.health`). Every new goal
says who checks it off, always in the same place: a switch that names what Health
would count ("Count runs from Apple Health"), or "You check this off yourself". A
step is counted only where its switch is on (`Leg.health`), and its page has the
same switch.

**A weight or body fat** is read from Apple Health where the goal's own switch is on
(`Goal.health`, "Read your weight from Apple Health"), and "How much now?" then has
the answer in it (`HealthReadings`, `HealthWatch.readBody`).

- What is lifted is in pounds too. `Guide.health` goes by the words, and in doubt it
  is not yours: "Bench 225" must never be written over by what you weigh.
- The last weigh-in of a day is that day's. A day given by hand stays as it was given.
- One that Health no longer shows may only be out of what the app may read. It is
  taken off when Health says it was deleted, and never because it is missing.
- Half or twice what the goal is about is someone else on the scale.
- It is asked for apart from workouts (`HealthWatch.Share`), when it is first wanted.
- A goal reached that way has its page the next time Home is open (`Setting.reached`).

`Guide.plan`, `Writer`, `Fitter` and the steps in `Library` wrote whole plans. No
screen asks for one now.

## Voice

One sentence can log several goals, correct a number, take something back or
ask for new goals. `Voice.hear` is the one way in, for the microphone, Siri and the
control.

- The on-device model and the rules (`HeardParser`) both read the sentence.
  What they agree on is written. Anything else, and any number or day that was
  said and not understood, is asked about at the foot of Home, one at a time. The
  button says what it will write ("Log it for yesterday"). A day at the end is the
  day of the whole sentence, understood or not ("ran and lifted the other day").
- The note after says the day when it was not today ("Yesterday: Run 4 miles").
- A number is never the model's: it must be in what was said.
- `Logbook` writes every step and number, by touch or by voice, and each act
  leaves one `Receipt` that Undo takes back whole: what it wrote goes, and what it
  took away (`gone`) comes back as it was. A second tap takes back that step alone.
- **New goals** (`Wishes`): the model writes down each goal it hears in plain
  lines (`WishModel`), and may only leave words out, or put in "Reach". A line
  with a word or a number that was not said is dropped, and with none left it is
  the sentence as it was said. A line that lost too much ("170", or its day) is
  the part of the sentence it came from. With no answer in time, or no model, the
  rules part what is plain (`Wishes.parted`). Each goal is shown with its own
  Start, one after another ("Goal 1 of 2"), and none is made without it. "And to
  do that I'll lift" is for the goal before it. The model is asked only when the
  rules hear a wish, or nothing else came of the sentence, so a log never waits
  for it. It answers in lines because an answer in a set shape is refused for a
  weight or for sugar.
- **Listening** (`Ear`): the microphone opens first, and what is said while the model
  loads waits for it. How long a pause ends the sentence goes by the words
  (`Pause`): 1.2 seconds after a log, 2.2 after something wanted, 3.5 when it
  trails off ("I want to"). Pressing the key ends it at once.
- Where nothing can be heard (the simulator, or a microphone turned down) the
  same button has the sentence typed.

## Screens

- **Home** (`Home/`): the counter, then each goal once: its name, with where it
  stands beside it, its scale or its strip, and right under that the keys for it. No
  second list. Tap a name for its page. At the foot,
  always: Share, say it, new goal, and over them one line for what was just
  written, with Undo. That line rises from behind the foot over room kept for it, so
  it moves nothing. The page goes in under the foot at an edge, not a fade; with
  nothing under it there is no edge, and a tap on it never reaches what is hidden. Nothing moves as things are done. When a goal
  is reached the page is its own: its number, or every step it took, lit.
- **New goal** (`NewGoal/`): one screen. One question, typed or said with the round
  key beside Start, and under it
  what it will be at Home, as it is typed or once it was said: its name and its key, its number on
  drums, or its days to go. Then who checks it off, just once or how many times a
  week, the day, and the goal it is for, each a tap to change, and Start. A
  number is asked where it stands.
- **Goal** (`GoalPage/`): its instrument, large, the keys of what is for it and one
  more to add, its days so far in dots. The day, how often and what it is for are changed
  by tapping them. A goal with a plan has it under that. Share is in the bar. What was
  just written has its Undo at the foot (`UndoFoot`), the same one as at Home. What
  comes and goes as steps are done (`PaceNote`) is under the instrument and the
  dots, so neither moves under a thumb.
- **Share** (`Share/`): a card of the year and one of each goal to swipe between,
  and your friends under it as circles. One tap on a circle and the card is in
  Messages, addressed. People picked together are texted together (`Chat`), and
  are kept on the device. Share sends it any other way.

The reminder says how a week stands ("Lift", "1 of 3 this week"), or lists what is
left of it. It never says to do one of them today.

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
  changed, the marks it added, today's dot, the needle once you moved it. It is never a field, a bar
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
Tests/                  Swift Testing: Climb, Board, Goal, Guide, Heard, drafts, cards, reminders, Health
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

The simulator has no speech recognition. `-speak "I want to run a marathon"` plays
the words to any screen that listens, and `-say` reads a sentence and logs what
came of it. The on-device model answers in the iOS 27 simulators, a minute or so after
one starts.

Debug builds take `-demo year` (eight goals), `plans` (fourteen made the old way),
`many` (all of those), `crowd` (twice that), a number for that many, `new`, `done`
or `empty`, and `-open` with a screen; see `Demo`. Demo data is in memory and never touches the store. The app
makes no sound in a simulator unless launched with `-sound 1`.

Run the tests after touching `Climb`, `Guide` or `Voice`. Look at every visual
change in the simulator, in day and night, before calling it done.
