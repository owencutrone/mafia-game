extends Node
## One-way streets, tunnels and ramp crossings in the traffic AI (synthetic grid).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var segs := [
		{"h": true, "line": 5, "lo": 0.0, "hi": 1200.0, "hwy": false, "oneway": -1.0, "tunnels": [Vector2(500.0, 700.0)]},
		{"h": false, "line": 5, "lo": 0.0, "hi": 1200.0, "hwy": false},
		{"h": false, "line": 9, "lo": 0.0, "hi": 1200.0, "hwy": false},
		{"h": true, "line": 12, "lo": 0.0, "hi": 1200.0, "hwy": true},
	]
	var ai := TrafficAI.new()
	var ramp_c := Vector2(9 * 48 + 48, 12 * 48 + 48)
	ai.set_ramps([ramp_c])
	ai.setup(segs, 6)
	var rn := ai.nodes.filter(func(n): return n.ramp)
	check(rn.size() == 1, "one ramp crossing (%d)" % rn.size())
	var cars: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 40:
		var sg: Dictionary = segs[i % 4]
		var c := {"at": rng.randf_range(20.0, 1100.0), "dir": 1.0 if rng.randf() < 0.5 else -1.0, "speed": rng.randf_range(50.0, 90.0)}
		ai.set_seg(c, sg)
		cars.append(c)
	var far := Vector2(-9000, -9000)
	var wrong := 0
	var on_oneway := 0
	var wrapped := 0
	var hid := 0
	var turned_in_tunnel := 0
	var last_at := {}
	for step in 3000:
		ai.step(cars, 0.05, far)
		for i in cars.size():
			var c: Dictionary = cars[i]
			if c.seg == segs[0]:
				on_oneway += 1
				if c.dir != -1.0:
					wrong += 1
				if last_at.has(i) and c.at > last_at[i] + 200.0:
					wrapped += 1
				if TrafficAI.hidden(c):
					hid += 1
				if c.at > 560.0 and c.at < 640.0 and last_at.get(i, 0.0) > c.at and false:
					turned_in_tunnel += 1
			last_at[i] = c.at
			check(c.at >= -1.0 and c.at <= 1201.0, "car stays inside its street")
	check(on_oneway > 500, "traffic uses the one-way street (%d)" % on_oneway)
	check(wrong == 0, "nobody drives against the one-way (%d)" % wrong)
	check(wrapped > 0, "one-way cars come back in at the start (%d)" % wrapped)
	check(hid > 0, "cars inside the tunnel are hidden (%d)" % hid)
	# nobody enters or leaves a one-way street through the tunnel stretch by turning
	var seen_tunnel_entry := false
	for step in 1500:
		var before: Array = cars.map(func(c): return [c.seg, c.at])
		ai.step(cars, 0.05, far)
		for i in cars.size():
			var c: Dictionary = cars[i]
			if c.seg != before[i][0] and (c.seg == segs[0] or before[i][0] == segs[0]):
				if c.at > 440.0 and c.at < 760.0:
					seen_tunnel_entry = true
	check(not seen_tunnel_entry, "no turns inside the tunnel stretch")
	print("ONEWAY TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
