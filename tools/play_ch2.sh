#!/bin/bash
# Plays Santo Perro chapter 2 on a real (virtual) screen, non-headless so fights and heists are real. Usage: GODOT=... tools/play_ch2.sh STYLE [FIRST] [LAST]
SRC=$(cd "$(dirname "$0")/.." && pwd); W=$(mktemp -d); cp -r "$SRC"/. "$W"/; rm -rf "$W/.git"; cd "$W"
$GODOT --headless --import >/dev/null 2>&1
sed -i "s|^\[autoload\]|[autoload]\n\nDriver=\"*res://tests/test_bot_perro_ch2.gd\"|" project.godot
STYLE=$1 FIRST=${2:-m07} LAST=${3:-m14} XDG_DATA_HOME=$W/.xdg timeout ${TEST_TIMEOUT:-900} xvfb-run -a -s "-screen 0 1280x720x24" $GODOT --rendering-driver opengl3 --audio-driver Dummy 2>&1
