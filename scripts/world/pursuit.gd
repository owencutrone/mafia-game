class_name Pursuit
extends RefCounted
## Cop pursuit on the free WASD driving. Cop cars are real CarPhysics bodies (same drift model, same wall rules as the player), steered
## by a flow field: one breadth-first search over road tiles from the player's tile, and every cop rolls downhill toward you.
## Rules only, no drawing: city.gd calls update(delta, player_car, wanted_stars) each frame, draws `cops` / `blocks`, and reads `events`.
## Phases: idle, chase (cops on you), search (lost sight, stars fading), busted (boxed in and slow: you lose the car's freedom, see busted_result).
## Cop kinds: patrol (tails you, rams from behind), pit (rides alongside, swerves into your flank), suv (heavy, aims where you are going).
## Roadblocks (3+ stars): cruisers across a road tile ahead on your route; ram one at speed (>= RAM_SPEED) to smash through, or turn off.

const TS := 48.0
const R := 11.0 ## car radius, same as CarPhysics
const COPS_BY_STAR := [0, 1, 2, 3, 5, 6]
const SPAWN_MIN := 11 ## tiles of road distance from you (off screen)
const SPAWN_MAX := 17
const SEE_DIST := 520.0 ## a cop this close (straight line) keeps the chase hot
const LOSE_TIME := 9.0 ## seconds without sight before a star drops
const BUST_DIST := 30.0
const BUST_TIME := 2.4
const BUST_SPEED := 45.0
const RAM_SPEED := 170.0
const FIELD_RANGE := 46 ## BFS radius in tiles

var stars := 0
var phase := "idle"
var cops: Array = [] ## {car: CarPhysics, kind, hp, stun, side, cool, wind, peel, top}
var blocks: Array = [] ## {pos: Vector2, life, cars: [Vector2, Vector2]}
var events: Array = [] ## this tick: "hit_pit", "hit_ram", "hit_block", "block_up", "block_smashed", "lost", "busted", "wrecked", "star_down"
var hits: Array = [] ## this tick's hits on the player: {kind, dmg, impulse}
var rng := RandomNumberGenerator.new()
var is_road: Callable = func(_t: Vector2i) -> bool: return true
var hidden := false ## the city sets this when the player sits in an alley or garage: sight is lost twice as fast
var busted := false
var lose_rate := 1.0 ## > 1 when you are disguised or changed cars (Cover.lose_rate)
var lose_t := 0.0
var bust_t := 0.0
var evaded := 0
var wrecks := 0
var tracers: Array = [] ## {from, to, t} for the draw layer
var shots_fired := 0
var shots_hit := 0
var field: Dictionary = {} ## Vector2i -> steps to the player's tile
var _field_t := 0.0
var _field_origin := Vector2i(-99999, -99999)
var _spawn_t := 0.5
var _block_t := 7.0
var _hit_cool := 0.0


func reset() -> void:
	stars = 0; phase = "idle"; cops.clear(); blocks.clear(); events.clear(); hits.clear(); field.clear()
	lose_t = 0.0; bust_t = 0.0; busted = false; _spawn_t = 0.5; _block_t = 7.0; _hit_cool = 0.0; _field_t = 0.0


static func stars_for_heat(heat: float) -> int:
	return clampi(int(heat / 15.0), 0, 5)


static func tile_of(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x / TS)), int(floor(p.y / TS)))


static func center_of(t: Vector2i) -> Vector2:
	return Vector2(t.x * TS + TS / 2.0, t.y * TS + TS / 2.0)


func active() -> bool:
	return phase != "idle" or not cops.is_empty()


## One tick. `player` is the player's CarPhysics (its velocity_world is shoved when cops hit it). `wanted` = star level now (heat / 15).
func update(delta: float, player: CarPhysics, wanted: int) -> String:
	events.clear()
	hits.clear()
	for tr in tracers:
		tr.t -= delta
	tracers = tracers.filter(func(tr): return tr.t > 0.0)
	if busted:
		return phase
	if wanted > stars:
		stars = clampi(wanted, 0, 5)
		if phase == "idle" or phase == "search":
			phase = "chase"
		lose_t = 0.0
	_hit_cool = maxf(0.0, _hit_cool - delta)
	if stars <= 0:
		phase = "idle"
		_peel(delta, player)
		return phase
	_field_t -= delta
	var pt := tile_of(player.pos)
	if _field_t <= 0.0 or pt != _field_origin:
		if _field_t <= 0.0:
			_field_t = 0.35
			_build_field(pt)
			_field_origin = pt
	_spawn(delta, player)
	_tick_blocks(delta, player)
	var nearest := 1e9
	for c in cops:
		_drive(c, delta, player)
		nearest = minf(nearest, c.car.pos.distance_to(player.pos))
	_cop_vs_cop()
	_shoot(delta, player)
	_cop_vs_player(player)
	_block_vs_player(player)
	_lose(delta, nearest)
	_bust(delta, player)
	cops = cops.filter(func(c): return not (c.peel and c.car.pos.distance_to(player.pos) > 1500.0))
	return phase


