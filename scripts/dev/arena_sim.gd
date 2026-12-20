class_name ArenaSim
extends RefCounted
## DEV ONLY (Game.DEV_ARENA). Pure combat rules for the test arena: fists, guns, reload and jams, hit locations,
## vests, wounded/down/bleed, healing, reviving, dragging, and simple enemy/ally AI. No drawing, no Game needed,
## so agents can run it headless: var s := ArenaSim.new(); s.setup({...}); s.step(0.1).
## Zone damage mirrors GunRange.damage (copied so headless -s tests don't need the Game autoload).
const ZONE_DMG := {"head": 2.0, "chest": 1.0, "limb": 0.5}

const TS := 32.0
const ROOM_W := 22
const ROOM_H := 12
const MAX_HP := 3.0
const BLEED := 30.0
const ENEMY_HP := 2.0
const HEAL_TIME := 3.0
const REVIVE_TIME := 2.5

## range px, cd secs, mag, reload secs, jam chance, pellets, spread radians, dmg multiplier, auto (hold to fire)
const WEAPONS := {
	"fist": {"range": 34.0, "cd": 0.45, "mag": 0, "reload": 0.0, "jam": 0.0, "pellets": 1, "spread": 0.0, "mult": 0.5, "melee": true},
	"pistol": {"range": 520.0, "cd": 0.25, "mag": 8, "reload": 1.4, "jam": 0.03, "pellets": 1, "spread": 0.05, "mult": 1.0},
	"revolver": {"range": 560.0, "cd": 0.5, "mag": 6, "reload": 2.2, "jam": 0.0, "pellets": 1, "spread": 0.03, "mult": 1.25},
	"shotgun": {"range": 300.0, "cd": 0.8, "mag": 2, "reload": 2.5, "jam": 0.04, "pellets": 6, "spread": 0.28, "mult": 0.6},
	"tommy": {"range": 460.0, "cd": 0.09, "mag": 30, "reload": 2.8, "jam": 0.02, "pellets": 1, "spread": 0.12, "mult": 0.7},
}

var rng := RandomNumberGenerator.new()
var walls: Array[Rect2] = []  # block movement and bullets
var covers: Array[Rect2] = [] # low walls: block movement and bullets too, enemies run behind them
var fighters: Array[Dictionary] = []
var events: Array[String] = [] # "shot:pistol", "hit:head", "jam", "down:ally", ... (view plays sounds from these)
var god := false
var enemy_ai := true # false freezes enemies (tests, or poking at healing in peace)
var room_idx := 0
var rooms: Array = []
var t := 0.0
var _next_id := 1


## config: {seed, rooms: [{enemies: ["pistol","fist"], allies: 1, cover: true}], player: {weapon, vest, medkits, hp}}
func setup(config: Dictionary) -> void:
	rng.seed = int(config.get("seed", 1))
	rooms = config.get("rooms", [{"enemies": ["pistol"], "allies": 0, "cover": true}])
	fighters.clear()
	var pc: Dictionary = config.get("player", {})
	var p: Dictionary = _make("player", "p", Vector2(3, ROOM_H / 2.0) * TS, str(pc.get("weapon", "pistol")))
	p.vest = bool(pc.get("vest", false))
	p.medkits = int(pc.get("medkits", 3))
	p.hp = float(pc.get("hp", MAX_HP))
	fighters.append(p)
	room_idx = 0
	_build_room()


func player() -> Dictionary:
	return fighters[0]


func _make(nm: String, team: String, pos: Vector2, weapon: String) -> Dictionary:
	var w: Dictionary = WEAPONS[weapon]
	var hp: float = ENEMY_HP if team == "e" else MAX_HP
	var f: Dictionary = {"id": _next_id, "name": nm, "team": team, "pos": pos, "hp": hp, "down": false, "dead": false, "bleed": BLEED,
		"weapon": weapon, "ammo": int(w.mag), "reserve": int(w.mag) * 4, "reload_t": 0.0, "jammed": false, "cd": 0.5 + rng.randf() * 0.5,
		"vest": false, "medkits": 0, "face": Vector2.RIGHT, "action": {}, "dragging": -1, "shot_t": 9.0, "hit_t": 9.0, "hits_taken": 0}
	_next_id += 1
	return f


