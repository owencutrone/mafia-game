class_name TrafficAI
extends RefCounted
## Driver brain for every moving car on the city map (civilians, cops, rival gang cars).
## Cars live on road segments {h, line, lo, hi}; a car dict holds seg, h, line, lo, hi, at, dir, speed (cruise), v (now).
## Rules: keep a gap to the car ahead, stop at red lights, turn at crossings, yield to the player, and
## (cops and gang cars) hunt the player: turn toward them at crossings, ram, block, shoot from the side.
## Pure logic, no drawing except draw_signals, so tests can run it headless.

const TS := 48.0
const ACCEL := 130.0
const BRAKE := 260.0
const GAP := 40.0          # bumper to bumper gap a driver keeps (px)
const STOP_LINE := 56.0    # stop this far before the crossing centre (the crossing is 2x2 tiles: half-width 48)
const CYCLE := 10.0        # signal cycle (s): 4.5 one way, 0.5 all red, 4.5 other way, 0.5 all red
const YIELD_AHEAD := 90.0  # brake for the player this far ahead in the lane
const RAM_RANGE := 26.0

var segs: Array = []
var nodes: Array = []      # crossings: {pos, h_seg, v_seg, off}
var _by_seg := {}          # seg id -> [{at, other, off}] sorted by at
var _lanes := {}           # seg id * 2 + (dir > 0) -> cars in that lane, rebuilt every step
var t := 0.0
var rng := RandomNumberGenerator.new()
var rams := 0              # cop rams since last take_rams()
var shots := 0             # gang drive-by shots since last take_shots()
var honks: Array = []      # positions of cars that just honked (cleared by view)


func setup(road_segs: Array, seed_v := 5) -> void:
	segs = road_segs
	rng.seed = seed_v
	nodes.clear()
	_by_seg.clear()
	for i in segs.size():
		segs[i]["id"] = i
		_by_seg[i] = []
	for hs in segs:
		if not hs.h:
			continue
		for vs in segs:
			if vs.h:
				continue
			var cx: float = vs.line * TS + TS
			var cy: float = hs.line * TS + TS
			if cx < hs.lo or cx > hs.hi or cy < vs.lo or cy > vs.hi:
				continue
			var off: float = float((int(vs.line) * 7 + int(hs.line) * 13) % 10)
			nodes.append({"pos": Vector2(cx, cy), "h_seg": hs, "v_seg": vs, "off": off})
			_by_seg[hs.id].append({"at": cx, "other": vs, "off": off})
			_by_seg[vs.id].append({"at": cy, "other": hs, "off": off})
	for k in _by_seg:
		_by_seg[k].sort_custom(func(a, b): return a.at < b.at)


func set_seg(c: Dictionary, sg: Dictionary) -> void:
	c["seg"] = sg
	c["h"] = sg.h
	c["line"] = sg.line
	c["lo"] = sg.lo
	c["hi"] = sg.hi


static func pos(c: Dictionary) -> Vector2:
	var lane: float = c.line * TS + TS + (TS / 2.0 if c.dir > 0 else -TS / 2.0) # one lane per road row
	return Vector2(c.at, lane) if c.h else Vector2(lane, c.at)


func take_rams() -> int:
	var n := rams
	rams = 0
	return n


func take_shots() -> int:
	var n := shots
	shots = 0
	return n


## True when the light shows green for travel along an axis at a crossing (phase offset per crossing).
func green(off: float, horizontal: bool, time: float) -> bool:
	var ph := fmod(time + off, CYCLE)
	if horizontal:
		return ph < 4.5
	return ph >= 5.0 and ph < 9.5


## Moves every car one tick. `cars` all share the same dict shape. `player` is the player's map position.
func step(cars: Array, delta: float, player: Vector2, player_dir := Vector2.RIGHT, view_rect := Rect2()) -> void:
	t += delta
	_lanes.clear()
	for c in cars:
		if not c.has("v"):
			c["v"] = c.speed
		var key: int = int(c.seg.get("id", -1)) * 2 + (1 if c.dir > 0.0 else 0)
		if not _lanes.has(key):
			_lanes[key] = []
		_lanes[key].append(c)
	for c in cars:
		if c.get("hold", false) or c.get("stuck", false):
			c.v = 0.0
			continue
		var want := _desired_speed(c, cars, player, player_dir, delta)
		if c.v < want:
			c.v = minf(want, c.v + ACCEL * delta)
		else:
			c.v = maxf(want, c.v - BRAKE * delta)
		var prev: float = c.at
		c.at += c.dir * c.v * delta
		_crossing(c, prev, player)
		if c.at > c.hi:
			c.at = c.hi
			c.dir = -1.0
		elif c.at < c.lo:
			c.at = c.lo
			c.dir = 1.0
		if c.get("hunter", false):
			_hunt_effects(c, player, delta)
		c["honk"] = maxf(0.0, c.get("honk", 0.0) - delta)


