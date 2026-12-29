#!/bin/sh
# Builds the goal math (fill, pace, runs) and the board shapes, and checks
# them on known goals.
set -e
cd "$(dirname "$0")/.."
out=$(mktemp -d)
swiftc -o "$out/check" "Habit Formed/Extensions/Double+Helpers.swift" "Habit Formed/Extensions/Date+Helpers.swift" \
    "Habit Formed/Models/GoalKind.swift" "Habit Formed/Models/GoalMath.swift" Scripts/GoalMathCheck/main.swift
"$out/check"
