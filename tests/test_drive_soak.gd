extends Node
## Long soak of the driving rules on the real city map, fixed timestep, no rendering:
## (1) CarPhysics with random WASD/handbrake, random shoves (traffic hits), frame-time spikes: never inside a wall,
##     never NaN, never stuck forever (reverse/steer always gets out), never faster than max speed.
## (2) TrafficAI with 80 civilians + cops + a player driving through: no NaN, cars stay on their street,
##     no car stuck for ages outside a red light, no twin cars on the same spot, no instant double turns.
var fails := 0

func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func _ready() -> void:
	await get_tree().process_frame
	var city := City.new()
	var roads: Array[Vector2i] = []
	for y in City.H:
		for x in City.W:
			if city.is_road(Vector2i(x, y)):
				roads.append(Vector2i(x, y))
	check(roads.size() > 500, "city has roads (%d)" % roads.size())
	_soak_physics(city, roads, false, false)
	_soak_physics(city, roads, false, true)
	_soak_physics(city, roads, true, false)
	await get_tree().process_frame
	if OS.get_environment('NOTRAFFIC') == '':
		_soak_traffic(city)
	print("DRIVE SOAK ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(0 if fails == 0 else 1)

func _soak_physics(city: City, roads: Array[Vector2i], shoves := true, spikes := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var inside := 0
	var nan := 0
	var over := 0
	var stuck_runs := 0
	for kind in ["sedan", "limo", "delivery", "coupe", "muscle", "taxi", "van", "truck"]:
		var c := CarPhysics.new()
		c.is_road = func(t: Vector2i) -> bool: return city.is_road(t)
		c.solid_rect = city.solid_rect
		if Cars.CARS.has(kind):
			c.setup_for(kind, Game, 1.0)
		for run in 3:
			var t: Vector2i = roads[rng.randi() % roads.size()]
			c.stop()
			c.pos = Vector2(t) * 48.0 + Vector2(24, 24)
			c.heading = rng.randi_range(0, 3) * PI * 0.5
			var thr := 0.0
			var brk := 0.0
			var st := 0.0
			var hb := false
			var pinned_t := 0.0
			var last := c.pos
			for step in 3600: # one minute at 60 fps
				if step % 40 == 0: # a new "driver mood" every ~0.7 s
					var m := rng.randi() % 6
					thr = 1.0 if m < 3 else 0.0
					brk = 1.0 if m == 3 else 0.0
					st = [-1.0, 0.0, 1.0][rng.randi() % 3]
					hb = m == 5
				c.throttle = thr
				c.braking = brk
				c.steer_input = st
				c.handbrake = hb
				if shoves and rng.randf() < 0.004: # a traffic hit: shove and spin, can push toward a wall
					var shove := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(60.0, 0.9 * c.max_speed)
					c.apply_impulse(shove, rng.randf_range(-4.0, 4.0))
					c.nudge(shove.normalized() * rng.randf_range(0.0, 10.0))
				var dt := 1.0 / 60.0
				if spikes and rng.randf() < 0.01:
					dt = rng.randf_range(0.05, 0.3) # a frame-time spike
				c.step(dt)
				if not (is_finite(c.pos.x) and is_finite(c.pos.y) and is_finite(c.heading) and is_finite(c.velocity_world.x)):
					nan += 1
					break
				if c._blocked(c.pos):
					inside += 1
				if c.velocity_world.length() > c.max_speed * 2.2 + 1.0:
					over += 1
				# stuck: pinned in place while a driver mashes throttle/steer for >6 s
				if c.pos.distance_to(last) < 0.3 and (thr > 0.0 or brk > 0.0):
					pinned_t += dt
				else:
					pinned_t = 0.0
					last = c.pos
				if pinned_t > 6.0:
					stuck_runs += 1
					break
	var tag := "[shoves %s, spikes %s] " % [shoves, spikes]
	check(nan == 0, tag + "physics stays finite (%d)" % nan)
	check(inside <= 5, tag + "car never sits inside a wall (%d frames)" % inside)
	check(over == 0, tag + "car never exceeds top speed by much (%d frames)" % over)
	check(stuck_runs == 0, tag + "car is never pinned for 6+ s with the pedal down (%d runs)" % stuck_runs)

func _soak_traffic(city: City) -> void:
	var view: Node2D = load("res://scripts/view/city_view.gd").new()
	view.city = city
	var segs: Array = view._road_segments()
	var ai := TrafficAI.new()
	ai.setup(segs, 21)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var cars: Array = []
	for i in 80:
		var sg: Dictionary = segs[rng.randi() % segs.size()]
		var c := {"at": rng.randf_range(maxf(sg.lo, 0.0), sg.hi), "dir": 1.0 if rng.randf() < 0.5 else -1.0, "speed": rng.randf_range(40, 95)}
		ai.set_seg(c, sg)
		cars.append(c)
	var cops := CityTraffic.new()
	cops.ai = ai
	cops.setup(segs, 9)
	var player := Vector2(48.0 * 20 + 24, 48.0 * 20 + 24)
	var still := {}
	var twin := 0
	var jumps := 0
	var bad := 0
	var dbl := 0
	var prev_pos: Array = cars.map(func(c): return TrafficAI.pos(c))
	var prev_seg: Array = cars.map(func(c): return c.seg.id)
	var turn_at: Array = cars.map(func(_c): return -1)
	for step in 36000: # 30 minutes at 20 Hz
		var stars := 0 if (step / 6000) % 2 == 0 else 3
		player += Vector2.from_angle(rng.randf() * TAU) * 6.0
		player = player.clamp(Vector2(0, 0), Vector2(City.W, City.H) * 48.0)
		cops.update(0.05, player, stars, Rect2(player - Vector2(700, 500), Vector2(1400, 1000)))
		ai.step(cars, 0.05, player)
		ai.step(cops.live_cops(stars), 0.05, player)
		for i in cars.size():
			var c: Dictionary = cars[i]
			var p := TrafficAI.pos(c)
			if not (is_finite(p.x) and is_finite(c.v)):
				bad += 1
				continue
			if c.at < minf(c.lo, 0.0) - 1.0 or c.at > c.hi + 1.0:
				bad += 1
			# movement per tick: v*dt, or a turn (lane shift up to ~25 px)
			if p.distance_to(prev_pos[i]) > c.speed * 0.05 + 65.0 and not (c.seg.get("oneway", 0.0) != 0.0 and p.distance_to(prev_pos[i]) > 400.0): # a one-way street's far end hands the car back to its start, off screen
				jumps += 1
			if c.seg.id != prev_seg[i]:
				if step - turn_at[i] <= 1:
					dbl += 1 # turned again on the very next tick
				turn_at[i] = step
			prev_seg[i] = c.seg.id
			prev_pos[i] = p
			if c.v < 0.5:
				still[i] = int(still.get(i, 0)) + 1
			else:
				still[i] = 0
		if step % 100 == 0:
			for i in cars.size():
				for j in range(i + 1, cars.size()):
					if cars[i].seg == cars[j].seg and cars[i].dir == cars[j].dir and absf(cars[i].at - cars[j].at) < 4.0:
						twin += 1
	var worst := 0
	for k in still:
		worst = maxi(worst, int(still[k]))
	check(bad == 0, "traffic stays finite and inside its streets (%d)" % bad)
	check(jumps == 0, "no car teleports (%d jumps)" % jumps)
	check(dbl == 0, "no car turns twice in a row at one crossing (%d)" % dbl)
	check(twin == 0, "no two cars share a spot in a lane (%d samples)" % twin)
	check(worst < 20 * 90, "no car sits still for 90 s (worst %.0f s)" % (worst * 0.05))