func _build_room() -> void:
	walls.clear()
	covers.clear()
	var W: float = ROOM_W * TS
	var H: float = ROOM_H * TS
	walls.append(Rect2(0, 0, W, TS))
	walls.append(Rect2(0, H - TS, W, TS))
	walls.append(Rect2(0, 0, TS, H))
	walls.append(Rect2(W - TS, 0, TS, H))
	var r: Dictionary = rooms[room_idx]
	if bool(r.get("cover", true)):
		covers.append(Rect2(9 * TS, 3 * TS, TS, 2 * TS))
		covers.append(Rect2(9 * TS, 7 * TS, TS, 2 * TS))
		covers.append(Rect2(14 * TS, 5 * TS, TS, 2 * TS))
	# keep the player, drop old enemies and allies
	var keep: Array[Dictionary] = [fighters[0]]
	var allies: Array[Dictionary] = []
	for f in fighters:
		if f.team == "a" and not f.dead:
			allies.append(f)
	fighters = keep
	fighters[0].pos = Vector2(3, ROOM_H / 2.0) * TS
	for i in allies.size():
		allies[i].pos = Vector2(2, 3 + i * 3) * TS
		fighters.append(allies[i])
	for i in int(r.get("allies", 0)):
		spawn("a", "pistol", Vector2(2, 2.5 + i * 3) * TS)
	var es: Array = r.get("enemies", [])
	for i in es.size():
		spawn("e", str(es[i]), Vector2(ROOM_W - 3, 2.5 + (i * 2.7)) * TS)


func spawn(team: String, weapon: String, pos: Vector2) -> Dictionary:
	var f: Dictionary = _make("Enemy" if team == "e" else "Ally", team, pos, weapon)
	if team == "a":
		f.name = "Tony"
		f.medkits = 1
	fighters.append(f)
	return f


func alive_enemies() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f in fighters:
		if f.team == "e" and not f.dead:
			out.append(f)
	return out


func room_clear() -> bool:
	return alive_enemies().is_empty()


## Walk through to the next room (call when clear). Returns false at the last room.
func next_room() -> bool:
	if room_idx + 1 >= rooms.size():
		return false
	room_idx += 1
	_build_room()
	return true


# ---------- geometry ----------
func blocked(p: Vector2, r: float = 10.0) -> bool:
	for w in walls:
		if w.grow(r).has_point(p):
			return true
	for c in covers:
		if c.grow(r).has_point(p):
			return true
	return false


func move(f: Dictionary, v: Vector2) -> void:
	var p: Vector2 = f.pos
	if not blocked(p + Vector2(v.x, 0)):
		p.x += v.x
	if not blocked(p + Vector2(0, v.y)):
		p.y += v.y
	f.pos = p


func los(a: Vector2, b: Vector2) -> bool:
	var n: int = int(a.distance_to(b) / 8.0)
	for i in range(1, n):
		var p: Vector2 = a.lerp(b, float(i) / n)
		for w in walls:
			if w.has_point(p):
				return false
		for c in covers:
			if c.has_point(p):
				return false
	return true


func _ray_len(a: Vector2, dir: Vector2, max_d: float) -> float:
	var d: float = 0.0
	while d < max_d:
		var p: Vector2 = a + dir * d
		for w in walls:
			if w.has_point(p):
				return d
		for c in covers:
			if c.has_point(p):
				return d
		d += 6.0
	return max_d


# ---------- combat ----------
## You and your teammates are one side (no friendly fire).
static func friends(a: Dictionary, b: Dictionary) -> bool:
	return (a.team == "e") == (b.team == "e")


func can_act(f: Dictionary) -> bool:
	return not f.down and not f.dead


