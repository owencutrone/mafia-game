extends Node
## Crashes in the real city scene: driving into a parked-still traffic car and into walls damages the car,
## shoves/stuns the other car, spins you, and stays finite; repeated hits wreck the car and the damage is saved.
## Plus signal rules: the two directions are never green together, and a held roadblock cop never moves.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	await get_tree().process_frame
	# --- signals: never green both ways at once, and both ways get a turn
	var ai := TrafficAI.new()
	var both := 0
	var h_ok := 0
	var v_ok := 0
	for i in 2000:
		var tm := i * 0.05
		var h := ai.green(3.0, true, tm)
		var v := ai.green(3.0, false, tm)
		if h and v: both += 1
		if h: h_ok += 1
		if v: v_ok += 1
	check(both == 0, "never green both ways (%d)" % both)
	check(h_ok > 300 and v_ok > 300, "each way gets a long green (%d / %d)" % [h_ok, v_ok])
	# roadblock cop holds still while others move
	var city0 := City.new()
	var view0: Node2D = load("res://scripts/view/city_view.gd").new()
	view0.city = city0
	var segs: Array = view0._road_segments()
	ai.setup(segs, 4)
	var sg: Dictionary = segs[0]
	var cop := {"speed": 70.0, "dir": 1.0, "at": maxf(sg.lo, 0.0) + 30.0}
	ai.set_seg(cop, sg)
	ai.roadblock(cop, cop.at)
	var at0: float = cop.at
	for i in 200:
		ai.step([cop], 0.05, Vector2(-9000, -9000))
	check(cop.at == at0 and cop.v == 0.0, "a roadblock cop does not move")

	# --- in the city scene
	Game.new_game("santoro", "wheelman")
	Game.facts.intro_seen = true
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	await _frames(6)
	var s = get_tree().current_scene
	var view = s.view
	Game.vehicle = "sedan"
	check(view._cars.size() > 0, "city has traffic")
	var target: Dictionary = view._cars[0]
	var hits := 0
	var prev_dmg := Cars.damage(Game, "sedan")
	var spun := false
	var stunned := false
	for round in 6:
		target = view._cars[0]
		target.speed = 0.0
		var lane: float = target.line * 48.0 + 24.0 + (8.0 if target.dir > 0 else -8.0)
		var axis := Vector2.RIGHT if target.h else Vector2.DOWN
		var tp: Vector2 = Vector2(target.at, lane) if target.h else Vector2(lane, target.at)
		view.player_pos = tp - axis * 60.0 + axis.rotated(PI / 2) * 9.0 # glancing, so it spins
		s._car.pos = view.player_pos
		s._car.velocity_world = axis * 260.0
		s._car.heading = axis.angle()
		s._car.speed = 260.0
		s._crash_cd = 0.0
		for f in 30:
			await get_tree().process_frame
			if absf(s._car.spin) > 0.05:
				spun = true
			if target.get("stun", 0.0) > 0.0:
				stunned = true
			check(is_finite(s._car.pos.x) and is_finite(s._car.heading), "state stays finite in a crash")
		var d := Cars.damage(Game, "sedan")
		if d > prev_dmg:
			hits += 1
		prev_dmg = d
		await _frames(40)
	check(hits >= 3, "ramming traffic damages the car (%d of 6 rounds, %d%%)" % [hits, int(prev_dmg)])
	check(spun, "a hard hit spins the car out")
	check(stunned, "the car you hit is stunned")
	check(Crash.state(prev_dmg) in ["smoking", "wrecked"], "six hard hits leave it smoking or wrecked: %s" % Crash.state(prev_dmg))
	check(Crash.body_mult(Game) < 1.0, "the driver is hurt")
	# damage survives a save
	check(Game.save_game() and Game.load_game(), "save and load after crashing")
	check(Cars.damage(Game, "sedan") >= prev_dmg - 0.01, "car damage is kept in the save")
	print("PASS drive crash city" if fails == 0 else "FAILED drive crash city: %d" % fails)
	get_tree().quit()
