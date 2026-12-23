#!/bin/bash
# Plays Santo Perro chapter 4 on the real scenes for every ending (A B C D, T = the 60 s timeout), and Part 2 after A, C, D.
# Usage: GODOT=... tools/play_ch4.sh   (about 4 minutes, 5 at once; each run gets its own save folder via run_tests.sh)
cd "$(dirname "$0")/.."
mkdir -p /tmp/ch4bots
for L in A B C D T; do VERBOSE=1 ENDING=$L tools/run_tests.sh bot_perro_ch4 > /tmp/ch4bots/$L.log 2>&1 & done
for L in A C D; do VERBOSE=1 ENDING=$L PART2=1 tools/run_tests.sh bot_perro_ch4 > /tmp/ch4bots/p2_$L.log 2>&1 & done
wait
grep -h "^PASS\|^FAIL" /tmp/ch4bots/*.log | cut -c1-160