## Pull the trigger / swing. Returns true when a shot or punch actually went off.
func fire(f: Dictionary, at: Vector2) -> bool:
	if not can_act(f) or f.cd > 0.0 or f.reload_t > 0.0 or not f.action.is_empty():
		return false
	var w: Dictionary = WEAPONS[f.weapon]
	var dir: Vector2 = (at - f.pos).normalized()
	if dir == Vector2.ZERO:
		return false
	f.face = dir
	f.cd = float(w.cd)
	if bool(w.get("melee", false)):
		f.shot_t = 0.0
		events.append("punch")
		var best: Dictionary = {}
		var bd: float = float(w.range)
		for o in fighters:
			if not friends(o, f) and not o.dead and not o.down and o.pos.distance_to(f.pos) < bd and dir.dot((o.pos - f.pos).normalized()) > 0.5:
				bd = o.pos.distance_to(f.pos)
				best = o
		if not best.is_empty():
			hit(best, "head" if rng.randf() < 0.15 else "chest", float(w.mult), f)
		return true
	if f.jammed:
		events.append("click")
		return false
	if f.ammo <= 0:
		events.append("click")
		return false
	if rng.randf() < float(w.jam):
		f.jammed = true
		events.append("jam")
		return false
	f.ammo -= 1
	f.shot_t = 0.0
	events.append("shot:" + str(f.weapon))
	for k in int(w.pellets):
		var d: Vector2 = dir.rotated(rng.randfn(0.0, float(w.spread)))
		var reach: float = _ray_len(f.pos, d, float(w.range))
		var best_o: Dictionary = {}
		var best_a: float = reach
		for o in fighters:
			if friends(o, f) or o.dead or o.down:
				continue
			var to: Vector2 = o.pos - f.pos
			var along: float = to.dot(d)
			if along > 0.0 and along < best_a and (to - d * along).length() < 13.0:
				best_a = along
				best_o = o
		if not best_o.is_empty():
			var roll: float = rng.randf()
			hit(best_o, "head" if roll < 0.12 else ("limb" if roll < 0.40 else "chest"), float(w.mult), f)
		f.last_tracer = [f.pos, f.pos + d * best_a]
		events.append("tracer")
	return true


func reload(f: Dictionary) -> void:
	if not can_act(f):
		return
	var w: Dictionary = WEAPONS[f.weapon]
	if f.jammed:
		f.jammed = false
		f.reload_t = 0.8 # clearing a jam
		events.append("clear")
	elif int(w.mag) > 0 and f.ammo < int(w.mag) and f.reserve > 0 and f.reload_t <= 0.0:
		f.reload_t = float(w.reload)
		events.append("reload")


func set_weapon(f: Dictionary, weapon: String) -> void:
	var old: Dictionary = WEAPONS[f.weapon]
	f.reserve = int(f.reserve) + int(f.ammo) if int(old.mag) > 0 else int(f.reserve)
	f.weapon = weapon
	f.jammed = false
	f.reload_t = 0.0
	var w: Dictionary = WEAPONS[weapon]
	f.ammo = mini(int(w.mag), int(f.reserve)) if int(w.mag) > 0 else 0
	f.reserve = maxi(0, int(f.reserve) - int(f.ammo)) if int(w.mag) > 0 else int(f.reserve)
	if int(w.mag) > 0 and f.reserve + f.ammo < int(w.mag) * 3:
		f.reserve = int(w.mag) * 3 # arena: never run dry for long


