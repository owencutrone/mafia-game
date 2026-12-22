#!/bin/bash
# Run tests headless, each as a Driver autoload in a throwaway copy of the project.
# Usage: GODOT=/path/to/godot tools/run_tests.sh [test_name ...]   (no args = every test)
# Prints one line per test; "ok" means no FAIL/SCRIPT ERROR lines. Needs `godot --headless --import` run once first.
GODOT=${GODOT:-godot}
SRC=$(cd "$(dirname "$0")/.." && pwd)
names=("$@")
[ ${#names[@]} -eq 0 ] && names=($(ls "$SRC"/tests/test_*.gd | xargs -n1 basename | sed 's/\.gd$//'))
for t in "${names[@]}"; do
  D=$(mktemp -d); cp -r "$SRC"/. "$D"; cd "$D"
  cp "tests/$t.gd" scripts/_driver.gd
  sed -i 's#^\[autoload\]#[autoload]\nDriver="*res://scripts/_driver.gd"#' project.godot
  out=$(timeout 300 "$GODOT" --headless --quit-after 3000 2>&1 | grep -E "FAIL|SCRIPT ERROR|Parse Error" | sort | uniq -c | head -3 | tr '\n' ' ')
  echo "$t: ${out:-ok}"
  cd "$SRC"; rm -rf "$D"
done
