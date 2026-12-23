#!/bin/bash
# Hand-plays Santo Perro Chapter 1 (m01-m06) on the real scenes, once per path (force finesse heart) in parallel.
# Usage: GODOT=/path/to/godot tools/play_ch1.sh [style ...]   Exit 1 if any path fails. BOT_VERBOSE=1 for the action log.
GODOT=${GODOT:-godot}
export BOT_LOSE_FIRST=${BOT_LOSE_FIRST:-1} BOT_QUIT=${BOT_QUIT:-1} # lose each Ch1 fight/mini once (retry card) and quit+Continue at every step; set both to 0 for a plain run
SRC=$(cd "$(dirname "$0")/.." && pwd)
fail=$(mktemp)
for st in ${@:-force finesse heart}; do
  (
    W=$(mktemp -d); cp -r "$SRC"/. "$W"/ && rm -rf "$W/.git"; cd "$W"
    export XDG_DATA_HOME=$W/xdg STYLE=$st
    $GODOT --headless --import >/dev/null 2>&1
    sed -i "s|^\[autoload\]|[autoload]\n\nDriver=\"*res://tests/test_bot_perro_ch1.gd\"|" project.godot
    out=$(timeout 900 $GODOT --headless 2>&1)
    if echo "$out" | grep -qE "^PASS: ch1 bot" && ! echo "$out" | grep -qE "^FAIL|SCRIPT ERROR"; then echo "ok: $st"; else echo "=== FAILED: $st"; echo "$out" | grep -E "^FAIL|SCRIPT ERROR|^   |ERROR" | head -30; echo x > $fail; fi
    rm -rf "$W"
  ) &
done
wait
[ -s $fail ] && { rm -f $fail; exit 1; }
rm -f $fail; exit 0
