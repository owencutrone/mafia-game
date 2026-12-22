#!/bin/bash
# Runs every tests/test_*.gd headless as a Driver autoload in a throwaway copy of the project.
# Usage: tools/run_tests.sh [pattern]   (GODOT=path to godot binary, default "godot")
# A test passes when its output has a "PASS" line and no "FAIL" / SCRIPT ERROR / Parse Error line.
GODOT=${GODOT:-godot}
SRC=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
cp -r "$SRC"/. "$WORK"/ && rm -rf "$WORK/.git"
cd "$WORK" && $GODOT --headless --import >/dev/null 2>&1
fail=0
for t in "$SRC"/tests/test_${1:-*}.gd; do
  n=$(basename "$t" .gd)
  cp project.godot project.bak
  sed -i "s|^\[autoload\]|[autoload]\n\nDriver=\"*res://tests/$n.gd\"|" project.godot
  out=$(timeout ${TEST_TIMEOUT:-300} $GODOT --headless 2>&1); code=$?
  cp project.bak project.godot
  if [ $code -ne 0 ] || echo "$out" | grep -qE "^FAIL|SCRIPT ERROR|Parse Error|^ERROR" || ! echo "$out" | grep -q "PASS"; then
    echo "=== FAILED: $n (exit $code)"; echo "$out" | grep -E "FAIL|ERROR|Error|stuck|STUCK" | head -15; fail=1
  else echo "ok: $n"; fi
done
exit $fail
