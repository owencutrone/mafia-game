class_name DriveEvents
extends RefCounted
## Driving challenges on the real city map, using the same CarPhysics as free driving: a street race against
## rival cars, a drift challenge, and the getaway driving test (reach the drop with cops on your tail).
## Rules only. city.gd owns one instance, ticks it with the player's CarPhysics, and draws it via DriveEventDraw.
## Pay and heat come from SideGames.GAMES (ids street_race, drift, getaway); finish() gives the score for SideGames.settle.

const IDS := ["street_race", "drift", "getaway"]
const TS := 48.0
const CP_RADIUS := 44.0
const DRIFT_TARGET := 1800.0 ## drift points for a perfect score
const DRIFT_TIME := 60.0
const RACE_LEGS := 4

var id := ""
var phase := "idle" ## idle, run, done
var t := 0.0
var limit := 0.0 ## seconds allowed (drift, getaway); 0 = none
var points: Array = [] ## checkpoints (world px), in order
var next := 0
var score := 0.0 ## 0..1 final score, or -1 while running
var result := "" ## one-line outcome
var events: Array = [] ## this tick: "checkpoint", "finish", "lost", "combo", "wreck"
var rng := RandomNumberGenerator.new()
# race
var rivals: Array = [] ## {path: PackedVector2Array, len, dist, speed, pos, heading, name, finish_t}
var place := 1
# drift
var drift_pts := 0.0
var combo := 1.0
var chain := 0.0 ## seconds of unbroken drift
var best_chain := 0.0
var wall_hits := 0
# getaway
var wanted := 2
var start_hp_hits := 0


static func available(game: Node) -> bool:
	return game.chapter() >= 2 and game.vehicle != ""


static func why_not(game: Node, gid: String) -> String:
	if game.vehicle == "":
		return "You need a car. Get in one first (F)."
	return SideGames.why_not(game, gid)


## Start an event from the player's position. `city` gives roads and places.
func start(gid: String, city: City, from: Vector2) -> void:
	id = gid
	phase = "run"
	t = 0.0
	next = 0
	score = -1.0
	result = ""
	points = []
	rivals = []
	drift_pts = 0.0
	combo = 1.0
	chain = 0.0
	best_chain = 0.0
	wall_hits = 0
	place = 1
	var start_tile := Vector2i(int(from.x / TS), int(from.y / TS))
	match gid:
		"street_race":
			_build_route(city, start_tile, RACE_LEGS, 14, 36)
			_add_rivals(city, from)
		"drift":
			limit = DRIFT_TIME
		"getaway":
			_build_route(city, start_tile, 1, 34, 70)
			var len_px := _route_len(from, points)
			limit = clampf(len_px / 150.0 + 14.0, 40.0, 110.0) ## fair: ~150 px/s average with cops in the way
	if gid == "street_race":
		limit = 0.0


func _route_len(from: Vector2, pts: Array) -> float:
	var d := 0.0
	var p := from
	for q in pts:
		d += p.distance_to(q)
		p = q
	return d


