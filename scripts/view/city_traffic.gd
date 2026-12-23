class_name CityTraffic
extends RefCounted
## Police patrols, chases and one-off street moments on the city map. Cops and events live only on the
## road segments CityView already builds, so nothing leaves the tarmac. Everything is culled to the camera.

const TS := 48.0
const MAX_COPS := 6
const KINDS := ["fender_bender", "arrest", "pulled_over", "tow_truck", "dropped_groceries"]
const LIFE := 32.0

var _own_ai := false
var ai: TrafficAI          # shared driver brain (set by CityView)
var segs: Array = []      # road segments: {h, line, lo, hi, hwy}
var cops: Array = []      # {seg, at, dir, speed, chasing}
var events: Array = []    # {kind, pos, h, line, t, life, c1, c2, seed}
var rng := RandomNumberGenerator.new()
var _deck: Array = []
var _last := ""
var _timer := 12.0
var _was_chase := false
var on_break := false     # donut hour: patrol cars sit at the shop and cannot pull you over
var history: Array = []   # every event kind shown so far, for tests


## Wanted level 0-5 from the business heat (0-100).
## Donut hours: patrol cars sit at the shop (10-11 and 15-16). Learn the window.
static func donut_hour(hr: float) -> bool:
	return (hr >= 10.0 and hr < 11.0) or (hr >= 15.0 and hr < 16.0)


static func stars(heat: float) -> int:
	return clampi(int(heat / 15.0), 0, 5)


func setup(road_segs: Array, seed_v := 99) -> void:
	segs = road_segs
	if ai == null:
		ai = TrafficAI.new()   # standalone use (tests): this object drives its own cops
		ai.setup(road_segs)
		_own_ai = true
	rng.seed = seed_v
	cops.clear(); events.clear(); _deck.clear(); history.clear()
	for i in MAX_COPS:
		cops.append(_new_cop())


func _new_cop() -> Dictionary:
	var sg: Dictionary = segs[rng.randi() % segs.size()]
	var c := {"at": rng.randf_range(maxf(sg.lo, 0.0), sg.hi), "dir": 1.0 if rng.randf() < 0.5 else -1.0, "speed": rng.randf_range(45.0, 65.0), "chasing": false, "cruise": 0.0, "hunter": true}
	c.cruise = c.speed
	ai.set_seg(c, sg)
	return c


func active_cops(stars_n: int) -> int:
	return mini(1 + stars_n, MAX_COPS)


func cop_pos(c: Dictionary) -> Vector2:
	return TrafficAI.pos(c)


var _stars := 0

func update(delta: float, player: Vector2, stars_n: int, view_rect: Rect2, player_dir := Vector2.RIGHT) -> void:
	_stars = stars_n
	if (stars_n >= 2) != _was_chase:
		_was_chase = stars_n >= 2
		if _was_chase:
			Audio.chase_start()
		else:
			Audio.chase_end()
	var n := active_cops(stars_n)
	for i in n:
		var c: Dictionary = cops[i]
		var was: bool = c.chasing
		c.chasing = stars_n >= 2
		if c.chasing:
			var pp := cop_pos(c)
			if pp.distance_to(player) > 1000.0 and not view_rect.has_point(pp):
				_jump_near(c, player, view_rect)   # a unit radios in and joins from off screen
			if stars_n >= 4 and i == n - 1:
				_blockade(c, player, player_dir)   # the last unit parks across the road ahead of you
			else:
				c.erase("hold")
				ai.pursue(c, player, 95.0 + 18.0 * stars_n)
		else:
			c.erase("hold")
			if was or c.get("hunting", false):
				ai.release(c, c.cruise)
			if on_break:
				c["hold"] = true   # donut hour: parked at the shop
	if _own_ai:
		ai.step(live_cops(stars_n), delta, player, player_dir, view_rect)
	_tick_events(delta, player, view_rect)


## Roadblock: park the unit on the player's street about 450 px ahead, re-siting when you leave it behind.
func _blockade(c: Dictionary, player: Vector2, pdir: Vector2) -> void:
	c.erase("hunting")
	var cp := cop_pos(c)
	var passed: bool = (player - cp).dot(pdir) > 80.0
	if not c.get("hold", false) or passed or cp.distance_to(player) > 900.0:
		_jump_near(c, player, Rect2())
		var along: float = pdir.x if c.h else pdir.y
		ai.roadblock(c, (player.x if c.h else player.y) + (signf(along) if along != 0.0 else 1.0) * 450.0)


## The cop cars that drive this frame (given to TrafficAI.step with the civilians so they see each other).
func live_cops(stars_n: int) -> Array:
	return cops.slice(0, active_cops(stars_n))


func cop_near(player: Vector2, stars_n: int, r: float) -> bool:
	if stars_n < 1 or on_break:
		return false
	for i in active_cops(stars_n):
		if cop_pos(cops[i]).distance_to(player) < r:
			return true
	return false


