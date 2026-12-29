#!/bin/sh
# Builds the goal trees and checks what goes under what, loops, and where a
# drag lands.
set -e
cd "$(dirname "$0")/.."
out=$(mktemp -d)
swiftc -o "$out/check" "Habit Formed/Models/GoalTree.swift" Scripts/GoalTreeCheck/main.swift
"$out/check"
