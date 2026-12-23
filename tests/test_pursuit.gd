extends Node
## Cop pursuit test (Driver autoload): wanted stars from heat, cops spawn off screen on roads, a parked player gets busted,
## a moving player gets chased (cops stay on tarmac, hit, roadblocks appear), stars fade when cops lose you, busted fine applies.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _player(city: City, at: Vector2) -> CarPhysics:
	var c := CarPhysics.new()
	c.is_road = func(t: Vector2i) -> bool: return city.is_road(t)
	c.pos = at
	return c

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	var city := City.new()
	var home: Vector2i = city.places["home"].door
	var start := Pursuit.center_of(home)
	check(Pursuit.stars_for_heat(0.0) == 0 and Pursuit.stars_for_heat(46.0) == 3 and Pursuit.stars_for_heat(100.0) == 5, "stars from heat")

	# no stars: nothing happens
	var pu := Pursuit.new()
	pu.rng.seed = 3
	pu.is_road = func(t: Vector2i) -> bool: return city.is_road(t)
	var me := _player(city, start)
	for i in 120:
		pu.update(0.05, me, 0)
	check(pu.cops.is_empty() and pu.phase == "idle", "no stars, no cops")

	# parked player at 2 stars: cops spawn far away and on roads, then box him in
	var min_spawn := 1e9
	var off_road := 0
	var t := 0.0
	while t < 70.0 and not pu.busted:
		pu.update(0.05, me, 2)
		t += 0.05
		for c in pu.cops:
			if t < 0.3:
				min_spawn = minf(min_spawn, c.car.pos.distance_to(me.pos))
			if not city.is_road(Pursuit.tile_of(c.car.pos)):
				off_road += 1
	check(pu.cops.size() >= 1, "cops spawned")
	check(min_spawn > 380.0, "cops spawn off screen (%.0f)" % min_spawn)
	check(off_road == 0, "cops stay on roads (%d bad frames)" % off_road)
	check(pu.busted and pu.phase == "busted", "a parked player gets busted (t=%.1f)" % t)

	# no line of fire through buildings
	var lf := Pursuit.new()
	lf.is_road = func(t: Vector2i) -> bool: return t.y == 0 and t.x != 4
	check(not lf._clear_line(Vector2(24, 24), Vector2(400, 24)), "a wall tile blocks the line of fire")
	check(lf._clear_line(Vector2(24, 24), Vector2(150, 24)), "open road does not")

	# 5 stars: cops open fire before they reach a parked player; 2 stars never shoot
	var pu5 := Pursuit.new()
	pu5.rng.seed = 11
	pu5.is_road = pu.is_road
	var me5 := _player(city, start)
	var t5 := 0.0
	while t5 < 40.0 and not pu5.busted:
		pu5.update(0.05, me5, 5)
		t5 += 0.05
	check(pu5.shots_fired > 0, "5 stars: cops shoot (%d)" % pu5.shots_fired)
	check(pu.shots_fired == 0, "2 stars: no shooting")

	# busted consequences
	Game.money = 5000
	Game.facts["biz"] = {"heat": 60.0}
	var res := Pursuit.busted_result(Game, 4)
	check(res.fine > 0 and Game.money == 5000 - int(res.fine), "fine taken")
	check(float(Game.facts.biz.heat) < 30.0, "heat cut")

	# moving player: drives the real road path at full throttle, 3 stars
	var far: Vector2i = city.places["stadium"].door
	var path: Array = city.road_path(home, far)
	check(path.size() > 8, "have a route")
	var pu2 := Pursuit.new()
	pu2.rng.seed = 5
	pu2.is_road = func(tt: Vector2i) -> bool: return city.is_road(tt)
	var car := _player(city, start)
	car.max_speed = 260.0
	var pi := 0
	var blocks_seen := 0
	var hits_seen := 0
	var bad2 := 0
	for i in 2400:
		if pi < path.size():
			var wp := Pursuit.center_of(path[pi])
			if car.pos.distance_to(wp) < 34.0:
				pi += 1
			else:
				var diff := angle_difference(car.heading, (wp - car.pos).angle())
				car.steer_input = clampf(diff * 2.0, -1.0, 1.0)
				car.throttle = 1.0 if car.speed < (150.0 if absf(diff) < 0.35 else 70.0) else 0.0
				car.braking = 0.5 if car.speed > 170.0 else 0.0
		else:
			car.throttle = 0.0
			car.braking = 1.0
		car.step(0.05)
		pu2.update(0.05, car, 3)
		blocks_seen = maxi(blocks_seen, pu2.blocks.size())
		hits_seen += pu2.hits.size()
		for c in pu2.cops:
			if not city.is_road(Pursuit.tile_of(c.car.pos)):
				bad2 += 1
		if pu2.busted:
			print("busted at i=", i, " pi=", pi, "/", path.size(), " field=", pu2.field.size(), " speed=", car.speed)
			break
	check(pu2.cops.size() >= 2, "3 stars bring several cops (%d)" % pu2.cops.size())
	check(bad2 == 0, "moving chase: cops stay on roads (%d)" % bad2)
	check(blocks_seen >= 1, "roadblocks appear at 3 stars on a long run")
	check(pu2.phase == "chase" or pu2.busted or pu2.phase == "search", "phase sane: " + pu2.phase)
	print("moving chase: phase=%s hits=%d blocks_max=%d cops=%d" % [pu2.phase, hits_seen, blocks_seen, pu2.cops.size()])

	# losing them: cops that cannot reach you never see you; a star drops every LOSE_TIME
	var pu3 := Pursuit.new()
	pu3.rng.seed = 9
	pu3.is_road = func(tt: Vector2i) -> bool: return tt.x == 5 and tt.y >= 0 and tt.y < 8 # one tiny dead-end strip: no spawn pool
	var lone := _player(city, Pursuit.center_of(Vector2i(5, 3)))
	lone.is_road = pu3.is_road
	pu3.update(0.05, lone, 3)
	var tt := 0.0
	var downs := 0
	while tt < 60.0 and pu3.stars > 0:
		pu3.update(0.05, lone, 0)
		tt += 0.05
		downs += pu3.events.count("star_down")
	check(pu3.stars == 0 and pu3.phase == "idle" and pu3.evaded == 1, "unseen player loses all stars (t=%.0f)" % tt)
	check(downs == 3, "one star_down per drop (%d)" % downs)

	# hiding is faster
	var pu4 := Pursuit.new()
	pu4.is_road = pu3.is_road
	pu4.hidden = true
	pu4.update(0.05, lone, 2)
	var th := 0.0
	while th < 60.0 and pu4.stars > 0:
		pu4.update(0.05, lone, 0)
		th += 0.05
	check(pu4.stars == 0 and th < 12.0, "hiding shakes cops faster (%.1f)" % th)

	if ok:
		print("test_pursuit OK")
	get_tree().quit(0 if ok else 1)
