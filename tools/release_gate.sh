#!/bin/bash
# RELEASE GATE: one command, one verdict. Prints a table of stages and ends with "RELEASE GATE: PASS" or "RELEASE GATE: FAIL".
# Usage: GODOT=/path/to/godot-4.3 tools/release_gate.sh [quick]
#   (default) full gate, about 45 to 90 minutes on 4 cores.   quick = suite + headless campaign bot with 10 Part 2 days.
# Stages (every one is blocking unless marked advisory):
#   1 suite        every tests/test_*.gd, unit and system tests, including save round trips (saves, saveload_flow,
#                  part2_saveload, perro saves), the four Santo Perro chapter tests and the headless perf budgets (perf_sim, perf_heavy)
#   2 campaign     tests/test_bot_perro_campaign.gd: New Game, m01 to m26 through the mission runner, all four endings
#                  (and a timed-out one), each into Part 2 for 60 days with a save/load in the middle
#   3 real-title   tests/test_bot_perro.gd: clicks New game on the REAL title, plays m01 to m26 on the real scenes (city,
#                  interiors, dialogue, fights), the ending card, Start Part 2, two weeks and a save/load; once per BOT_ENDING A to D
#   4 mechanics    tests/test_bot_mechanics.gd: every place, every interior, every button, 60 days, save/load midway
#   5 business     tests/test_bot_perro_biz.gd: Santo Perro tabs unlock, every button, the four Part 2 starts
#   6 sides        tools/play_sides.sh: all 11 side missions x 3 picks on real scenes
#   7 perf         the rendered perf budgets (perf_city, perf_frame, perf_scenes) under xvfb with a software GL renderer
#   9 empire plan  tests/test_bot_empire_plan.gd: a careful player's plan (buy from Old Marco, sell everywhere, upgrade, hire late); must survive 90 days and prints the money curve
#   8 empire       tests/test_bot_empire.gd: real title "Business Empire" button ($300, trailer), 60 days of selling, hiring,
#                  upgrades and the M travel map on the real city, then an idle run that must end Bankrupt
# Env: ONLY="7" runs only the listed stages (full mode); DAYS are 60 (10 in quick).
# Results are also written to release-gate-report.txt (or $REPORT).
export GODOT=${GODOT:-godot}
SRC=$(cd "$(dirname "$0")/.." && pwd)
REPORT=${REPORT:-$SRC/release-gate-report.txt}
MODE=${1:-full}
DAYS=60; [ "$MODE" = quick ] && DAYS=10
: > "$REPORT"
declare -a NAMES RESULTS TIMES
overall=0

say() { echo "$@" | tee -a "$REPORT"; }

# stage <name> <advisory 0|1> <command...>: runs the command, keeps its output in $REPORT.log on failure
stage() {
  local name=$1 adv=$2; shift 2
  if [ -n "$ONLY" ] && [[ "$ONLY" != *"${name:0:1}"* ]]; then return; fi # ONLY="2 7" runs just those stages
  local start=$(date +%s) log; log=$(mktemp)
  say ""; say ">>> $name"
  "$@" > "$log" 2>&1; local code=$?
  local secs=$(( $(date +%s) - start ))
  tail -25 "$log" | tee -a "$REPORT"
  local r=PASS
  if [ $code -ne 0 ]; then
    if [ "$adv" = 1 ]; then r="FAIL (advisory)"; else r=FAIL; overall=1; fi
    cp "$log" "$REPORT.$(echo "$name" | tr -c 'A-Za-z0-9' _).log"
  fi
  NAMES+=("$name"); RESULTS+=("$r"); TIMES+=("${secs}s")
  rm -f "$log"
}

# Runs one test with a real renderer under xvfb (the perf budgets skip when headless).
rendered() {
  local n=$1 W; W=$(mktemp -d); cp -r "$SRC"/. "$W"/ && rm -rf "$W/.git"; cd "$W" || return 1
  $GODOT --headless --import >/dev/null 2>&1
  sed -i "s|^\[autoload\]|[autoload]\n\nDriver=\"*res://tests/$n.gd\"|" project.godot
  export XDG_DATA_HOME="$W/.xdg" XDG_CONFIG_HOME="$W/.xdgc"
  local out code
  out=$(timeout 900 xvfb-run -a -s "-screen 0 1280x800x24" $GODOT --rendering-driver opengl3 2>&1); code=$?
  echo "$out" | tail -40
  if echo "$out" | grep -qE "^SKIP"; then echo "SKIPPED: $n did not get a renderer"; code=1; fi
  if [ $code -ne 0 ] || echo "$out" | grep -qE "^FAIL|^FAILED|SCRIPT ERROR|Parse Error"; then cd "$SRC"; rm -rf "$W"; return 1; fi
  cd "$SRC"; rm -rf "$W"; return 0
}

rendered_all() { local rc=0; for n in test_perf_city test_perf_frame test_perf_scenes; do echo "== $n"; rendered $n || rc=1; done; return $rc; }

each_ending() {
  local rc=0
  for e in A B C D; do echo "== ending $e"; BOT_ENDING=$e TEST_TIMEOUT=1500 "$SRC/tools/run_tests.sh" bot_perro || rc=1; done
  return $rc
}

stage "1 suite (all unit/system/save/perf-sim tests)" 0 "$SRC/tools/run_tests.sh"
stage "2 campaign bot, 4 endings + Part 2 ${DAYS} days" 0 env BOT_DAYS=$DAYS "$SRC/tools/run_tests.sh" bot_perro_campaign
if [ "$MODE" != quick ] || [ -n "$ONLY" ]; then
  stage "3 real-title campaign bot, endings A to D" 0 each_ending
  stage "4 mechanics bot (60 days, save/load)" 0 env BOT_DAYS=60 TEST_TIMEOUT=5000 "$SRC/tools/run_tests.sh" bot_mechanics
  stage "5 business bot (Santo Perro tabs, 4 starts)" 0 env TEST_TIMEOUT=900 "$SRC/tools/run_tests.sh" bot_perro_biz
  stage "6 side missions bot (11 x 3 picks)" 0 "$SRC/tools/play_sides.sh"
  stage "7 perf budgets, rendered (xvfb)" 0 rendered_all
  stage "8 business empire bot (title, 60 days, map, bankrupt)" 0 env BOT_DAYS=60 TEST_TIMEOUT=2400 "$SRC/tools/run_tests.sh" bot_empire
  stage "9 empire strategy bot (careful 90 days, must survive)" 0 env BOT_DAYS=90 TEST_TIMEOUT=2400 "$SRC/tools/run_tests.sh" bot_empire_plan
fi

say ""; say "================ RELEASE GATE ($MODE) ================"
for i in "${!NAMES[@]}"; do say "$(printf '%-52s %-16s %s' "${NAMES[$i]}" "${RESULTS[$i]}" "${TIMES[$i]}")"; done
if [ $overall -eq 0 ]; then say "RELEASE GATE: PASS"; else say "RELEASE GATE: FAIL"; fi
exit $overall