func hit(t_f: Dictionary, zone: String, mult: float, from: Dictionary) -> void:
	var dmg: float = float(ZONE_DMG.get(zone, 0.0)) * mult
	if t_f.vest and zone == "chest":
		t_f.vest = false
		dmg = 0.0
		events.append("vest")
	if t_f.team == "p" and god:
		dmg = 0.0
	t_f.hp -= dmg
	t_f.hit_t = 0.0
	if dmg > 0.0:
		t_f.action = {} # getting shot interrupts healing and reviving
	t_f.hits_taken += 1
	t_f.last_zone = zone
	events.append("hit:" + zone)
	if t_f.team == "e":
		t_f.alert = true
	if t_f.hp <= 0.0:
		t_f.hp = 0.0
		if t_f.team == "e":
			t_f.dead = true
			events.append("dead:enemy")
		else:
			t_f.down = true
			t_f.bleed = BLEED
			t_f.action = {}
			events.append("down:" + str(t_f.team))
			if t_f.dragging >= 0:
				t_f.dragging = -1


## States for the HUD: fine, wounded (under full hp), down, dead.
static func state_of(f: Dictionary) -> String:
	if f.dead:
		return "dead"
	if f.down:
		return "down"
	return "wounded" if float(f.hp) < MAX_HP and f.team != "e" else "fine"


## Start a timed action: "heal" (self, uses a medkit) or "revive" (nearest downed friend of f's team).
func start_action(f: Dictionary, kind: String) -> bool:
	if not can_act(f) or not f.action.is_empty():
		return false
	if kind == "heal":
		if int(f.medkits) <= 0 or float(f.hp) >= MAX_HP:
			return false
		f.action = {"kind": "heal", "t": 0.0, "need": HEAL_TIME}
		return true
	if kind == "revive":
		var tgt: int = _near_downed(f)
		if tgt < 0:
			return false
		f.action = {"kind": "revive", "t": 0.0, "need": REVIVE_TIME, "target": tgt}
		return true
	return false


func cancel_action(f: Dictionary) -> void:
	f.action = {}


func _near_downed(f: Dictionary) -> int:
	for i in fighters.size():
		var o: Dictionary = fighters[i]
		if o != f and friends(o, f) and o.down and not o.dead and o.pos.distance_to(f.pos) < 48.0:
			return i
	return -1


## Grab or let go of the nearest downed friend; he is pulled behind you while you move.
func toggle_drag(f: Dictionary) -> void:
	if f.dragging >= 0:
		f.dragging = -1
		return
	f.dragging = _near_downed(f)


func _tick_action(f: Dictionary, dt: float) -> void:
	if f.action.is_empty():
		return
	f.action.t += dt
	if f.action.t < f.action.need:
		return
	if f.action.kind == "heal":
		f.medkits -= 1
		f.hp = minf(MAX_HP, float(f.hp) + 1.5)
		events.append("healed")
	else:
		var o: Dictionary = fighters[int(f.action.target)]
		if o.down and not o.dead:
			o.down = false
			o.hp = 1.0
			o.bleed = BLEED
			events.append("revived:" + str(o.team))
	f.action = {}


# ---------- the loop ----------
func step(dt: float) -> void:
	t += dt
	for f in fighters:
		f.cd = maxf(0.0, float(f.cd) - dt)
		f.shot_t = float(f.shot_t) + dt
		f.hit_t = float(f.hit_t) + dt
		if f.reload_t > 0.0:
			f.reload_t -= dt
			if f.reload_t <= 0.0 and not f.jammed:
				var mag: int = int(WEAPONS[f.weapon].mag)
				var n: int = mini(mag - int(f.ammo), int(f.reserve))
				if n > 0:
					f.ammo += n
					f.reserve -= n
		if f.down and not f.dead and f.dragging < 0 and not _being_dragged(f):
			f.bleed -= dt
			if f.bleed <= 0.0:
				f.dead = true
				f.down = false
				events.append("dead:" + str(f.team))
		if f.dragging >= 0:
			var o: Dictionary = fighters[f.dragging]
			if o.down and not o.dead:
				o.pos = o.pos.lerp(f.pos - f.face * 26.0, 0.25)
			else:
				f.dragging = -1
		_tick_action(f, dt)
		if f.team == "e" and enemy_ai:
			_enemy_ai(f, dt)
		elif f.team == "a":
			_ally_ai(f, dt)