# ---------- flow field ----------

func _build_field(origin: Vector2i) -> void:
	field.clear()
	var start := origin
	if not is_road.call(start): # standing on a pavement or in a lot: start from the nearest road tile
		var best := 99
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				var t := Vector2i(origin.x + dx, origin.y + dy)
				if is_road.call(t) and absi(dx) + absi(dy) < best:
					best = absi(dx) + absi(dy)
					start = t
		if best == 99:
			return
	field[start] = 0
	var q: Array = [start]
	var i := 0
	while i < q.size():
		var t: Vector2i = q[i]
		i += 1
		var d: int = field[t]
		if d >= FIELD_RANGE:
			continue
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var u: Vector2i = t + n
			if not field.has(u) and is_road.call(u):
				field[u] = d + 1
				q.append(u)


## Where a car at `p` should steer: the centre of the best neighbouring road tile, 1-2 tiles on; straight at the target when it is close and clear.
func waypoint(p: Vector2, target: Vector2) -> Vector2:
	if field.is_empty():
		return target
	var t := tile_of(p)
	if not field.has(t):
		return target
	var d: int = field[t]
	if d <= 1 and p.distance_to(target) < 140.0:
		return target
	var cur := t
	var steps := 0
	while steps < 2:
		var best := cur
		var bd: int = field[cur]
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var u: Vector2i = cur + n
			if field.has(u) and int(field[u]) < bd:
				bd = int(field[u])
				best = u
		if best == cur:
			break
		cur = best
		steps += 1
	if cur == t:
		return target
	if cur != t and steps == 1 and int(field[cur]) == 0:
		return target
	return center_of(cur)


# ---------- spawn ----------

func _want() -> int:
	var n: int = COPS_BY_STAR[stars]
	return mini(n, 2) if phase == "search" else n


func _spawn(delta: float, player: CarPhysics) -> void:
	_spawn_t -= delta
	var alive := cops.filter(func(c): return not c.peel).size()
	if _spawn_t > 0.0 or alive >= _want() or field.is_empty():
		return
	_spawn_t = rng.randf_range(1.0, 2.2)
	var pool: Array = []
	var pt := tile_of(player.pos)
	for t in field:
		var d: int = field[t]
		if d >= SPAWN_MIN and d <= SPAWN_MAX and Vector2i(t).distance_to(pt) >= SPAWN_MIN * 0.7:
			pool.append(t)
	if pool.is_empty():
		return
	var kind := _kind_for(cops.size())
	var pick: Vector2i = pool[rng.randi() % pool.size()]
	if kind == "suv": # SUVs cut you off: prefer a tile ahead of you
		var fwd := Vector2.from_angle(player.heading)
		var ahead := pool.filter(func(t): return (center_of(t) - player.pos).normalized().dot(fwd) > 0.4)
		if not ahead.is_empty():
			pick = ahead[rng.randi() % ahead.size()]
	var car := CarPhysics.new()
	car.is_road = is_road
	car.pos = center_of(pick)
	var wp := waypoint(car.pos, player.pos)
	car.heading = (wp - car.pos).angle()
	car.max_speed = player.max_speed * (0.97 + 0.03 * stars) if kind != "suv" else player.max_speed * 0.9
	car.max_speed = maxf(car.max_speed, 175.0)
	car.engine_power = 820.0
	car.lateral_grip = 7.0
	if kind == "suv":
		car.steer_speed = 2.4
		car.engine_power = 640.0
	cops.append({"car": car, "kind": kind, "hp": 3 if kind == "suv" else 2, "stun": 0.0, "side": 0.0, "cool": rng.randf_range(0.5, 2.5), "wind": 0.0, "peel": false})


func _kind_for(n: int) -> String:
	if stars >= 4 and n % 3 == 2:
		return "suv"
	if stars >= 2 and n % 2 == 1:
		return "pit"
	return "patrol"


