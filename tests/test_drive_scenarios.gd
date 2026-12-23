extends Node
## Driving scenarios beyond test_free_drive: steering, reverse, braking, per-car top speed, a blind random-input
## soak on the real city roads (never leaves the road, no NaN), F get in/out edge cases (too fast, far valet,
## double F), and the parked / driven car surviving a real save and load.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func _key(k: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)

func _tap(k: int) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.pressed = true
	get_tree().current_scene._unhandled_input(ev)
	await _frames(3)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _open_road() -> CarPhysics:
	var c := CarPhysics.new()
	c.is_road = func(_t: Vector2i) -> bool: return true
	return c

func _ready() -> void:
	await get_tree().process_frame
	# --- steering: D turns clockwise (heading grows), A the other way, only while moving
	var c := _open_road()
	c.throttle = 1.0
	for i in 90: c.step(1.0 / 60.0)
	var h0 := c.heading
	c.steer_input = 1.0
	for i in 60: c.step(1.0 / 60.0)
	check(c.heading > h0 + 0.2, "steer right turns the heading up (%f -> %f)" % [h0, c.heading])
	var c2 := _open_road()
	c2.throttle = 1.0
	for i in 90: c2.step(1.0 / 60.0)
	h0 = c2.heading
	c2.steer_input = -1.0
	for i in 60: c2.step(1.0 / 60.0)
	check(c2.heading < h0 - 0.2, "steer left turns the heading down")
	var still := _open_road()
	still.steer_input = 1.0
	for i in 60: still.step(1.0 / 60.0)
	check(absf(still.heading) < 0.01, "a standing car cannot spin on the spot")
	# --- reverse and brake
	var r := _open_road()
	r.braking = 1.0
	for i in 120: r.step(1.0 / 60.0)
	check(r.speed < -20.0 and r.speed >= -r.max_reverse_speed * 1.15, "S from standstill reverses within the limit: %f" % r.speed)
	var b := _open_road()
	b.throttle = 1.0
	for i in 150: b.step(1.0 / 60.0)
	var fast := b.speed
	b.throttle = 0.0
	b.braking = 1.0
	for i in 30: b.step(1.0 / 60.0)
	check(b.speed < fast * 0.7, "braking sheds speed (%f -> %f)" % [fast, b.speed])
	# --- cars differ: the muscle car out-runs the beater, the limo brakes later than the hatch
	var tops := {}
	for id in ["beater", "muscle", "hatch", "limo", "bike"]:
		var cp := _open_road()
		cp.setup_for(id, Game, 1.0)
		cp.throttle = 1.0
		for i in 600: cp.step(1.0 / 60.0)
		tops[id] = cp.speed
		check(cp.speed <= cp.max_speed + 1.0 and cp.speed > 50.0, "%s reaches a sane top speed: %f" % [id, cp.speed])
	check(tops.muscle > tops.beater, "muscle car is faster than the beater")
	var stop := {}
	for id in ["hatch", "limo"]:
		var cp := _open_road()
		cp.setup_for(id, Game, 1.0)
		cp.velocity_world = Vector2(150, 0)
		cp.braking = 1.0
		cp.step(1.0 / 60.0)
		var t := 1
		while cp.speed > 5.0 and t < 600:
			cp.step(1.0 / 60.0)
			t += 1
		stop[id] = t
	check(stop.limo > stop.hatch, "the limo takes longer to stop than the hatchback (%d vs %d frames)" % [stop.limo, stop.hatch])

	# --- in the real city
	Game.new_game("santoro", "wheelman")
	Game.facts.intro_seen = true
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	await _frames(6)
	var s = get_tree().current_scene
	var city: City = s.city
	var home: Vector2i = city.places["home"].door
	Game.vehicle = "sedan"
	Game.player_tile = home
	s.view.player_pos = s.view.tile_center(home)
	await _frames(3)
	# blind soak: random WASD + handbrake bursts for ~20 s; the car must stay on road tiles and stay finite
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var keys := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE]
	var off_road := 0
	var hits := 0
	for burst in 40:
		var held := []
		for k in keys:
			if rng.randf() < (0.7 if k == KEY_W else 0.35):
				held.append(k)
				_key(k, true)
		for f in 30:
			await get_tree().process_frame
			var p: Vector2 = s.view.player_pos
			if not is_finite(p.x) or not is_finite(p.y):
				off_road += 1000
			else:
				var on := false # curbs are mountable (10px of sidewalk), so any road tile within 11px counts
				for o in [Vector2.ZERO, Vector2(11, 0), Vector2(-11, 0), Vector2(0, 11), Vector2(0, -11)]:
					if city.is_road(s.view.tile_at(p + o)):
						on = true
				if not on:
					off_road += 1
			if s._car.last_impact > 0.0:
				hits += 1
		for k in held:
			_key(k, false)
	check(off_road == 0, "random driving never leaves the road (%d bad frames)" % off_road)
	check(is_finite(s._car.heading) and is_finite(s._car.velocity_world.x), "car state stays finite")
	print("soak: %d wall-hit frames" % hits)
	for k in keys: _key(k, false)
	await _frames(300)
	# F too fast is refused
	s._car.velocity_world = Vector2(200, 0)
	await _tap(KEY_F)
	check(Game.vehicle == "sedan" and not Game.facts.has("parked"), "F at speed does not let you out")
	s._car.stop()
	await _frames(2)
	# F twice in a row: out, then back in, never a duplicate or a lost car
	await _tap(KEY_F)
	check(Game.vehicle == "" and Game.facts.has("parked") and Game.facts.parked.id == "sedan", "F parks the sedan")
	check(s.parked_car_near(), "the parked car is right beside you")
	await _tap(KEY_F)
	check(Game.vehicle == "sedan" and not Game.facts.has("parked"), "F again climbs back in")
	# get out, walk far away, F brings a valet and never strands you
	await _tap(KEY_F)
	var far: Vector2i = city.places["diner"].door
	s.view.player_pos = s.view.tile_center(far)
	Game.player_tile = far
	await _frames(3)
	check(not s.parked_car_near(), "parked car is far away now")
	await _tap(KEY_F)
	check(Game.vehicle == "sedan" and not Game.facts.has("parked"), "far from the car, F sends a valet")

	# --- saves: a driven car and a parked car both survive save and load
	check(Game.save_game(), "saved while driving")
	Game.vehicle = ""
	check(Game.load_game(), "loaded")
	check(Game.vehicle == "sedan", "driven car restored from the save: '%s'" % Game.vehicle)
	Game.vehicle = "sedan"
	var tile: Vector2i = city.places["home"].door
	Game.facts.erase("parked")
	Cars.park(Game, tile, Vector2(tile.x * 48.0 + 24.0, tile.y * 48.0 + 24.0), 1.5)
	check(Game.save_game(), "saved while parked")
	Game.facts.erase("parked")
	Game.vehicle = ""
	check(Game.load_game(), "loaded again")
	check(Game.vehicle == "" and Game.facts.has("parked"), "parked car restored from the save")
	check(Game.facts.has("parked") and Game.facts.parked.id == "sedan" and absf(float(Game.facts.parked.ang) - 1.5) < 0.001, "parked car keeps its model and heading")
	print("PASS drive scenarios" if fails == 0 else "FAILED drive scenarios: %d" % fails)
	get_tree().quit()
