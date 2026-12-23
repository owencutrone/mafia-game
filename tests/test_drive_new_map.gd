extends Node
## Drives the real drift car (CarPhysics, same collision as the city) with a path-following bot through the new map
## pieces: a downtown alley, a winding suburb street, and a gravel yard (handbrake drifts), and checks it arrives
## without getting pinned on walls. Needs the Driver autoload (Godot 4.8).
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL ", m)

var city := City.new()

func _car_at(t: Vector2i, heading: float) -> CarPhysics:
	var car := CarPhysics.new()
	car.is_road = func(q: Vector2i) -> bool: return city.is_road(q)
	car.solid_rect = city.solid_rect
	car.pos = Vector2(t) * 48.0 + Vector2(24, 24)
	car.heading = heading
	return car

## Pure pursuit along tile centres. Returns {done, hits, secs}.
func _drive(car: CarPhysics, path: Array, cruise := 130.0, limit := 60.0) -> Dictionary:
	var i := 0
	var hits := 0
	var t := 0.0
	var dt := 1.0 / 60.0
	while t < limit and i < path.size():
		var target := Vector2(path[mini(i + 1, path.size() - 1)]) * 48.0 + Vector2(24, 24)
		if car.pos.distance_to(Vector2(path[i]) * 48.0 + Vector2(24, 24)) < 40.0:
			i += 1
			continue
		var want := (target - car.pos).angle()
		var diff := wrapf(want - car.heading, -PI, PI)
		car.steer_input = clampf(diff * 2.5, -1.0, 1.0)
		car.throttle = 1.0 if car.speed < cruise * (1.0 - 0.7 * minf(absf(diff), 1.0)) + 25.0 else 0.0
		car.braking = 1.0 if car.speed > cruise * 1.3 * (1.0 - 0.5 * minf(absf(diff), 1.0)) else 0.0
		car.handbrake = false
		car.step(dt)
		if car.last_impact > 20.0:
			hits += 1
		t += dt
	return {"done": i >= path.size(), "hits": hits, "secs": t, "stuck_at": i, "pos": car.pos / 48.0}