# ---------- driving ----------

func _drive(c: Dictionary, delta: float, player: CarPhysics) -> void:
	var car: CarPhysics = c.car
	if c.stun > 0.0: # wrecked: rolls to a halt and smokes
		c.stun -= delta
		car.throttle = 0.0; car.braking = 0.6; car.steer_input = 0.0
		car.step(delta)
		return
	var target := player.pos
	var kind: String = c.kind
	if kind == "suv":
		target = player.pos + player.velocity_world * clampf(car.pos.distance_to(player.pos) / 260.0, 0.2, 1.2)
	elif kind == "pit":
		target = _pit_target(c, delta, player)
	var wp := waypoint(car.pos, target)
	if c.peel:
		wp = car.pos + Vector2.from_angle(car.heading) * 200.0
	var diff := angle_difference(car.heading, (wp - car.pos).angle())
	car.steer_input = clampf(diff * 2.2, -1.0, 1.0)
	var close := car.pos.distance_to(player.pos)
	var pace := 1.0
	if kind == "pit" and c.wind <= 0.0 and close < 150.0:
		pace = clampf(player.speed / maxf(car.max_speed, 1.0) + 0.1, 0.25, 1.0) # match your speed to ride alongside
	if close < 140.0 and absf(player.speed) < BUST_SPEED and not c.peel and kind != "pit":
		pace = clampf(close / 140.0, 0.12, 1.0) # a parked target: ease in and stop beside him instead of overshooting and circling
	if c.peel:
		pace = 0.3
	elif close < 140.0 and player.speed < RAM_SPEED * 0.5:
		pace = minf(pace, clampf(close / 140.0, 0.12, 1.0)) # a slow or parked target: ease in and box him, do not scream past
	var corner := clampf(absf(diff) / 1.5, 0.0, 1.0)
	var want_speed := car.max_speed * pace * (1.0 - 0.55 * corner)
	car.throttle = 1.0 if car.speed < want_speed else 0.0
	car.braking = 0.6 if car.speed > want_speed + 40.0 else 0.0
	car.handbrake = corner > 0.8 and car.speed > 160.0 and kind != "suv"
	car.step(delta)
	if car.last_impact > 60.0 and not c.peel and car.speed < 40.0: # wedged against a wall: back out
		c.cool = maxf(float(c.cool), 0.4)
	if car.speed < 8.0 and car.pos.distance_to(player.pos) > 90.0 and not c.peel:
		c["stuck"] = float(c.get("stuck", 0.0)) + delta
		if c.stuck > 1.2:
			car.throttle = 0.0; car.braking = 1.0 # reverse out
			car.steer_input = -car.steer_input
			car.step(delta)
			if c.stuck > 2.2:
				c.stuck = 0.0
	else:
		c["stuck"] = 0.0


func _pit_target(c: Dictionary, delta: float, player: CarPhysics) -> Vector2:
	var fwd := Vector2.from_angle(player.heading)
	var right := fwd.rotated(PI / 2.0)
	var rel: Vector2 = c.car.pos - player.pos
	if c.side == 0.0:
		c.side = 1.0 if rel.dot(right) >= 0.0 else -1.0
	c.cool -= delta
	if c.wind > 0.0: # the swerve: straight into the flank
		c.wind -= delta
		return player.pos + right * c.side * 4.0
	if c.cool <= 0.0 and rel.length() < 70.0 and absf(rel.dot(fwd)) < 26.0 and player.speed > 60.0:
		c.wind = 0.6
		c.cool = 4.0
	return player.pos + right * c.side * 38.0 - fwd * 4.0


func _cop_vs_cop() -> void:
	for i in cops.size():
		for j in range(i + 1, cops.size()):
			_bump(cops[i].car, cops[j].car, 0.5)


## Push two cars apart and swap a little momentum. Returns the closing speed (px/s), 0 if they did not touch.
func _bump(a: CarPhysics, b: CarPhysics, soft: float) -> float:
	var d := a.pos - b.pos
	var l := d.length()
	if l >= R * 2.0 or l < 0.01:
		return 0.0
	var n := d / l
	var push := n * (R * 2.0 - l) * 0.5
	a.pos += push * (1.0 if _free(a.pos + push, a) else 0.0)
	b.pos -= push * (1.0 if _free(b.pos - push, b) else 0.0)
	var closing := (b.velocity_world - a.velocity_world).dot(n)
	if closing > 0.0:
		var j := closing * soft
		a.velocity_world += n * j
		b.velocity_world -= n * j
	return maxf(closing, 0.0)


