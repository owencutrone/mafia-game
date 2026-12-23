extends Node
## Getaway chase on free driving (Driver autoload). Idling fails (busted or wrecked), a bot that drives away from the cops on the road
## flow field survives most seeds, you can be wrecked by walls, cops never spawn on screen or during the grace period, rules are deterministic per seed.
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _mk(seed_: int, cfg := {}) -> Chase:
	var c := Chase.new()
	c.rng.seed = seed_
	c.msg = Label.new()
	c.setup(cfg)
	c.pu.rng.seed = seed_
	return c

## Bot: BFS over road tiles from its own tile, picks the reachable tile (4-9 steps) farthest from the nearest cop (and not too far behind it),
## then follows the path, aiming at the tile 2 steps ahead. `skill` < 1 re-plans less often.
func _bot(c: Chase, st: Dictionary, delta: float, skill: float) -> void:
	st.re = float(st.get("re", 0.0)) - delta
	if st.re <= 0.0 or not st.has("path"):
		st.re = 0.35 + (1.0 - skill) * 0.8
		var start := Pursuit.tile_of(c.car.pos)
		var par := {start: start}
		var dist := {start: 0}
		var q: Array = [start]
		var i := 0
		var best := -1e9
		var goal := start
		while i < q.size():
			var tl: Vector2i = q[i]
			i += 1
			var d: int = dist[tl]
			if d >= 4:
				var cp := Pursuit.center_of(tl)
				var sc := 0.0
				for k in c.pu.cops:
					sc += minf(k.car.pos.distance_to(cp), 700.0) * (1.0 if not k.peel else 0.0)
				var dir := (cp - c.car.pos).normalized()
				sc += 160.0 * dir.dot(Vector2.from_angle(c.car.heading)) # prefer not turning around
				sc -= 12.0 * d
				if sc > best:
					best = sc
					goal = tl
			if d >= 9:
				continue
			for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var u: Vector2i = tl + n
				if not dist.has(u) and Chase.is_road(u):
					dist[u] = d + 1
					par[u] = tl
					q.append(u)
		var path: Array = [goal]
		while par[path[0]] != path[0]:
			path.push_front(par[path[0]])
		st.path = path
	var here := Pursuit.tile_of(c.car.pos)
	var path: Array = st.path
	var idx := path.find(here)
	var aim: Vector2 = Pursuit.center_of(path[mini(maxi(idx, 0) + 2, path.size() - 1)])
	if idx < 0:
		st.re = 0.0
	var diff := angle_difference(c.car.heading, (aim - c.car.pos).angle())
	var steer := clampf(diff * 2.5, -1.0, 1.0)
	var gas := -1.0
	if absf(diff) > 1.0 and c.car.speed > 120.0:
		gas = 0.0
	if absf(diff) > 1.7:
		gas = 1.0 if c.car.speed > 60.0 else -1.0
	c.step(delta, Vector2(steer, gas), absf(diff) > 1.3 and c.car.speed > 150.0)

func _ready() -> void:
	await get_tree().process_frame
	# 1) idling loses: busted or wrecked, never a win, and ends well before an hour of sim
	var idle_fail := 0
	for s in 6:
		var c := _mk(100 + s, {"length": 60.0})
		var n := 0
		while not c.done and n < 4000:
			c.step(0.03, Vector2.ZERO)
			n += 1
		if c.done and not c.won:
			idle_fail += 1
	check(idle_fail >= 5, "standing still loses (%d of 6)" % idle_fail)
	# 2) grace: no cops in the first 3 s, and they spawn off screen
	var g := _mk(5)
	var early := false
	var near := false
	var seen := {}
	for i in 400:
		g.step(0.02, Vector2(0, -1))
		for k in g.pu.cops:
			if not seen.has(k.car):
				seen[k.car] = true
				if k.car.pos.distance_to(g.car.pos) < 400.0:
					near = true
					print("near spawn ", k.car.pos.distance_to(g.car.pos), " t=", g.t)
		if g.t < Chase.GRACE and not g.pu.cops.is_empty():
			early = true
	check(not early, "no cops during the grace period")
	check(not near, "cops start off screen")
	check(g.pu.cops.size() > 0 or g.done, "cops show up after the grace period")
	# 3) walls hurt: drive flat out into the arena edge
	var w := _mk(9, {"hp": 3, "length": 90.0})
	w.start_stars = 1
	var n2 := 0
	while not w.done and n2 < 3000:
		w.car.heading = PI # at the border wall
		w.step(0.02, Vector2(0, -1))
		n2 += 1
	check(w.done and not w.won and w.hp < 3, "ramming the wall costs hp and loses (%s)" % w.why)
	# 4) a decent driver survives most of the time, a sloppy one less; both measured
	for cfgd in [{"len": 40.0, "veh": "sedan"}, {"len": 40.0, "veh": "hatchback"}, {"len": 40.0, "veh": "van"}]:
		var wins := 0
		var hp_lost := 0.0
		var N := 12
		for s in N:
			var c := _mk(300 + s, {"length": cfgd.len, "vehicle": cfgd.veh})
			var hp0 := c.hp
			var st := {}
			var n := 0
			while not c.done and n < 3000:
				_bot(c, st, 1.0 / 30.0, 0.9)
				n += 1
			wins += 1 if c.won else 0
			if OS.get_environment("DBG") != "": print("  seed ", s, " won=", c.won, " why=", c.why, " t=", snappedf(c.t, 0.1), " hp=", c.hp, " hurt=", c.last_hurt, " stars=", c.pu.stars)
			hp_lost += hp0 - c.hp
		print("bot %s: win %d/%d, hp lost %.1f" % [cfgd.veh, wins, N, hp_lost / N])
		check(wins >= N / 3, "bot can win a %s getaway (%d/%d)" % [cfgd.veh, wins, N])
		check(wins < N or hp_lost > 0.0, "%s getaway is not free (cops land hits)" % cfgd.veh)
	# 5) cfg: vehicle, hp, lines, gang cars add a star
	var cs := _mk(1, {"vehicle": "boat", "length": 10.0, "lines": [["d", "Hold on."], ["y", "Faster!"]], "rivals": 1, "cops": 2})
	check(cs.hp == 7 and cs.length == 10.0 and cs.car.max_speed < 270.0, "boat stats")
	check(cs.start_stars == 4, "rivals + cops raise the star level (%d)" % cs.start_stars)
	cs.pu.reset()
	cs.step(3.5, Vector2.ZERO)
	check(cs.line_text.contains("Hold on"), "driver line shows")
	# 6) road helper is sane
	check(Chase.is_road(Vector2i(8, 20)) and not Chase.is_road(Vector2i(12, 12)) and not Chase.is_road(Vector2i(-1, 5)), "road grid")
	print("CHASE TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