## Moves a chasing cop to the road nearest the player, off screen, so the chase arrives from somewhere.
func _jump_near(c: Dictionary, player: Vector2, view_rect: Rect2) -> void:
	var best: Dictionary = c.seg
	var best_d := 1e9
	for sg in segs:
		var coord: float = player.y if sg.h else player.x
		var d := absf(sg.line * TS + TS / 2 - coord)
		if d < best_d:
			best_d = d
			best = sg
	ai.set_seg(c, best)
	var pc: float = player.x if best.h else player.y
	var side: float = 1.0 if rng.randf() < 0.5 else -1.0
	c.at = clampf(pc + side * 900.0, maxf(best.lo, 0.0), best.hi)
	if view_rect.has_point(cop_pos(c)):
		c.at = clampf(pc - side * 900.0, maxf(best.lo, 0.0), best.hi)


func _next_kind() -> String:
	if _deck.is_empty():
		_deck = KINDS.duplicate()
		for i in range(_deck.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var t: String = _deck[i]
			_deck[i] = _deck[j]
			_deck[j] = t
		if _deck.back() == _last:   # never the same moment twice in a row across decks
			_deck.push_front(_deck.pop_back())
	var k: String = _deck.pop_back()
	_last = k
	return k


func _tick_events(delta: float, player: Vector2, view_rect: Rect2) -> void:
	for e in events:
		e.t += delta
	events = events.filter(func(e: Dictionary) -> bool: return e.t < e.life)
	_timer -= delta
	if _timer > 0.0 or events.size() >= 2:
		return
	_timer = rng.randf_range(25.0, 55.0)
	var near: Array = []
	for sg in segs:
		var coord: float = player.y if sg.h else player.x
		if absf(sg.line * TS + TS / 2 - coord) < 1500.0:
			near.append(sg)
	if near.is_empty():
		return
	var sg: Dictionary = near[rng.randi() % near.size()]
	var pc: float = player.x if sg.h else player.y
	var at := clampf(pc + rng.randf_range(-1400.0, 1400.0), maxf(sg.lo, 0.0) + 120.0, sg.hi - 120.0)
	if sg.hi - 120.0 < maxf(sg.lo, 0.0) + 120.0:
		return
	var lane: float = sg.line * TS + TS / 2
	var pos := Vector2(at, lane) if sg.h else Vector2(lane, at)
	for e in events:
		if e.pos.distance_to(pos) < 500.0:
			return
	var cols: Array = CityLife.CAR_COLORS
	events.append({"kind": _next_kind(), "pos": pos, "h": sg.h, "line": sg.line, "t": 0.0, "life": LIFE, "seed": rng.randi(),
		"c1": Color(cols[rng.randi() % cols.size()]), "c2": Color(cols[rng.randi() % cols.size()])})
	history.append(events.back().kind)
	Audio.street_event(events.back().kind, pos.distance_to(player))


## True when a traffic car should brake: a moment is happening on its lane just ahead.
func blocks(h: bool, line: int, at: float, dir: float) -> bool:
	for e in events:
		if e.h == h and e.line == line:
			var along: float = e.pos.x if h else e.pos.y
			var ahead := (along - at) * dir
			if ahead > 0.0 and ahead < 70.0:
				return true
	return false


func focus_points() -> Array:
	var out: Array = []
	for i in active_cops(_stars):
		if cops[i].chasing:
			out.append(cop_pos(cops[i])) # walkers stop to stare at a police chase
	for e in events:
		out.append(e.pos)
	return out


# ---------- drawing ----------

func draw(ci: CanvasItem, vr: Rect2, t: float, night: float, stars_n: int, lights: Array) -> void:
	for i in active_cops(stars_n):
		var c: Dictionary = cops[i]
		var p := cop_pos(c)
		if vr.has_point(p):
			_cop_car(ci, p, not c.seg.h, c.dir, t, c.chasing, lights)
			if on_break and not c.chasing:
				ci.draw_circle(p + Vector2(0, -16), 4.0, Color("e9c46a")) # a donut
	for e in events:
		if vr.grow(60).has_point(e.pos):
			_draw_event(ci, e, t, lights)


func _cop_car(ci: CanvasItem, p: Vector2, vertical: bool, dir: float, t: float, siren: bool, lights: Array) -> void:
	CityLife.car(ci, p, vertical, dir, "sedan", Color("20242e"), 0.0, true)
	_lightbar(ci, p, vertical, t, siren, lights)


func _lightbar(ci: CanvasItem, p: Vector2, vertical: bool, t: float, siren: bool, lights: Array) -> void:
	var red: bool = int(t * (6.0 if siren else 1.5) + p.x * 0.01) % 2 == 0
	var a := Color("ff2a2a") if red else Color("2a6aff")
	var b := Color("2a6aff") if red else Color("ff2a2a")
	var off := Vector2(0, 3) if not vertical else Vector2(3, 0)
	ci.draw_rect(Rect2(p - off - Vector2(2, 2), Vector2(4, 4)), a)
	ci.draw_rect(Rect2(p + off - Vector2(2, 2), Vector2(4, 4)), b)
	if siren:
		ci.draw_circle(p, 18.0, Color(a.r, a.g, a.b, 0.12))
		lights.append({"p": p, "r": 40.0})


func _cop_look() -> Dictionary:
	return {"suit": Color("22304a"), "skin": Color("d9a77e"), "hat": true, "hair": Color("1c1410"), "long": false, "tie": Color("22304a")}


func _civ_look(seed_v: int, k: int) -> Dictionary:
	var suits := ["e76f51", "2a9d8f", "e9c46a", "8a5a8a", "5a7a3a", "f1ede4"]
	return {"suit": Color(suits[(seed_v + k * 3) % suits.size()]), "skin": Color(["e8c4a0", "c8946a", "a8714a"][(seed_v + k) % 3]), "hat": false, "hair": Color("3a2418"), "long": (seed_v + k) % 2 == 0, "tie": Color("b0303a")}


func _draw_event(ci: CanvasItem, e: Dictionary, t: float, lights: Array) -> void:
	var p: Vector2 = e.pos
	var h: bool = e.h
	var along := Vector2(1, 0) if h else Vector2(0, 1)
	var across := Vector2(0, 1) if h else Vector2(1, 0)
	var blink: bool = int(t * 2.5) % 2 == 0
	var sd: int = e.seed
	var fade: float = clampf(minf(e.t, e.life - e.t) / 2.0, 0.0, 1.0)
	if fade < 0.2:
		return
	match e.kind:
		"fender_bender":
			CityLife.car(ci, p, not h, 1.0, "sedan", e.c1, 0.0, false)
			CityLife.car(ci, p + along * 25.0 + across * 2.0, not h, 1.0, "hatch", e.c2, 0.0, false)
			ci.draw_circle(p + along * 12.0, 3.0, Color("ffd24a") if blink else Color("8a6a1a"))   # hazards
			CityLife.person(ci, p - across * 34.0 + along * 6.0, _civ_look(sd, 0), 1 if h else 3, 0.0, false, 0.42)
			CityLife.person(ci, p - across * 34.0 + along * 26.0, _civ_look(sd, 1), 3 if h else 2, 0.0, false, 0.42)
			ci.draw_rect(Rect2(p - across * 40.0 + along * 16.0 + Vector2(-2, -22), Vector2(4, 8)), Color("ffd24a") if blink else Color("e76f51"))   # shouting
		"arrest":
			var cp := p - along * 20.0
			CityLife.car(ci, cp, not h, 1.0, "sedan", Color("20242e"), 0.0, false)
			_lightbar(ci, cp, not h, t, true, lights)
			CityLife.person(ci, p + along * 10.0 - across * 30.0, _cop_look(), 1 if h else 3, 0.0, false, 0.42)
			CityLife.person(ci, p + along * 24.0 - across * 30.0, {"suit": Color("d86a1a"), "skin": Color("c8946a"), "hat": false, "hair": Color("1c1410"), "long": false, "tie": Color("d86a1a")}, 3 if h else 2, 0.0, false, 0.42)
		"pulled_over":
			var curb := across * 12.0
			CityLife.car(ci, p + curb, not h, 1.0, "taxi", Color("e9c46a"), 0.0, false)
			var cp2 := p + curb - along * 30.0
			CityLife.car(ci, cp2, not h, 1.0, "sedan", Color("20242e"), 0.0, false)
			_lightbar(ci, cp2, not h, t, true, lights)
			CityLife.person(ci, p + curb - along * 8.0 - across * 22.0, _cop_look(), 1 if h else 3, 0.0, false, 0.42)
		"tow_truck":
			CityLife.car(ci, p, not h, 1.0, "van", Color("d86a1a"), 0.0, false)
			CityLife.car(ci, p + along * 30.0, not h, 1.0, "sedan", e.c1, 0.0, false)
			ci.draw_rect(Rect2(p + along * 14.0 - Vector2(1, 1), Vector2(3, 3)), Color("ffd24a") if blink else Color("8a6a1a"))
			CityLife.person(ci, p - across * 28.0, _civ_look(sd, 2), 1 if h else 3, 0.0, false, 0.42)
		"dropped_groceries":
			var bag := p - across * 26.0
			CityLife.person(ci, bag, _civ_look(sd, 3), 0, 0.0, false, 0.42)
			for i in 6:
				var o := Vector2(sin(i * 2.4 + sd) * 14.0, 6.0 + cos(i * 1.7 + sd) * 4.0)
				ci.draw_circle(bag + o, 2.5, [Color("e76f51"), Color("e9c46a"), Color("8ab17d")][i % 3])