func _desired_speed(c: Dictionary, cars: Array, player: Vector2, pdir: Vector2, delta: float) -> float:
	var want: float = c.speed
	var hunting: bool = c.get("hunter", false) and c.get("hunting", false)
	# car ahead in the same lane
	var lane_key: int = int(c.seg.get("id", -1)) * 2 + (1 if c.dir > 0.0 else 0)
	for o in _lanes.get(lane_key, cars):   # only the cars in my own lane (a full scan was O(n^2) in the traffic count)
		if o == c or o.seg != c.seg or o.dir != c.dir:
			continue
		var d: float = (o.at - c.at) * c.dir
		if d > 0.0 and d < GAP + 60.0:
			want = minf(want, maxf(0.0, o.v) + maxf(0.0, d - GAP) * 2.0)
			if d < GAP:
				want = minf(want, o.v * 0.5)
	if hunting:
		want = maxf(want, c.speed * 0.5)   # pursuers nose past slow traffic instead of queueing behind it
	# red light
	if not hunting:
		var node := _next_crossing(c)
		if not node.is_empty():
			var d: float = (node.at - c.at) * c.dir
			if d > 20.0 and not green(node.off, c.h, t):
				# red or all-red for me: be able to stop at the line
				var room := maxf(d - STOP_LINE, 0.0)
				want = minf(want, sqrt(2.0 * BRAKE * room) * 0.9)
				if d < STOP_LINE + 4.0:
					want = 0.0
	# yield to the player
	var pp := pos(c)
	var rel := player - pp
	var along: float = (rel.x if c.h else rel.y) * c.dir
	var lateral: float = absf(rel.y if c.h else rel.x)
	if not hunting and lateral < 22.0 and along > -4.0 and along < YIELD_AHEAD:
		want = minf(want, maxf(0.0, (along - 26.0)) * 2.0)
		if along < 60.0 and c.get("honk", 0.0) <= 0.0:
			c["honk"] = 1.5
			honks.append(pp)
	# player coming down the cross street into the crossing: let them pass
	return want


func _next_crossing(c: Dictionary) -> Dictionary:
	var list: Array = _by_seg.get(c.seg.id, [])
	var best := {}
	var bd := 1e9
	for n in list:
		var d: float = (n.at - c.at) * c.dir
		if d > 0.0 and d < bd:
			bd = d
			best = n
	return best


## Turn onto the crossing street as the car passes the middle of a crossing.
func _crossing(c: Dictionary, prev: float, player: Vector2) -> void:
	if c.get("fresh", false): # just turned onto this street at its crossing: that crossing is behind us, not a new one
		c["fresh"] = false
		return
	for n in _by_seg.get(c.seg.id, []):
		if (prev - n.at) * (c.at - n.at) <= 0.0 and prev != c.at:
			var other: Dictionary = n.other
			var cross_c: float = c.line * TS + TS # my line is the crossing point on the other street
			var turn_p := 0.22
			var nd: float = 1.0 if rng.randf() < 0.5 else -1.0
			if c.get("hunting", false):
				var pc: float = player.y if c.h else player.x
				var diff := pc - cross_c
				turn_p = 0.0
				if absf(diff) > 60.0:
					var my_gap: float = absf((player.x if c.h else player.y) - n.at)
					# turn when the player is further across than along
					if absf(diff) > my_gap * 0.6:
						turn_p = 1.0
						nd = signf(diff)
			if rng.randf() < turn_p and cross_c >= other.lo and cross_c <= other.hi:
				set_seg(c, other)
				c.at = cross_c
				c.dir = nd
				c.v *= 0.6
				c["fresh"] = true
			return


## What a cop or gang driver does once close to you: ram, or (gang) shoot from the side.
func _hunt_effects(c: Dictionary, player: Vector2, delta: float) -> void:
	c["cd"] = maxf(0.0, c.get("cd", 0.0) - delta)
	var active: bool = c.get("hunting", false) or (c.get("hold", false) and c.get("chasing", false))
	if not active or c.cd > 0.0:
		return
	var d := pos(c).distance_to(player)
	if c.get("gang", false):
		if d < 120.0:
			shots += 1
			c.cd = 4.0


## Pursuit target for a hunter: head along its street toward the player, speed from `pursuit` (px/s).
## Called by the cop/gang owner each tick before step(); returns nothing, sets dir and speed.
func pursue(c: Dictionary, player: Vector2, pursuit: float) -> void:
	c["hunter"] = true
	c["hunting"] = true
	c.speed = pursuit
	var target: float = player.x if c.h else player.y
	var d: float = target - c.at
	if absf(d) > 24.0:
		c.dir = signf(d)
	else:
		c.speed = pursuit * 0.35 # alongside: shadow the player instead of overshooting


func release(c: Dictionary, cruise: float) -> void:
	c["hunting"] = false
	c.speed = cruise


## A cop on blockade duty parks across the lane and does not move.
func roadblock(c: Dictionary, at: float) -> void:
	c.at = clampf(at, maxf(c.lo, 0.0), c.hi)
	c["hold"] = true
	c.v = 0.0


func draw_signals(ci: CanvasItem, vr: Rect2) -> void:
	for n in nodes:
		var p: Vector2 = n.pos
		if not vr.has_point(p):
			continue
		var ph := fmod(t + n.off, CYCLE)
		var hg := ph < 4.5
		var vg := ph >= 5.0 and ph < 9.5
		var hc := Color("4ade80") if hg else (Color("facc15") if ph < 5.0 else Color("ef4444"))
		var vc := Color("4ade80") if vg else (Color("facc15") if ph >= 9.5 else Color("ef4444"))
		ci.draw_rect(Rect2(p + Vector2(-30, -30), Vector2(5, 5)), hc)
		ci.draw_rect(Rect2(p + Vector2(25, 25), Vector2(5, 5)), hc)
		ci.draw_rect(Rect2(p + Vector2(25, -30), Vector2(5, 5)), vc)
		ci.draw_rect(Rect2(p + Vector2(-30, 25), Vector2(5, 5)), vc)
