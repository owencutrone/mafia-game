extends Node
## Free WASD driving: drift physics (CarPhysics), road walls, get in/out of the car (F), parked car persists.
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

func _tap(k: int) -> void: # straight into the scene's handler: headless windows drop OS-style key events
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.pressed = true
	get_tree().current_scene._unhandled_input(ev)
	await _frames(3)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	await get_tree().process_frame
	# --- pure physics on a long straight road along y=0 with a wide open square at the end
	var c := CarPhysics.new()
	c.is_road = func(t: Vector2i) -> bool: return t.y >= -15 and t.y <= 15 and t.x >= 0 and t.x < 60
	c.pos = Vector2(48 * 5, 0)
	for i in 180:
		c.throttle = 1.0
		c.step(1.0 / 60.0)
	check(c.speed > 100.0 and c.speed <= c.max_speed + 1.0, "accelerates to a sane speed: %f" % c.speed)
	check(not c.is_sliding, "straight line does not slide")
	var x0 := c.pos.x
	for i in 40: # full lock plus handbrake: a drift
		c.throttle = 0.6
		c.steer_input = 1.0
		c.handbrake = true
		c.step(1.0 / 60.0)
	check(c.is_sliding, "handbrake + steer slides (drift angle %f)" % c.drift_angle)
	for i in 120: # let go: grip returns, the slide dies
		c.throttle = 0.5
		c.steer_input = 0.0
		c.handbrake = false
		c.step(1.0 / 60.0)
	check(not c.is_sliding or absf(c.drift_angle) < 0.5, "grip recovers after the handbrake")
	check(is_finite(c.pos.x) and is_finite(c.heading), "no NaN")
	# one-tile corridor: a car driven into the wall stays on the road and loses speed
	var w := CarPhysics.new()
	w.is_road = func(t: Vector2i) -> bool: return t.y == 0 and t.x >= 0 and t.x < 20
	w.pos = Vector2(48 * 2 + 24, 24)
	var hit := false
	for i in 400:
		w.throttle = 1.0
		w.step(1.0 / 60.0)
		if w.last_impact > 0.0:
			hit = true
		check(w.is_road.call(Vector2i(int(floor(w.pos.x / 48.0)), int(floor(w.pos.y / 48.0)))), "car never leaves the road tiles (%s)" % w.pos)
	check(hit, "hit the end of the road")
	check(w.pos.x < 20 * 48.0, "stopped by the road end")
	# on foot
	var f := CarPhysics.new()
	f.is_road = w.is_road
	f.pos = Vector2(100, 24)
	for i in 60:
		f.walk(Vector2.DOWN, 130.0, 1.0 / 60.0)
	check(f.pos.y < 48.0, "walking into a wall stops: %f" % f.pos.y)

	# --- in the city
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
	var p0: Vector2 = s.view.player_pos
	_key(KEY_W, true)
	await _frames(40)
	_key(KEY_W, false)
	check(s.view.player_pos != p0, "W drives the car")
	check(city.is_road(s.view.tile_at(s.view.player_pos)), "car is on a road tile")
	await _frames(240)
	var spd: float = s._car.velocity_world.length()
	check(spd < 12.0, "car coasts to a stop: %f" % spd)
	# a click sets a waypoint instead of driving
	var door: Vector2i = city.places["diner"].door
	var pos1: Vector2 = s.view.player_pos
	s._click_waypoint(city.places["diner"].rect.position)
	await _frames(20)
	check(s.path.is_empty() and s.view.player_pos.distance_to(pos1) < 1.0, "a click sets a waypoint, it does not drive")
	check(not Waypoint.custom().is_empty(), "waypoint is set")
	# get out, the car stays put, get back in
	var here: Vector2 = s.view.player_pos
	await _tap(KEY_F)
	check(Game.vehicle == "" and Game.facts.has("parked"), "F gets you out and parks")
	check(Vector2(float(Game.facts.parked.px), float(Game.facts.parked.py)).distance_to(here) < 1.0, "car parked exactly where you stopped")
	for k in [KEY_D, KEY_A, KEY_W, KEY_S]: # one of these runs along the street you stopped on
		_key(k, true)
		await _frames(30)
		_key(k, false)
	await _frames(2)
	check(s.view.player_pos.distance_to(here) > 10.0, "on foot you walk away")
	check(Game.facts.parked.px == here.x, "the parked car did not move")
	var d := JSON.stringify(Game.facts.parked)
	check(JSON.parse_string(d).has("px"), "parked car survives a save (json)")
	await _tap(KEY_F)
	check(Game.vehicle == "sedan" and not Game.facts.has("parked"), "F gets back in")
	check(s.view.player_pos.distance_to(here) < 2.0, "you climb in where the car stands")
	print("PASS free drive" if fails == 0 else "FAILED free drive: %d" % fails)
	get_tree().quit()