func _ready() -> void:
	# 1. alley: enter from the north street, leave at the south street
	var alley: Array = city.hideouts.keys()
	check(alley.size() >= 8, "alleys exist (%d tiles)" % alley.size())
	alley.sort()
	var a: Vector2i = alley[0]
	var top := a
	while city.hideouts.has(top + Vector2i.UP):
		top += Vector2i.UP
	var path: Array = []
	var p := top + Vector2i.UP * 2
	for k in 9:
		path.append(p + Vector2i.DOWN * k)
	var car := _car_at(path[0], PI / 2.0)
	var r := _drive(car, path, 110.0)
	check(r.done and r.hits <= 2, "bot drives the alley %s" % str(r))
	# 2. winding street: along a long curve from end to end
	var best := {}
	for cv in city.curves:
		if cv.pts.size() > 20 and (best.is_empty() or cv.pts.size() > best.pts.size()):
			best = cv
	check(not best.is_empty(), "a long winding street exists")
	if not best.is_empty():
		var from := Vector2i(best.pts[2])
		var to := Vector2i(best.pts[best.pts.size() / 2 if best.loop else best.pts.size() - 3])
		var route: Array = city.road_path(from, to)
		check(not route.is_empty(), "winding street is connected")
		if not route.is_empty():
			var c2 := _car_at(route[0], (Vector2(route[mini(3, route.size() - 1)]) - Vector2(route[0])).angle())
			var r2 := _drive(c2, route, 120.0)
			check(r2.done and r2.hits <= 3, "bot drives the winding street (%d tiles) %s" % [route.size(), str(r2)])
	# 2b. every winding street: the bot must get from one end to the other
	var tried := 0
	var ok := 0
	for cv in city.curves:
		if cv.pts.size() < 12:
			continue
		var f := Vector2i(cv.pts[1])
		var e := Vector2i(cv.pts[cv.pts.size() / 2 if cv.loop else cv.pts.size() - 2])
		var rt: Array = city.road_path(f, e)
		if rt.size() < 6:
			continue
		tried += 1
		var cc := _car_at(rt[0], (Vector2(rt[mini(3, rt.size() - 1)]) - Vector2(rt[0])).angle())
		var rr := _drive(cc, rt, 120.0, 40.0)
		if rr.done:
			ok += 1
		else:
			print("  stuck: from ", f, " to ", e, " ", rr)
	print("winding streets driven: ", ok, "/", tried)
	check(tried > 5 and ok * 10 >= tried * 9, "the bot drives at least 90%% of winding streets (%d/%d)" % [ok, tried])
	# 3. yard: handbrake drift circles for 8 seconds, never pinned
	var yt := Vector2i.ZERO
	for t in city.yard_tiles:
		yt = t
		break
	check(city.yard_tiles.size() >= 16, "a gravel yard exists")
	var c3 := _car_at(yt, 0.0)
	var pinned := 0
	var slid := false
	var dt := 1.0 / 60.0
	for f in 480:
		c3.throttle = 1.0 if c3.speed < 160.0 else 0.0
		c3.steer_input = 1.0
		c3.handbrake = (f / 40) % 2 == 1
		c3.step(dt)
		if c3.is_sliding or c3.is_drifting:
			slid = true
		if c3.last_impact > 20.0:
			pinned += 1
	check(slid, "the car can drift in the yard")
	check(pinned < 60, "car is not pinned to walls in the yard (%d hits)" % pinned)
	# 4. roundabouts: the island is solid, and a car circling at radius 56 never hits it
	check(city.roundabouts.size() >= 3, "roundabouts exist (%d)" % city.roundabouts.size())
	if not city.roundabouts.is_empty():
		var rc: Vector2 = city.roundabouts[0]
		var c4 := _car_at(Vector2i(0, 0), 0.0)
		c4.blockers = city.roundabouts
		c4.pos = rc + Vector2(56, 0)
		c4.heading = PI / 2.0
		check(c4._blocked(rc), "the island blocks the middle")
		var hits4 := 0
		var ang := 0.0
		for f in 900:
			var aim := rc + Vector2.from_angle(ang + 0.5) * 56.0
			var want := (aim - c4.pos).angle()
			c4.steer_input = clampf(wrapf(want - c4.heading, -PI, PI) * 2.5, -1.0, 1.0)
			c4.throttle = 1.0 if c4.speed < 90.0 else 0.0
			c4.step(1.0 / 60.0)
			ang = (c4.pos - rc).angle()
			if c4.last_impact > 20.0:
				hits4 += 1
		check(hits4 == 0, "car circles the roundabout without hitting it (%d hits)" % hits4)
	# 5. bridge: drive along the street across the canal, then try to steer off into the water
	var br := Vector2i(-1, -1)
	for y in range(1, city.H - 3):
		for x in range(1, city.W - 1):
			if br.x < 0 and city.tiles[y][x] == City.ROAD and city.tiles[y - 1][x] == City.WATER and city.tiles[y][x - 1] == City.ROAD and city.tiles[y][x + 3] == City.ROAD:
				br = Vector2i(x, y)
	check(br.x >= 0, "found a bridge")
	if br.x >= 0:
		var span: Array = []
		for k in range(-5, 5):
			if city.is_road(Vector2i(br.x + k, br.y)):
				span.append(Vector2i(br.x + k, br.y))
		var c5 := _car_at(span[0], 0.0)
		var r5 := _drive(c5, span, 100.0, 30.0)
		check(r5.done and r5.hits <= 1, "bot drives across the bridge %s" % str(r5))
		var c6 := _car_at(Vector2i(br.x, br.y), -PI / 2.0)
		c6.pos = Vector2(br.x * 48.0 + 24.0, br.y * 48.0 + 40.0)
		var swam := false
		for f in 240:
			c6.throttle = 1.0
			c6.steer_input = 0.0
			c6.step(1.0 / 60.0)
			var tt := Vector2i(c6.pos / 48.0)
			if city.tiles[tt.y][tt.x] == City.WATER:
				swam = true
		check(not swam, "the car cannot drive off the bridge into the water")
	# 6. tunnel: drive its whole length
	check(city.tunnels.size() == 1, "tunnel exists")
	if city.tunnels.size() == 1:
		var tr: Rect2 = city.tunnels[0]
		var tp: Array = []
		for tx in range(int(tr.position.x / 48.0) - 2, int(tr.end.x / 48.0) + 2):
			tp.append(Vector2i(tx, int(tr.position.y / 48.0) + 1))
		var c7 := _car_at(tp[0], 0.0)
		var r7 := _drive(c7, tp, 140.0, 40.0)
		check(r7.done and r7.hits <= 1, "bot drives the tunnel %s" % str(r7))
	# 7. interchange: a car can go from the east highway lane onto the vertical highway by the slip road
	var ix := city.interchange
	var east := Vector2i(ix.x + City.RDW + 4, ix.y + 1)
	var north := Vector2i(ix.x + 1, ix.y - 5)
	var slip: Array = city.road_path(east, north)
	check(not slip.is_empty() and slip.size() < 30, "interchange joins the highways (%d tiles)" % slip.size())
	print("drive test ", "OK" if fails == 0 else "FAILED")
	get_tree().quit(fails)
