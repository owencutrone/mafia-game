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
const HWY_NEAR := 190.0    # a side-street car waits at the highway while highway traffic is this close
const RING_R := 56.0       # radius cars circle at around a roundabout island
const RING_ENTRY := 84.0   # distance from the centre where cars enter and leave the ring
const RING_SPEED := 70.0

var segs: Array = []
var nodes: Array = []      # crossings: {pos, h_seg, v_seg, off}
var _by_seg := {}          # seg id -> [{at, other, off}] sorted by at
var _lanes := {}           # seg id * 2 + (dir > 0) -> cars in that lane, rebuilt every step
var t := 0.0
var rng := RandomNumberGenerator.new()
var rams := 0              # cop rams since last take_rams()
var shots := 0             # gang drive-by shots since last take_shots()
var ramp_centres: Array = []  # highway crossings with slip ramps (Vector2): exits are likelier, side streets only yield
var rings: Array = []      # roundabout centres (Vector2); crossings at these points have no signal, cars circle the island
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
			var ring := _is_ring(Vector2(cx, cy))
			var ramp := false
			for rc: Vector2 in ramp_centres:
				if rc.distance_to(Vector2(cx, cy)) < 4.0:
					ramp = true
			var hh: bool = hs.get("hwy", false)
			var vh: bool = vs.get("hwy", false)
			var major := ""   # "h" or "v" when a highway crosses an ordinary street: the highway has right of way
			if hh != vh and not ring:
				major = "h" if hh else "v"
			var nd := {"pos": Vector2(cx, cy), "h_seg": hs, "v_seg": vs, "off": off, "ring": ring, "major": major, "ramp": ramp}
			nodes.append(nd)
			_by_seg[hs.id].append({"at": cx, "other": vs, "off": off, "ring": ring, "node": nd})
			_by_seg[vs.id].append({"at": cy, "other": hs, "off": off, "ring": ring, "node": nd})
	for k in _by_seg:
		_by_seg[k].sort_custom(func(a, b): return a.at < b.at)


## Register roundabout centres (map thread: the middle of each carved ring). Call before setup().
## Slip-ramp crossings (map thread: the centre of each highway crossing given ramp corners). Call before setup().
func set_ramps(centres: Array) -> void:
	ramp_centres = centres


## Segment keys the map can set: "oneway": 1.0 or -1.0 (the only direction cars may drive it),
## "tunnels": [Vector2(lo, hi), ...] stretches along the segment where cars are underground (TrafficAI.hidden).
static func hidden(c: Dictionary) -> bool:
	var tl = c.seg.get("tunnels", null)
	if tl == null:
		return false
	for r: Vector2 in tl:
		if c.at >= r.x and c.at <= r.y:
			return true
	return false


static func _tunnel_at(sg: Dictionary, at: float) -> bool:
	for r: Vector2 in sg.get("tunnels", []):
		if at >= r.x - 60.0 and at <= r.y + 60.0:
			return true
	return false


func set_rings(centres: Array) -> void:
	rings = centres


func _is_ring(p: Vector2) -> bool:
	for r in rings:
		if r.distance_to(p) < 4.0:
			return true
	return false


func set_seg(c: Dictionary, sg: Dictionary) -> void:
	c["seg"] = sg
	c["h"] = sg.h
	c["line"] = sg.line
	c["lo"] = sg.lo
	c["hi"] = sg.hi


static func pos(c: Dictionary) -> Vector2:
	if c.has("ring"):
		return c.ring.ctr + Vector2.from_angle(c.ring.a) * RING_R + c.ring.off
	if c.has("ease"):
		return _lane_pos(c) + c.ease
	return _lane_pos(c)


