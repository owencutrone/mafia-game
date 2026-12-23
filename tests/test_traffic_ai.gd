extends Node
## Traffic AI: lane gaps, red lights, turns, yielding to the player, cop pursuit, rams, roadblock, gang cars.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var city := City.new()
	var view: Node2D = load("res://scripts/view/city_view.gd").new()
	view.city = city
	var segs: Array = view._road_segments()
	var ai := TrafficAI.new()
	ai.setup(segs, 3)
	check(ai.nodes.size() > 20, "crossings found (%d)" % ai.nodes.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var cars: Array = []
	for i in 60:
		var sg: Dictionary = segs[rng.randi() % segs.size()]
		var c := {"h": sg.h, "line": sg.line, "lo": sg.lo, "hi": sg.hi, "at": rng.randf_range(maxf(sg.lo, 0.0), sg.hi),
			"dir": 1.0 if rng.randf() < 0.5 else -1.0, "speed": rng.randf_range(40, 95)}
		ai.set_seg(c, sg)
		cars.append(c)
	var far := Vector2(-9000, -9000)
	var turned := 0
	var min_gap := 1e9
	var stopped_red := 0
	for step in 4000:
		var segs_before := cars.map(func(c): return c.seg.id)
		ai.step(cars, 0.05, far)
		for i in cars.size():
			if cars[i].seg.id != segs_before[i]:
				turned += 1
			check(cars[i].at >= minf(cars[i].lo, 0.0) - 1.0 and cars[i].at <= cars[i].hi + 1.0, "car stays in its segment")
			check(not is_nan(cars[i].v), "speed is a number")
			if cars[i].v < 1.0:
				stopped_red += 1
		if step > 200 and step % 20 == 0:
			for i in cars.size():
				for j in range(i + 1, cars.size()):
					var a: Dictionary = cars[i]
					var b: Dictionary = cars[j]
					if a.seg == b.seg and a.dir == b.dir:
						min_gap = minf(min_gap, absf(a.at - b.at))
	check(turned > 20, "cars turn at crossings (%d)" % turned)
	check(stopped_red > 100, "cars wait at lights / behind others (%d)" % stopped_red)
	check(min_gap > 12.0, "cars in a lane never pile onto each other (min gap %.1f)" % min_gap)

	# red light: a lone car heading for a crossing stops short of it
	var node: Dictionary = ai.nodes[0]
	var hs: Dictionary = node.h_seg
	var lone := {"speed": 80.0, "dir": 1.0, "at": node.pos.x - 250.0}
	ai.set_seg(lone, hs)
	if lone.at < hs.lo:
		lone.at = hs.lo
	ai.t = 0.0
	var crossed_on_red := false
	for i in 400:
		var before: float = lone.at
		ai.step([lone], 0.05, far)
		var red := not ai.green(node.off, true, ai.t) and fmod(ai.t + node.off, TrafficAI.CYCLE) > 5.0 and fmod(ai.t + node.off, TrafficAI.CYCLE) < 9.0
		if red and before < node.pos.x - 22.0 and lone.at > node.pos.x - 10.0 and lone.seg == hs:
			crossed_on_red = true
	check(not crossed_on_red, "a car does not drive through a red light")

	# player yield: car slows and honks for the player standing in its lane ahead
	var yc := {"speed": 80.0, "dir": 1.0, "at": maxf(hs.lo, 0.0) + 40.0}
	ai.set_seg(yc, hs)
	var py: float = hs.line * TS() + TS() + TS() / 2.0
	var pl := Vector2(yc.at + 160.0, py)
	var closest := 1e9
	for i in 120:
		ai.step([yc], 0.05, pl)
		ai.t = 4.0 # keep it out of lights; lights are not under test here
		closest = minf(closest, pl.x - yc.at)
	check(closest > 14.0, "car stops short of the player (%.1f px)" % closest)
	check(ai.honks.size() > 0, "driver honks at the player")

	# cop pursuit: closes distance, rams, roadblock holds
	var traffic := CityTraffic.new()
	traffic.ai = ai
	traffic.setup(segs, 5)
	var player: Vector2 = node.pos + Vector2(8, 0)
	var rect := Rect2(player - Vector2(600, 400), Vector2(1200, 800))
	var rams := 0
	var near_t := 1e9
	for i in 2400:
		traffic.update(0.05, player, 3, rect, Vector2.RIGHT)
		ai.step(traffic.live_cops(3), 0.05, player)
		rams += ai.take_rams()
		for c in traffic.live_cops(3):
			near_t = minf(near_t, TrafficAI.pos(c).distance_to(player))
	check(near_t < 60.0, "chasing cop reaches the player (%.0f px)" % near_t)
	check(rams > 0, "cop rams the player (%d)" % rams)
	var block := 0
	for i in 200:
		traffic.update(0.05, player, 5, rect, Vector2.RIGHT)
		ai.step(traffic.live_cops(5), 0.05, player)
	for c in traffic.live_cops(5):
		if c.get("hold", false):
			block += 1
	check(block == 1, "five stars: exactly one roadblock unit (%d)" % block)

	# gang car: hunts and shoots
	var g := {"speed": 80.0, "dir": 1.0, "at": maxf(hs.lo, 0.0), "gang": true, "hunter": true}
	ai.set_seg(g, hs)
	var gp := Vector2(node.pos.x + 300.0, hs.line * TS() + TS() + TS() / 2.0)
	var shots := 0
	for i in 1500:
		ai.pursue(g, gp, 105.0)
		ai.step([g], 0.05, gp)
		shots += ai.take_shots()
	check(shots > 0, "gang car shoots when alongside (%d)" % shots)
	print("TRAFFIC AI TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)

func TS() -> float:
	return 48.0