func _free(p: Vector2, car: CarPhysics) -> bool:
	var saved := car.pos
	car.pos = p
	var blocked := car._blocked(p)
	car.pos = saved
	return not blocked


func _cop_vs_player(player: CarPhysics) -> void:
	for c in cops:
		if c.stun > 0.0 or c.peel:
			continue
		var cc: CarPhysics = c.car
		var d := player.pos - cc.pos
		var l := d.length()
		if l >= R * 2.0 or l < 0.01:
			continue
		var n := d / l
		var closing := (cc.velocity_world - player.velocity_world).dot(n)
		if _hit_cool <= 0.0 and (closing > 40.0 or c.wind > 0.0):
			var big: bool = c.kind == "suv" or c.wind > 0.0 or closing > 150.0
			var mass := 1.7 if c.kind == "suv" else 1.0
			var imp := n * (closing * 0.6 * mass + (110.0 if c.wind > 0.0 else 40.0))
			player.velocity_world += imp
			hits.append({"kind": c.kind, "dmg": 2 if big else 1, "impulse": imp})
			events.append("hit_pit" if c.kind == "pit" else "hit_ram")
			_hit_cool = 0.7
			c.hp = int(c.hp) - (1 if big else 0)
			cc.velocity_world *= 0.45
			c.wind = 0.0
			if c.kind == "pit":
				c.cool = 3.0
			if c.hp <= 0:
				c.stun = 7.0
				wrecks += 1
				events.append("wrecked")
		_bump(player, cc, 0.5)


# ---------- shooting ----------

## At 4+ stars patrol and PIT cops open fire from up to SHOOT_RANGE. Hard to hit a fast, drifting target; a stopped one is easy meat.
const SHOOT_RANGE := 300.0

## True when the straight line between two points runs over road tiles only (nothing solid in the way).
func _clear_line(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 16.0)
	for i in range(1, n):
		if not is_road.call(tile_of(a.lerp(b, float(i) / n))):
			return false
	return true


func _shoot(delta: float, player: CarPhysics) -> void:
	if stars < 4 or phase != "chase":
		return
	for c in cops:
		c["shot_cd"] = float(c.get("shot_cd", rng.randf_range(0.8, 2.0))) - delta
		if c.stun > 0.0 or c.peel or c.kind == "suv" or c.shot_cd > 0.0:
			continue
		var d: float = c.car.pos.distance_to(player.pos)
		if d > SHOOT_RANGE or d < 24.0 or not _clear_line(c.car.pos, player.pos):
			continue # no shooting through buildings
		c.shot_cd = rng.randf_range(1.4, 2.4) - 0.15 * (stars - 4)
		var hit_p := clampf(0.55 - player.speed / 700.0 - (0.15 if player.is_sliding else 0.0) + 0.1 * (stars - 4), 0.08, 0.7)
		shots_fired += 1
		var hit := rng.randf() < hit_p
		var aim: Vector2 = player.pos + (Vector2.ZERO if hit else Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30)))
		tracers.append({"from": c.car.pos, "to": aim, "t": 0.12})
		events.append("shot")
		if hit:
			shots_hit += 1
			hits.append({"kind": "shot", "dmg": 1, "impulse": Vector2.ZERO})
			events.append("shot_hit")


# ---------- roadblocks ----------

func _tick_blocks(delta: float, player: CarPhysics) -> void:
	for b in blocks:
		b.life -= delta
	blocks = blocks.filter(func(b): return b.life > 0.0 and b.pos.distance_to(player.pos) < 1500.0)
	if stars < 3 or phase == "search" or field.is_empty():
		return
	_block_t -= delta
	if _block_t > 0.0 or player.speed < 80.0 or blocks.size() >= 2:
		return
	_block_t = maxf(5.0, rng.randf_range(11.0, 16.0) - stars)
	var fwd := Vector2.from_angle(player.heading)
	var pool: Array = []
	for t in field:
		var d: int = field[t]
		var c := center_of(t)
		var rel := c - player.pos
		if d >= 8 and d <= 16 and rel.length() > 340.0 and rel.normalized().dot(fwd) > 0.5:
			pool.append(t)
	if pool.is_empty():
		return
	var t: Vector2i = pool[rng.randi() % pool.size()]
	var horiz: bool = is_road.call(t + Vector2i(1, 0)) or is_road.call(t + Vector2i(-1, 0))
	var across := Vector2(0, 1) if horiz else Vector2(1, 0) # the barricade spans the road across your direction of travel
	var cp := center_of(t)
	blocks.append({"pos": cp, "life": 28.0, "cars": [cp + across * 11.0, cp - across * 11.0], "across": across})
	events.append("block_up")