static func _lane_pos(c: Dictionary) -> Vector2:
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
		var ow: float = c.seg.get("oneway", 0.0)
		if ow != 0.0 and c.dir != ow and not c.has("ring"):
			c.dir = ow   # one-way street: nobody drives against it (also holds for pursuers)
		var key: int = int(c.seg.get("id", -1)) * 2 + (1 if c.dir > 0.0 else 0)
		if not _lanes.has(key):
			_lanes[key] = []
		_lanes[key].append(c)
	for c in cars:
		if c.get("hold", false) or c.get("stuck", false):
			c.v = 0.0
			continue
		if c.has("ring"):
			_ring_step(c, cars, delta)
			continue
		if c.has("ease"):
			c.ease = c.ease.move_toward(Vector2.ZERO, 70.0 * delta)
			if c.ease == Vector2.ZERO:
				c.erase("ease")
		var want := _desired_speed(c, cars, player, player_dir, delta)
		if c.v < want:
			c.v = minf(want, c.v + ACCEL * delta)
		else:
			c.v = maxf(want, c.v - BRAKE * delta)
		var prev: float = c.at
		c.at += c.dir * c.v * delta
		if not rings.is_empty() and not c.get("hunting", false):
			_try_enter_ring(c, prev, cars)
		if c.has("ring"):
			continue
		_crossing(c, prev, player)
		if c.has("hwy_wait") and c.v > 20.0:
			c.erase("hwy_wait")
		if c.at > c.hi:
			c.at = c.hi
			if c.seg.get("oneway", 0.0) == 0.0 and not _merge_clear(c.seg, c.at, -1.0, c):
				c.v = 0.0   # wait at the dead end until the other lane has room for the u-turn
			else:
				c.dir = -1.0
			if c.seg.get("oneway", 0.0) > 0.0:
				_wrap_oneway(c, maxf(c.lo, 0.0), 1.0, view_rect)
		elif c.at < c.lo:
			c.at = c.lo
			if c.seg.get("oneway", 0.0) == 0.0 and not _merge_clear(c.seg, c.at, 1.0, c):
				c.v = 0.0
			else:
				c.dir = 1.0
			if c.seg.get("oneway", 0.0) < 0.0:
				_wrap_oneway(c, c.hi, -1.0, view_rect)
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
			if node.get("ring", false):
				var ctr := _ring_centre_of(c, node)
				if d < RING_ENTRY + 70.0:
					want = minf(want, RING_SPEED + 20.0)   # slow for the roundabout
				if d < RING_ENTRY + 4.0 and d > RING_ENTRY - 10.0 and _ring_busy(ctr, _ring_angle_of(c), cars):
					want = 0.0   # yield to cars already circling
			elif node.node.major != "":
				if (node.node.major == "h") != c.h and d > 20.0:
					# side street meets the highway: stop at the line, go when the highway is clear
					var room_h := maxf(d - STOP_LINE, 0.0)
					want = minf(want, maxf(sqrt(2.0 * BRAKE * room_h) * 0.9, 30.0))
					if d < STOP_LINE + 6.0:
						if _highway_busy(node.node) and c.get("hwy_wait", 0.0) < (2.0 if node.node.ramp else 6.0):
							want = 0.0
							c["hwy_wait"] = c.get("hwy_wait", 0.0) + delta   # nobody waits forever: after 6 s the driver noses out
						else:
							want = minf(want, 55.0)
			elif d > 20.0 and not green(node.off, c.h, t):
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


## True while a moving highway car is about to pass (or is in) this crossing.
func _highway_busy(n: Dictionary) -> bool:
	var hw: Dictionary = n.h_seg if n.major == "h" else n.v_seg
	var at: float = n.pos.x if hw.h else n.pos.y
	for side in 2:
		for o in _lanes.get(int(hw.id) * 2 + side, []):
			var along: float = (at - o.at) * o.dir   # >0: still coming toward the crossing
			if along > -50.0 and along < HWY_NEAR and not o.get("hold", false) and o.v > 8.0:
				return true
	return false


func _ring_centre_of(c: Dictionary, node: Dictionary) -> Vector2:
	return Vector2(node.at, c.line * TS + TS) if c.h else Vector2(c.line * TS + TS, node.at)


## Angle (screen, y down) of the ring arm a car approaches from.
func _ring_angle_of(c: Dictionary) -> float:
	if c.h:
		return PI if c.dir > 0.0 else 0.0
	return -PI / 2 if c.dir > 0.0 else PI / 2


## A circling car sits within 1.1 rad upstream of the entry arm (traffic arrives going decreasing angle).
func _ring_busy(ctr: Vector2, entry_a: float, cars: Array) -> bool:
	for o in cars:
		if o.has("ring") and o.ring.ctr.distance_to(ctr) < 2.0:
			var gap := fposmod(o.ring.a - entry_a, TAU)   # how far ahead of the entry (going backwards in angle) it is
			if gap < 1.1 or gap > TAU - 0.15:
				return true
	return false


func _try_enter_ring(c: Dictionary, prev: float, cars: Array) -> void:
	for n in _by_seg.get(c.seg.id, []):
		if not n.get("ring", false):
			continue
		var edge: float = n.at - c.dir * RING_ENTRY
		if (prev - edge) * (c.at - edge) > 0.0 and prev != c.at:
			continue
		if prev == c.at:
			continue
		var ctr := _ring_centre_of(c, n)
		var ea := _ring_angle_of(c)
		var r := rng.randf()
		var travel := PI / 2   # right turn
		if r < 0.60:
			travel = PI
		elif r < 0.85:
			travel = PI / 2
		elif r < 0.95:
			travel = 1.5 * PI
		else:
			travel = TAU
		var from := pos(c)
		c["ring"] = {"ctr": ctr, "a": ea, "travel": travel, "off": Vector2.ZERO, "ea": ea}
		c.ring.off = from - (ctr + Vector2.from_angle(ea) * RING_R)
		c.v = minf(c.v, RING_SPEED)
		return


func _ring_step(c: Dictionary, cars: Array, delta: float) -> void:
	var rg: Dictionary = c.ring
	var w := minf(c.speed, RING_SPEED) / RING_R
	# keep a gap to the circling car ahead
	for o in cars:
		if o != c and o.has("ring") and o.ring.ctr == rg.ctr:
			var ahead := fposmod(rg.a - o.ring.a, TAU)   # o is ahead when its angle is smaller
			if ahead < 0.45:
				w *= 0.3
	rg.a -= w * delta
	rg.travel -= w * delta
	rg.off = rg.off.move_toward(Vector2.ZERO, 70.0 * delta)
	c.v = w * RING_R
	if rg.travel > 0.0:
		return
	_exit_ring(c)


