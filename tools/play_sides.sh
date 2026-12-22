#!/bin/bash
# Hand-plays every Santo Perro side mission on the real scenes (tests/test_bot_perro_side.gd), once per choice (PICK 0, 1, 2).
# Usage: GODOT=/path/to/godot tools/play_sides.sh [pick ...]   (default picks: 0 1 2). Four runs at a time. Exit 1 if any fails.
GODOT=${GODOT:-godot}
SRC=$(cd "$(dirname "$0")/.." && pwd)
fail=0
for pk in ${@:-0 1 2}; do
  for grp in "s01 s02 s03 s04" "s05 s06 s07 s08" "s09 s10 s11"; do
    for s in $grp; do
      (
        W=$(mktemp -d); cp -r "$SRC"/. "$W"/ && rm -rf "$W/.git"; cd "$W"
        export XDG_DATA_HOME=$W/xdg SIDE=$s PICK=$pk
        $GODOT --headless --import >/dev/null 2>&1
        sed -i "s|^\[autoload\]|[autoload]\n\nDriver=\"*res://tests/test_bot_perro_side.gd\"|" project.godot
        out=$(timeout 300 $GODOT --headless 2>&1)
        if echo "$out" | grep -qE "^PASS: side bot" && ! echo "$out" | grep -qE "^FAIL|SCRIPT ERROR"; then echo "ok: $s pick $pk"; else echo "=== FAILED: $s pick $pk"; echo "$out" | grep -E "^FAIL|SCRIPT ERROR|^   " | head -15; touch "$SRC/.play_sides_failed"; fi
        rm -rf "$W"
      ) &
    done
    wait
  done
done
[ -f "$SRC/.play_sides_failed" ] && { rm -f "$SRC/.play_sides_failed"; exit 1; }
exit 0
