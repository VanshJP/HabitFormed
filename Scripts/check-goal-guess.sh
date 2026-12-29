#!/bin/sh
# Builds the goal reader and checks it on goals as people write them.
set -e
cd "$(dirname "$0")/.."
out=$(mktemp -d)
# The two enums `HabitGuess` needs, from its own check, without SwiftData.
{ echo "import Foundation"; sed -n '/^nonisolated enum HabitFrequency/p; /^nonisolated enum HealthKitSource/,/^}/p' Scripts/HabitGuessCheck/main.swift; } > "$out/Kinds.swift"
swiftc -o "$out/check" "$out/Kinds.swift" "Habit Formed/Extensions/Double+Helpers.swift" "Habit Formed/Extensions/Date+Helpers.swift" \
    "Habit Formed/Models/HabitGuess.swift" "Habit Formed/Models/GoalKind.swift" "Habit Formed/Models/GoalMath.swift" \
    "Habit Formed/Models/GoalGuess.swift" "Habit Formed/Models/GoalGuess+Shapes.swift" "Habit Formed/Models/GoalCoach.swift" \
    Scripts/GoalGuessCheck/main.swift
"$out/check" "$@"