func _exit_ring(c: Dictionary) -> void:
	var rg: Dictionary = c.ring
	var out := Vector2.from_angle(snappedf(rg.a, PI / 2))
	var h: bool = absf(out.x) > 0.5
	var target := {}
	var ctr: Vector2 = rg.ctr
	var pt: Vector2 = ctr + out * RING_ENTRY
	for sg in segs:
		if sg.h != h:
			continue
		var base: float = sg.line * TS + TS
		if absf(base - (ctr.y if h else ctr.x)) > 2.0:
			continue
		var along: float = pt.x if h else pt.y
		if along >= sg.lo and along <= sg.hi:
			target = sg
			break
	var from := pos(c)
	if target.is_empty():
		target = c.seg   # dead end beyond the ring: go back the way we came
		out = Vector2.from_angle(rg.ea)
		h = absf(out.x) > 0.5
		pt = ctr + out * RING_ENTRY
	c.erase("ring")
	set_seg(c, target)
	c.dir = signf(out.x if h else out.y)
	c.at = pt.x if h else pt.y
	c["ease"] = from - _lane_pos(c)
	c.v = minf(c.v, RING_SPEED)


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
			if n.get("ring", false):
				return
			var other: Dictionary = n.other
			var cross_c: float = c.line * TS + TS # my line is the crossing point on the other street
			var turn_p := 0.22
			if n.node.ramp and c.seg.get("hwy", false):
				turn_p = 0.38   # a slip ramp invites highway drivers to take the exit
			if _tunnel_at(c.seg, n.at):
				return   # no turning off underground
			var nd: float = 1.0 if rng.randf() < 0.5 else -1.0
			if c.seg.get("oneway", 0.0) != 0.0 and not c.get("hunting", false) and _last_crossing(c.seg, n.at, c.dir):
				turn_p = 1.0   # end of a one-way street: take the last turn instead of vanishing off the end and respawning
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
			var ow2: float = other.get("oneway", 0.0)
			if ow2 != 0.0:
				nd = ow2   # onto a one-way street only the legal way
			if turn_p > 0.0 and not _merge_clear(other, cross_c, nd, c):
				turn_p = 0.0   # no gap in that lane: keep going straight instead of cutting in
			var run: float = (other.hi - cross_c) if nd > 0.0 else (cross_c - maxf(other.lo, 0.0))
			if run < 90.0:
				turn_p = 0.0   # a stub street too short to drive: cars would just ping-pong on it
			if rng.randf() < turn_p and cross_c >= other.lo and cross_c <= other.hi and not _tunnel_at(other, cross_c):
				set_seg(c, other)
				c.at = cross_c
				c.dir = nd
				c.v *= 0.6
				c["fresh"] = true
			return


## A one-way street with no turn left at its end: the car leaves the map there and re-enters at the start,
## but only while neither end is on screen (else it waits at the end), and only if the start lane is clear.
func _wrap_oneway(c: Dictionary, start_at: float, dir: float, view_rect: Rect2) -> void:
	var here := pos(c)
	c.at = c.hi if dir > 0.0 else maxf(c.lo, 0.0)
	var there_at := start_at
	var keep_at: float = c.at
	c.at = there_at
	var there := pos(c)
	c.at = keep_at
	var seen: bool = view_rect.size != Vector2.ZERO and (view_rect.grow(40).has_point(here) or view_rect.grow(40).has_point(there))
	var clear := true
	for o in _lanes.get(int(c.seg.get("id", -1)) * 2 + (1 if dir > 0.0 else 0), []):
		if o != c and absf(o.at - there_at) < GAP * 2.0:
			clear = false
	if seen or not clear:
		c.v = 0.0
		c.dir = dir   # still facing the legal way while it waits
		return   # wait at the end of the street
	c.at = there_at
	c.dir = dir
	c["wrapped"] = true


func _merge_clear(sg: Dictionary, at: float, dir: float, me: Dictionary) -> bool:
	for o in _lanes.get(int(sg.get("id", -1)) * 2 + (1 if dir > 0.0 else 0), []):
		if o != me and absf(o.at - at) < GAP + 14.0:
			return false
	return true


func _last_crossing(sg: Dictionary, at: float, dir: float) -> bool:
	for m in _by_seg.get(sg.id, []):
		if (m.at - at) * dir > 1.0:
			return false
	return true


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
		if n.ring:
			continue
		if n.major != "":
			var sc := Color("ef4444")   # side street gets a red stop mark instead of a light
			var corners: Array = [Vector2(25, -30), Vector2(-30, 25)] if n.major == "h" else [Vector2(-30, -30), Vector2(25, 25)]
			for k in corners:
				ci.draw_rect(Rect2(p + k, Vector2(5, 5)), sc)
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