func _block_vs_player(player: CarPhysics) -> void:
	for b in blocks:
		for p in b.cars:
			var d: Vector2 = player.pos - p
			if d.length() < R * 2.0 and d.length() > 0.01:
				if player.speed >= RAM_SPEED:
					player.velocity_world *= 0.55
					hits.append({"kind": "block", "dmg": 2, "impulse": Vector2.ZERO})
					events.append("block_smashed")
					b.life = 0.0
				else:
					var n: Vector2 = d.normalized()
					player.nudge(n * (R * 2.0 - d.length()))
					player.velocity_world = player.velocity_world.bounce(n) * 0.3
					if _hit_cool <= 0.0:
						hits.append({"kind": "block", "dmg": 1, "impulse": Vector2.ZERO})
						events.append("hit_block")
						_hit_cool = 0.7
				return


## True when a cop (not a roadblock) could physically be in the way: used by the draw layer to flash lights.
func nearest_cop_dist(p: Vector2) -> float:
	var best := 1e9
	for c in cops:
		best = minf(best, c.car.pos.distance_to(p))
	return best


# ---------- losing them / busted ----------

func _lose(delta: float, nearest: float) -> void:
	var calm := nearest > SEE_DIST or (hidden and nearest > 120.0)
	if calm:
		lose_t += delta * (2.0 if hidden else 1.0) * lose_rate
		if phase == "chase" and lose_t > 2.0:
			phase = "search"
	else:
		lose_t = maxf(0.0, lose_t - delta * 2.0)
		if phase == "search" and nearest < SEE_DIST * 0.6:
			phase = "chase"
	if lose_t >= LOSE_TIME:
		lose_t = 0.0
		stars -= 1
		events.append("star_down")
		if stars <= 0:
			stars = 0
			phase = "idle"
			evaded += 1
			events.append("lost")
			for c in cops:
				c.peel = true


func _bust(delta: float, player: CarPhysics) -> void:
	var near := 0
	var touching := false
	for c in cops:
		if c.stun > 0.0 or c.peel:
			continue
		var d: float = c.car.pos.distance_to(player.pos)
		if d < BUST_DIST * 2.2:
			near += 1
		if d < BUST_DIST:
			touching = true
	if absf(player.speed) < BUST_SPEED and near >= 1 and (touching or near >= 2):
		bust_t += delta * (1.0 + 0.5 * (near - 1))
	else:
		bust_t = maxf(0.0, bust_t - delta * 1.5)
	if bust_t >= BUST_TIME:
		busted = true
		phase = "busted"
		events.append("busted")


func _peel(delta: float, player: CarPhysics) -> void:
	blocks.clear()
	for c in cops:
		c.peel = true
		_drive(c, delta, player)
	cops = cops.filter(func(c): return c.car.pos.distance_to(player.pos) < 1500.0)


# ---------- busted consequences ----------

## What getting caught costs: a cash fine (cut hard if the precinct is paid off), heat cut to 40%, a few hours lost. Applies it and returns the story line.
static func busted_result(game: Node, wanted_stars: int) -> Dictionary:
	var biz: Dictionary = game.facts.biz if game.facts.get("biz", null) is Dictionary else {}
	var heat := float(biz.get("heat", 0.0))
	var paid: bool = Payoffs.paid(game, "cops")
	var fine := 400 + 350 * wanted_stars + int(heat) * 12
	if paid:
		fine = int(fine * 0.4)
	fine = mini(fine, maxi(0, int(game.money)))
	var line := "Busted. They cuff you, run the plates and take $%s." % Retro.fmt(fine)
	if paid:
		line = "Busted... until the sergeant sees whose car it is. He tears up most of it. $%s for the paperwork." % Retro.fmt(fine)
	if fine > 0:
		game._gain(-fine, 0, "Busted by the cops")
	if game.facts.get("biz", null) is Dictionary:
		game.facts.biz.heat = maxf(0.0, heat * 0.4)
	return {"fine": fine, "line": line, "hours": 3 + wanted_stars, "paid": paid}