func _being_dragged(f: Dictionary) -> bool:
	for o in fighters:
		if o.dragging >= 0 and fighters[o.dragging] == f:
			return true
	return false


func _nearest(f: Dictionary, team: String, need_los: bool = true) -> Dictionary:
	var best: Dictionary = {}
	var bd: float = 99999.0
	for o in fighters:
		if o.team == team and not o.dead and not o.down:
			var d: float = o.pos.distance_to(f.pos)
			if d < bd and (not need_los or los(f.pos, o.pos)):
				bd = d
				best = o
	return best


func _cover_spot(f: Dictionary, from: Vector2) -> Vector2:
	var best: Vector2 = Vector2.ZERO
	var bd: float = 99999.0
	for c in covers:
		var away: Vector2 = (c.get_center() - from).normalized()
		var spot: Vector2 = c.get_center() + away * (TS * 1.1)
		if not blocked(spot) and spot.distance_to(f.pos) < bd:
			bd = spot.distance_to(f.pos)
			best = spot
	return best


func _enemy_ai(f: Dictionary, dt: float) -> void:
	if f.dead:
		return
	var tg: Dictionary = _nearest(f, "p")
	var ta: Dictionary = _nearest(f, "a")
	if tg.is_empty() or (not ta.is_empty() and ta.pos.distance_to(f.pos) < tg.pos.distance_to(f.pos)):
		tg = ta
	if tg.is_empty():
		if f.get("alert", false):
			var any: Dictionary = _nearest(f, "p", false)
			if not any.is_empty():
				f.face = (any.pos - f.pos).normalized()
				move(f, f.face * 60.0 * dt)
		return
	f.alert = true
	f.face = (tg.pos - f.pos).normalized()
	var d: float = tg.pos.distance_to(f.pos)
	var w: Dictionary = WEAPONS[f.weapon]
	if bool(w.get("melee", false)):
		if d > 28.0:
			move(f, f.face * 85.0 * dt)
		else:
			fire(f, tg.pos)
		return
	# hurt: run for cover; otherwise hold ~200px and shoot
	if float(f.hp) <= 1.0 and not covers.is_empty() and f.ammo > 0:
		var spot: Vector2 = _cover_spot(f, tg.pos)
		if spot != Vector2.ZERO and spot.distance_to(f.pos) > 8.0:
			move(f, (spot - f.pos).normalized() * 95.0 * dt)
			return
	if f.ammo <= 0 or f.jammed:
		reload(f)
		return
	if d > 220.0:
		move(f, f.face * 70.0 * dt)
	elif d < 120.0:
		move(f, -f.face * 60.0 * dt)
	if rng.randf() < 0.02 + dt:
		fire(f, tg.pos + Vector2(rng.randfn(0, 26), rng.randfn(0, 26)))


func _ally_ai(f: Dictionary, dt: float) -> void:
	if f.down or f.dead:
		return
	var p: Dictionary = player()
	if p.down and not p.dead and f.pos.distance_to(p.pos) < 40.0:
		if f.action.is_empty():
			start_action(f, "revive")
		return
	if p.down and not p.dead:
		move(f, (p.pos - f.pos).normalized() * 140.0 * dt)
		return
	var tg: Dictionary = _nearest(f, "e")
	if not tg.is_empty() and f.pos.distance_to(tg.pos) < float(WEAPONS[f.weapon].range):
		f.face = (tg.pos - f.pos).normalized()
		if f.ammo <= 0 or f.jammed:
			reload(f)
		elif rng.randf() < 0.1 + dt:
			fire(f, tg.pos + Vector2(rng.randfn(0, 14), rng.randfn(0, 14)))
		return
	if float(f.hp) < 2.0 and f.medkits > 0 and f.action.is_empty():
		start_action(f, "heal")
		return
	var slot: Vector2 = p.pos + Vector2(-34, 30)
	if f.pos.distance_to(slot) > 28.0:
		move(f, (slot - f.pos).normalized() * 150.0 * dt)
