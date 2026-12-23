#!/bin/bash
# tools/perro_walk.sh FIRST LAST [SPEED] [STYLE]: plays missions FIRST..LAST on real screens (see perro_walk_driver.gd). Screenshots go to /tmp/run/shots.
GODOT=${GODOT:-godot}
SRC=$(cd "$(dirname "$0")/.." && pwd)
W=$(mktemp -d)
cp -r "$SRC"/. "$W"/ && rm -rf "$W/.git"
cp "$SRC/tools/perro_walk_driver.gd" "$W/drv2.gd"
cd "$W" && sed -i 's|^\[autoload\]|[autoload]\n\nDriver="*res://drv2.gd"|' project.godot
export XDG_DATA_HOME=$W/.xdg
$GODOT --headless --import >/dev/null 2>&1
FIRST=$1 LAST=$2 SPEED=${3:-6} STYLE=${4:-heart} timeout 1500 xvfb-run -a -s "-screen 0 1600x900x24" $GODOT --rendering-driver opengl3 --audio-driver Dummy 2>&1 | grep -E "^(STEP|TIME|ROUTE|CLICK|BAD|STUCK|END|RANGE|MINI)"