func _snap(city: City, tile: Vector2i) -> Vector2i:
	if city.is_road(tile):
		return tile
	for r in range(1, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if city.is_road(tile + Vector2i(dx, dy)):
					return tile + Vector2i(dx, dy)
	return tile


## Chooses `legs` checkpoints at road-tile places between lo and hi tiles apart (door of a building each).
func _build_route(city: City, start_tile: Vector2i, legs: int, lo: int, hi: int) -> void:
	var cands: Array = []
	for pid in city.places:
		var door: Vector2i = _snap(city, city.places[pid].door)
		if city.is_road(door):
			cands.append(door)
	cands.sort()
	var cur := start_tile
	for i in legs:
		var pool: Array = cands.filter(func(c: Vector2i) -> bool:
			var d := float(Vector2(c).distance_to(Vector2(cur)))
			return d >= lo and d <= hi and not city.road_path(cur, c).is_empty())
		if pool.is_empty():
			pool = cands.filter(func(c: Vector2i) -> bool: return Vector2(c).distance_to(Vector2(cur)) >= 6.0 and not city.road_path(cur, c).is_empty())
		if pool.is_empty():
			break
		var pick: Vector2i = pool[rng.randi_range(0, pool.size() - 1)]
		points.append(Vector2(pick) * TS + Vector2(TS / 2, TS / 2))
		cur = pick


func _add_rivals(city: City, from: Vector2) -> void:
	var names := ["Dutch", "Marisol", "Tito"]
	var speeds := [215.0, 195.0, 175.0]
	for i in 3:
		var path := PackedVector2Array()
		var cur := _snap(city, Vector2i(int(from.x / TS), int(from.y / TS))) # starting on a kerb must not leave the rival with no road to follow
		path.append(from + Vector2(0, (i - 1) * 9.0))
		for p in points:
			var to := _snap(city, Vector2i(int(p.x / TS), int(p.y / TS)))
			for tile in city.road_path(cur, to):
				path.append(Vector2(tile) * TS + Vector2(TS / 2, TS / 2))
			cur = to
		var len_px := 0.0
		for k in range(1, path.size()):
			len_px += path[k - 1].distance_to(path[k])
		rivals.append({"path": path, "len": len_px, "dist": 0.0, "speed": speeds[i] * rng.randf_range(0.93, 1.07), "pos": from, "heading": 0.0, "name": names[i], "finish_t": -1.0})


static func _along(path: PackedVector2Array, dist: float) -> Dictionary:
	var left := dist
	for k in range(1, path.size()):
		var seg := path[k - 1].distance_to(path[k])
		if left <= seg and seg > 0.0:
			return {"pos": path[k - 1].lerp(path[k], left / seg), "heading": (path[k] - path[k - 1]).angle()}
		left -= seg
	return {"pos": path[path.size() - 1], "heading": 0.0}


func active() -> bool:
	return phase == "run"


func target() -> Vector2:
	return points[next] if next < points.size() else Vector2.ZERO


## One tick. `car` is the player's CarPhysics, `pu` the pursuit (getaway only), `heat_hit` true when cops hit you.
func update(delta: float, car: CarPhysics, pu: Pursuit = null) -> void:
	events.clear()
	if phase != "run":
		return
	t += delta
	match id:
		"street_race": _tick_race(delta, car)
		"drift": _tick_drift(delta, car)
		"getaway": _tick_getaway(delta, car, pu)


func _reach(car: CarPhysics) -> bool:
	if next < points.size() and car.pos.distance_to(points[next]) < CP_RADIUS:
		next += 1
		events.append("checkpoint")
		return true
	return false


func _tick_race(delta: float, car: CarPhysics) -> void:
	for r in rivals:
		if r.finish_t < 0.0:
			r.dist = minf(float(r.dist) + float(r.speed) * delta, float(r.len))
			var a := _along(r.path, r.dist)
			r.pos = a.pos
			r.heading = a.heading
			if r.dist >= float(r.len):
				r.finish_t = t
	_reach(car)
	if next >= points.size():
		place = 1
		for r in rivals:
			if r.finish_t >= 0.0:
				place += 1
		_finish([1.0, 0.7, 0.35, 0.1][clampi(place - 1, 0, 3)], "You took %s place." % ["first", "second", "third", "last"][clampi(place - 1, 0, 3)])
	elif t > 240.0 or (rivals.all(func(r): return r.finish_t >= 0.0) and place > 3):
		_finish(0.0, "The others are long gone.")


func _tick_drift(delta: float, car: CarPhysics) -> void:
	if car.last_impact > 60.0:
		wall_hits += 1
		drift_pts *= 0.9 ## clipping a wall costs a tenth of the score
		combo = 1.0
		chain = 0.0
		events.append("wreck")
	elif car.is_sliding and absf(car.speed) > 90.0:
		chain += delta
		var new_combo := minf(5.0, 1.0 + floorf(chain / 2.0) * 0.5)
		if new_combo > combo:
			events.append("combo")
		combo = new_combo
		drift_pts += minf(absf(car.drift_angle), 1.2) * absf(car.speed) * 0.02 * combo * delta * 10.0
		best_chain = maxf(best_chain, chain)
	else:
		chain = maxf(0.0, chain - delta * 2.0) ## a short straight keeps most of the chain; a long one drops it
		if chain <= 0.0:
			combo = 1.0
	if t >= limit:
		var s := clampf(drift_pts / DRIFT_TARGET, 0.0, 1.0)
		_finish(s, "%d drift points, best chain %.1fs." % [roundi(drift_pts), best_chain])


func _tick_getaway(_delta: float, car: CarPhysics, pu: Pursuit) -> void:
	if pu != null and pu.busted:
		_finish(0.0, "The cops boxed you in.")
		return
	if _reach(car):
		var left := maxf(0.0, limit - t)
		var s := clampf(0.55 + 0.45 * left / maxf(1.0, limit * 0.5), 0.55, 1.0)
		if pu != null and pu.wrecks > 0:
			s = minf(1.0, s + 0.05)
		_finish(s, "Made the drop with %ds to spare." % roundi(left))
		return
	if t >= limit:
		_finish(0.2, "Out of time. The crew scattered.")


func _finish(s: float, line: String) -> void:
	phase = "done"
	score = s
	result = line
	events.append("finish")


## Text for the HUD while running.
func hud_line(car: CarPhysics) -> String:
	match id:
		"street_race":
			var ahead := 0
			for r in rivals:
				if float(r.dist) / maxf(1.0, float(r.len)) > _my_progress(car):
					ahead += 1
			return "STREET RACE  checkpoint %d/%d   position %d/%d   %.0fs" % [mini(next + 1, points.size()), points.size(), ahead + 1, rivals.size() + 1, t]
		"drift":
			return "DRIFT  %d pts   x%.1f   %ds left" % [roundi(drift_pts), combo, maxi(0, ceili(limit - t))]
		"getaway":
			return "GETAWAY  %ds left   %dm to the drop" % [maxi(0, ceili(limit - t)), roundi(car.pos.distance_to(target()) / 16.0)]
	return ""


func _my_progress(car: CarPhysics) -> float:
	if rivals.is_empty() or points.is_empty():
		return 0.0
	var total := _route_len(rivals[0].path[0], points)
	var done := _route_len(rivals[0].path[0], points.slice(0, next))
	var to_next := car.pos.distance_to(target()) if next < points.size() else 0.0
	var leg := (points[next] as Vector2).distance_to(points[next - 1] if next > 0 else rivals[0].path[0]) if next < points.size() else 0.0
	# progress as fraction of the rivals' road length, scaled from the straight-line route
	return clampf((done + maxf(0.0, leg - to_next)) / maxf(1.0, total), 0.0, 1.0)
