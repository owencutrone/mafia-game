extends Node
## Highway right of way: side streets stop for highway traffic, highway cars never brake for them (small synthetic grid).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var segs := [
		{"h": true, "line": 5, "lo": 0.0, "hi": 1000.0, "hwy": false},
		{"h": false, "line": 5, "lo": 0.0, "hi": 1000.0, "hwy": false},
		{"h": true, "line": 10, "lo": 0.0, "hi": 1000.0, "hwy": true},
		{"h": false, "line": 8, "lo": 0.0, "hi": 1000.0, "hwy": false},
	]
	# highway right of way: side street car waits for a close highway car, highway car never brakes for it
	var far := Vector2(-9000, -9000)
	var ai2 := TrafficAI.new()
	ai2.setup([segs[2], segs[3]], 4)
	var hx := 8 * 48 + 48.0
	var hy := 10 * 48 + 48.0
	var side := {"at": hy - 300.0, "dir": 1.0, "speed": 70.0}
	ai2.set_seg(side, segs[3])
	var stream: Array = []
	for k in 4:
		var hc := {"at": 40.0 + 120.0 * k, "dir": 1.0, "speed": 100.0}
		ai2.set_seg(hc, segs[2])
		stream.append(hc)
	var waited := false
	var hwy_min_v := 1e9
	var cut_in := false
	for i in 400:
		ai2.step([side] + stream, 0.05, far)
		if side.seg == segs[3] and side.at > hy - 80.0 and side.at < hy - 40.0 and side.v < 2.0:
			waited = true
		for hc in stream:
			if i > 110 or hc.seg != segs[2]:
				continue   # only the first pass of the stream (later ones may turn off and slow)
			if hc.at > hx - 150.0 and hc.at < hx + 100.0:
				hwy_min_v = minf(hwy_min_v, hc.v)
			if side.seg == segs[3] and side.at > hy - 30.0 and absf(hc.at - hx) < 40.0:
				cut_in = true
	check(waited, "side street car stops for highway traffic")
	check(hwy_min_v > 60.0, "highway car keeps its speed (%.1f)" % hwy_min_v)
	check(not cut_in, "side car does not pull out in front of a highway car")
	var lone := {"at": hy - 300.0, "dir": 1.0, "speed": 70.0}
	ai2.set_seg(lone, segs[3])
	var passed := false
	for i in 400:
		ai2.step([lone], 0.05, far)
		if lone.seg != segs[3] or lone.at > hy + 20.0:
			passed = true
	check(passed, "side car crosses the highway when it is clear")
	print("HIGHWAY PRIORITY TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
