#!/bin/zsh
# Bakes every picture of the four instruments into Shared/Instruments/Art.xcassets. Needs python3 with numpy and Pillow.
set -e
here=${0:A:h} raw=$(mktemp -d) passes=${1:-200} art=${2:-${0:A:h}/../../Shared/Instruments/Art.xcassets}
swiftc -O $here/bench.swift -o $raw/bench
for name in wheel{1,2,3,4,5,6} key-{up,rest,down} week-{up,rest,down} bar-{up,rest,down,deep} scale; do
  $raw/bench $name day $passes $raw
  # Less light, so more grain.
  $raw/bench $name night $((passes * 2)) $raw
done
rm -rf $art/*.imageset(N)
python3 $here/finish.py $raw $art
rm -rf $raw
