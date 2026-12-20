extends Node2D
## Chapter 4: the playable heist. Top-down, at night.
## WASD move, mouse aim, left click shoot, E (hold) crack the safe / stabilize a downed friend,
## F grab or let go of a downed friend to drag him to the car.
## Health: 3 hit points. 1-2 = WOUNDED (slower), 0 = DOWN (bleeds out in 30 s unless stabilized
## or dragged to the car). No friendly fire. Guards hear gunshots; seeing you fills the alarm,
## and a full alarm brings reinforcements through the back door.
## Steps: 1 get into the vault, 2 crack the safe, 3 get to the car with the money.

const ROOM_FOR := {"romano": "harbor_vault", "kim": "midnight_menu", "hernandez": "border_crossing"}
var TS := 32.0
const W := 44
const H := 26
const BLEED := 30.0
const GUARD_HP := 2
const SAVE_KEY := "heist_result"
const CRACK := 50.0 # seconds of holding E on the safe (the vault is slow on purpose)
const PANEL_TIME := 6.0 # seconds to cut the alarm panel (the stealth option)
const WAVE_EVERY := 40.0 # seconds between police waves once the alarm is on
const MAX_ALIVE := 12
const TIER_HP := [2, 3, 4] # 0 security, 1 police, 2 SWAT
const TIER_NAME := ["Security", "Police", "SWAT"]

## Walls in tile units [x, y, w, h]: outer box, then the rooms (entrance, hall, vault).
const WALLS := [
	[0, 0, 44, 1], [0, 25, 44, 1], [0, 0, 1, 26], [43, 0, 1, 26],
	[10, 1, 1, 9], [10, 13, 1, 12], # entrance | hall (door gap 10..12)
	[32, 1, 1, 6], [32, 10, 1, 15], # hall | vault (door gap 7..9)
	[33, 13, 10, 1], # vault back room
]
const CRATES := [[15, 5, 2, 2], [15, 17, 2, 2], [20, 10, 3, 2], [26, 4, 2, 3], [26, 18, 2, 2], [21, 21, 2, 2], [36, 4, 2, 2]]
const EXIT := [1, 9, 4, 8] # the getaway car zone
const VAULT := [33, 1, 10, 12]
const SAFE := Vector2(40.5, 3.5)
const BACK_DOOR := Vector2(41.5, 20.5)

var walls: Array[Rect2] = []
var room := {} # the interiors thread's heist room (Interiors.ROOMS), when this gang has one
var exit_rect := Rect2()
var vault_rect := Rect2()
var safe_pos := Vector2.ZERO
var reinf_at: Array = []
var elapsed := 0.0
var wave := 0
var wave_t := 0.0
var alarm_off := false # the panel was cut: no alarm, no police
var panel_pos := Vector2.ZERO
var panel_t := 0.0
var back_rect := Rect2() # the service exit: quiet way out
var sneaking := false
var drill_t := 0.0
var fx := CombatFx.new()
var actors: Node2D
var _t := 0.0
var _music := -1.0
var player := {}
var crew: Array = [] # [{id, name, pos, hp, down, bleed, state}]
var guards: Array = []
var tracers: Array = [] # [{a, b, t, col}]
var alarm := 0.0
var alarm_on := false
var step := 0 # 0 vault, 1 crack, 2 out
var crack := 0.0
var hold_e := 0.0
var dragging := -1
var trauma := 0.0
var over := false
var result := {}
var _shot_cd := 0.0
var cam: Camera2D
var hud: Label
var hh: HeistHud
var banner: Label
var title := "The Heist"
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	var h: Dictionary = Game._chap("heist") if Game.has_method("_chap") else {}
	title = h.get("title", "The Heist")
	var rid: String = ROOM_FOR.get(Game.gang, "")
	if Interiors.ROOMS.has(rid) and Interiors.ROOMS[rid].has("heist"):
		_from_room(Interiors.ROOMS[rid])
	else:
		_default_level()
	for id in _crew_ids():
		var cp: Vector2 = player.pos + Vector2(-30, 30 * crew.size() + 30)
		if not room.is_empty() and crew.size() < room.heist.crew.size():
			cp = _tc(room.heist.crew[crew.size()])
		crew.append({"id": id, "name": Game.person_name(id).get_slice(" ", 0), "pos": cp, "hp": 3, "down": false, "bleed": BLEED, "cd": 1.0, "state": "fine", "look": _look(id), "cover": Vector2.ZERO, "has_cover": false, "ct": 0.0, "peek": 0.0, "peek_vec": Vector2.ZERO, "fired": false, "said": false, "shot_t": 9.0, "hit_t": 9.0, "face": Vector2.UP})
	actors = Node2D.new()
	add_child(actors)
	actors.draw.connect(_draw_actors)
	if room.is_empty():
		var mod := CanvasModulate.new()
		mod.color = Clock.light(23.0).lerp(Color.WHITE, 0.35)
		add_child(mod)
	cam = Camera2D.new()
	cam.zoom = Vector2(1.1, 1.1)
	add_child(cam)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Retro.label("", 18)
	hud.position = Vector2(20, 14)
	hud.size = Vector2(1100, 120)
	layer.add_child(hud)
	hh = HeistHud.new()
	layer.add_child(hh)
	banner = Retro.label("", 30, Retro.EDGE, true)
	banner.position = Vector2(400, 380)
	banner.size = Vector2(800, 200)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(banner)
	_flash("%s\nWASD move, mouse aim, click to shoot" % title)
	Audio.heist_start()


func _tc(t: Vector2i) -> Vector2:
	return (Vector2(t) + Vector2(0.5, 0.5)) * TS


func _guard(p: Vector2, q: Vector2, alert := false, tier := 0) -> Dictionary:
	var cols := [Color("2e2e3a"), Color("1c3a7a"), Color("101014")]
	return {"tier": tier, "pos": p, "a": p, "b": q, "to_b": true, "hp": TIER_HP[tier], "alert": alert, "seen": player.get("pos", p), "cd": 1.0, "dead": false, "face": Vector2.DOWN,
		"look": PixelPerson.look_extra(cols[tier], Color(["e8c4a0", "c8946a", "7a4a2e", "eccaa4"][guards.size() % 4])), "shot_t": 9.0, "hit_t": 9.0, "fall": 0.0}


## Build the level from the interiors thread's room: border walls, furniture as cover, its spawns and loot.
func _from_room(r: Dictionary) -> void:
	room = r.duplicate()
	room.people = {}
	room.extras = []
	TS = 48.0
	var sz: Vector2i = room.size
	var ex: Vector2i = room.exit
	walls.append(Rect2(0, 0, sz.x * TS, TS))
	walls.append(Rect2(0, 0, TS, sz.y * TS))
	walls.append(Rect2((sz.x - 1) * TS, 0, TS, sz.y * TS))
	walls.append(Rect2(0, (sz.y - 1) * TS, ex.x * TS, TS))
	walls.append(Rect2((ex.x + 1) * TS, (sz.y - 1) * TS, (sz.x - ex.x - 1) * TS, TS))
	for f in room.furniture:
		var fr: Rect2i = f[0]
		walls.append(Rect2(Vector2(fr.position) * TS, Vector2(fr.size) * TS).grow(-4))
	exit_rect = Rect2(Vector2(ex) * TS + Vector2(-TS, -TS * 0.3), Vector2(TS * 3, TS * 1.3))
	safe_pos = _tc(room.heist.loot)
	vault_rect = Rect2(safe_pos - Vector2(TS * 3, TS * 2), Vector2(TS * 6, TS * 4.5))
	reinf_at = [_tc(Vector2i(1, 1)), _tc(Vector2i(sz.x - 2, 1))]
	player = {"pos": _tc(room.heist.player[0]), "hp": 3, "down": false, "bleed": BLEED, "shot_t": 9.0, "hit_t": 9.0, "face": Vector2.UP}
	for e in room.heist.enemies:
		var a := _tc(e)
		var b := a + Vector2(TS * 3, 0)
		if _blocked(b) or b.x > (sz.x - 2) * TS:
			b = a - Vector2(TS * 3, 0)
		guards.append(_guard(a, b if not _blocked(b) else a))
	_extras()
	var view: Node2D = load("res://scripts/view/interior_view.gd").new()
	view.room = room
	view.player_pos = Vector2(-9999, -9999) # we draw the fighters ourselves
	add_child(view)


## Nearest open spot to a wanted position (furniture can be in the way).
func _free_near(p: Vector2) -> Vector2:
	for r in range(0, 8):
		for k in 8:
			var q := p + Vector2.RIGHT.rotated(k * TAU / 8.0) * r * TS * 0.5
			if not _blocked(q, 14.0):
				return q
	return p


## Stealth route pieces and the extra guards: an alarm panel, a quiet service exit, a second line inside.
func _extras() -> void:
	var sz: Vector2i = room.size
	panel_pos = _free_near(_tc(Vector2i(2, sz.y - 3)))
	back_rect = Rect2(_free_near(_tc(Vector2i(1, sz.y / 2))) - Vector2(TS, TS * 1.2), Vector2(TS * 2, TS * 2.4))
	for k in 2: # inner guards by the vault, tougher than the doormen
		var a := _free_near(safe_pos + Vector2((k * 2 - 1) * TS * 3.0, TS * 2.5))
		var b := _free_near(a + Vector2(TS * 4.0 * (1 - k * 2), 0))
		guards.append(_guard(a, b, false, 1 if k == 1 else 0))
	var c := _free_near(_tc(Vector2i(sz.x / 2, sz.y / 2)))
	guards.append(_guard(c, _free_near(c + Vector2(0, TS * 3)), false, 0))


func _default_level() -> void:
	for w in WALLS + CRATES:
		walls.append(Rect2(w[0] * TS, w[1] * TS, w[2] * TS, w[3] * TS))
	exit_rect = _zone(EXIT)
	vault_rect = _zone(VAULT)
	safe_pos = SAFE * TS
	reinf_at = [BACK_DOOR * TS]
	panel_pos = Vector2(3, 3) * TS
	back_rect = Rect2(Vector2(40, 22) * TS, Vector2(3, 3) * TS)
	player = {"pos": Vector2(3, 12) * TS, "hp": 3, "down": false, "bleed": BLEED, "shot_t": 9.0, "hit_t": 9.0, "face": Vector2.RIGHT}
	for g in [[[14, 3], [14, 22]], [[19, 8], [29, 8]], [[24, 14], [24, 23]], [[29, 15], [18, 15]], [[35, 10], [41, 10]], [[38, 6], [34, 2]]]:
		guards.append(_guard(Vector2(g[0][0], g[0][1]) * TS, Vector2(g[1][0], g[1][1]) * TS))


func _look(id: String) -> Dictionary:
	if Game.PEOPLE.has(id):
		return PixelPerson.look_for(id)
	var h: Dictionary = Game.facts.get("hires", {}).get(id, {})
	return PixelPerson.look_extra(Color(h.get("suit", "5a4a3a")), Color(h.get("skin", "e0b48c")))


func _crew_ids() -> Array:
	var out := []
	if Game.crew != null:
		for id in Game.crew.alive_ids():
			if out.size() < 2:
				out.append(id)
	if out.is_empty():
		var buddy: String = {"romano": "tony", "kim": "han", "hernandez": "mateo"}.get(Game.gang, "")
		if buddy != "" and Game.alive(buddy):
			out.append(buddy)
	return out


func _flash(t: String) -> void:
	banner.text = t
	banner.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(banner, "modulate:a", 0.0, 0.8)


# ---------- geometry ----------
func _blocked(p: Vector2, r := 10.0) -> bool:
	for w in walls:
		if w.grow(r).has_point(p):
			return true
	return false


func _move(e: Dictionary, v: Vector2) -> void:
	var p: Vector2 = e.pos
	if not _blocked(p + Vector2(v.x, 0)):
		p.x += v.x
	if not _blocked(p + Vector2(0, v.y)):
		p.y += v.y
	e.pos = p


func _los(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 8.0)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		for w in walls:
			if w.has_point(p):
				return false
	return true


func _ray_end(a: Vector2, dir: Vector2, max_d := 900.0) -> Vector2:
	var p := a
	var d := 0.0
	while d < max_d:
		p = a + dir * d
		for w in walls:
			if w.has_point(p):
				return p
		d += 6.0
	return p


func _zone(z: Array) -> Rect2:
	return Rect2(z[0] * TS, z[1] * TS, z[2] * TS, z[3] * TS)


# ---------- loop ----------
func _process(delta: float) -> void:
	if over:
		return
	_player(delta)
	_crew_ai(delta)
	_guards(delta)
	_objective(delta)
	elapsed += delta
	if alarm_on:
		wave_t += delta
		if wave_t >= WAVE_EVERY:
			wave_t = 0.0
			_spawn_wave()
	var level := 2.0 if alarm_on else (1.0 if guards.any(func(g): return g.alert and not g.dead) else 0.0)
	if level != _music:
		_music = level
		Audio.set_heist_intensity(level)
	for t in tracers:
		t.t -= delta
	tracers = tracers.filter(func(t): return t.t > 0.0)
	trauma = maxf(0.0, trauma - delta * 1.8)
	_t += delta
	for e in [player] + crew + guards:
		e.shot_t = float(e.get("shot_t", 9.0)) + delta
		e.hit_t = float(e.get("hit_t", 9.0)) + delta
		if e.get("dead", false):
			e.fall = minf(1.0, float(e.get("fall", 0.0)) + delta * 3.0)
	if dragging >= 0 and int(_t * 10.0) % 3 == 0:
		fx.add_smear(crew[dragging].pos, crew[dragging].pos + Vector2(2, 2))
	actors.queue_redraw()
	cam.position = player.pos
	cam.offset = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 14.0 * trauma * trauma
	_hud()
	queue_redraw()


func _player(delta: float) -> void:
	if player.down:
		player.bleed -= delta
		if player.bleed <= 0.0:
			_end(false, "You bled out on the warehouse floor. Everything goes quiet.")
		return
	var d := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A): d.x -= 1
	if Input.is_physical_key_pressed(KEY_D): d.x += 1
	if Input.is_physical_key_pressed(KEY_W): d.y -= 1
	if Input.is_physical_key_pressed(KEY_S): d.y += 1
	sneaking = Input.is_physical_key_pressed(KEY_SHIFT) and dragging < 0
	var spd := 170.0 if player.hp >= 3 else 115.0
	if sneaking:
		spd *= 0.55
	if dragging >= 0:
		spd = 85.0
	_move(player, d.normalized() * spd * delta)
	player.face = (get_global_mouse_position() - player.pos).normalized()
	if dragging >= 0:
		var c: Dictionary = crew[dragging]
		c.pos = c.pos.lerp(player.pos - d.normalized() * 26.0, 0.25)
	_shot_cd -= delta
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _shot_cd <= 0.0:
		shoot(get_global_mouse_position())
	var e := Input.is_physical_key_pressed(KEY_E)
	var near := _near_downed()
	if e and near >= 0 and step != 1:
		hold_e += delta
		if hold_e >= 2.5:
			hold_e = 0.0
			stabilize(near)
	elif not (e and step == 1):
		hold_e = 0.0


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_F:
		toggle_drag()


func _near_downed() -> int:
	for i in crew.size():
		var c: Dictionary = crew[i]
		if c.down and c.state != "dead" and c.pos.distance_to(player.pos) < 48.0:
			return i
	return -1


func toggle_drag() -> void:
	if dragging >= 0:
		dragging = -1
		return
	dragging = _near_downed()


func stabilize(i: int) -> void:
	var c: Dictionary = crew[i]
	c.down = false
	c.hp = 1
	c.bleed = BLEED
	if dragging == i:
		dragging = -1
	_flash("%s is back on his feet. Barely." % c.name)


## Player shot: hitscan to the first guard on the line, or the wall.
func shoot(at: Vector2) -> void:
	_shot_cd = 0.22
	var dir: Vector2 = (at - player.pos).normalized().rotated(rng.randf_range(-0.04, 0.04) * (1.0 if player.hp >= 3 else 3.0))
	var end := _ray_end(player.pos, dir)
	var hit := -1
	var best: float = player.pos.distance_to(end)
	for i in guards.size():
		var g: Dictionary = guards[i]
		if g.dead:
			continue
		var to: Vector2 = g.pos - player.pos
		var along := to.dot(dir)
		if along > 0.0 and along < best and (to - dir * along).length() < 13.0:
			best = along
			hit = i
	end = player.pos + dir * best
	tracers.append({"a": player.pos, "b": end, "t": 0.08, "col": Color(1, 0.9, 0.5)})
	player.shot_t = 0.0
	player.face = dir
	trauma = minf(1.0, trauma + 0.25)
	_noise(player.pos, 520.0)
	Audio.gunshot("pistol")
	if hit >= 0:
		_hurt_guard(hit)


func _hurt_guard(i: int) -> void:
	var g: Dictionary = guards[i]
	g.hp -= 1
	g.hit_t = 0.0
	fx.add_blood(g.pos, (g.pos - player.pos).normalized(), 3)
	g.alert = true
	g.seen = player.pos
	if g.hp <= 0:
		g.dead = true
		Audio.body_fall()


func _noise(p: Vector2, radius: float) -> void:
	alarm = minf(100.0, alarm + 4.0)
	for g in guards:
		if not g.dead and g.pos.distance_to(p) < radius:
			g.alert = true
			g.seen = p


func _targets() -> Array: # things guards shoot at
	var out := []
	if not player.down:
		out.append(player)
	for c in crew:
		if not c.down and c.state != "dead":
			out.append(c)
	return out


func _crew_ai(delta: float) -> void:
	for i in crew.size():
		var c: Dictionary = crew[i]
		if c.state == "dead" or c.state == "saved":
			continue
		if c.down:
			if dragging != i:
				c.bleed -= delta
			if c.bleed <= 0.0:
				c.state = "dead"
				c.down = false
				if dragging == i:
					dragging = -1
				_flash("%s is gone." % c.name)
			elif dragging == i and (exit_rect.has_point(c.pos) or back_rect.has_point(c.pos)):
				c.state = "saved"
				c.down = false
				dragging = -1
				_flash("%s is in the car. He'll live." % c.name)
			continue
		# a friend picks you up if you go down
		if player.down:
			if c.pos.distance_to(player.pos) > 30.0:
				_move(c, (player.pos - c.pos).normalized() * 150.0 * delta)
			else:
				c.cd -= delta
				if c.cd <= -2.0:
					player.down = false
					player.hp = 1
					player.bleed = BLEED
					c.cd = 1.0
					_flash("%s drags you up. \"Not tonight.\"" % c.name)
			continue
		var threat := _threat_for(c)
		if threat.is_empty():
			c.has_cover = false
			c.peek = 0.0
			var slot: Vector2 = player.pos + Vector2(-34, -24 + 48 * i)
			if c.pos.distance_to(slot) > 20.0:
				_move(c, (slot - c.pos).normalized() * minf(175.0, c.pos.distance_to(slot) * 4.0) * delta)
			continue
		_crew_fight(c, i, threat, delta)


## The nearest alerted guard within reach of this friend, or {}.
func _threat_for(c: Dictionary) -> Dictionary:
	var best := {}
	var bd := 460.0
	for g in guards:
		if not g.dead and g.alert:
			var d: float = c.pos.distance_to(g.pos)
			if d < bd:
				bd = d
				best = g
	return best


## Gunfight: take cover behind furniture, lean out to shoot, and when hurt stay hidden or fall back to the car.
func _crew_fight(c: Dictionary, i: int, threat: Dictionary, delta: float) -> void:
	var low: bool = c.hp <= 1
	if low and not c.said:
		c.said = true
		_flash("%s is hurt and keeps his head down." % c.name)
	c.ct -= delta
	if c.ct <= 0.0 or not c.has_cover:
		c.ct = 0.7
		var cv := _find_cover(c, i, threat.pos, low)
		c.has_cover = cv != Vector2.INF
		if c.has_cover:
			c.cover = cv
	if c.peek > 0.0: # leaning out: out and back along the peek vector
		c.peek -= delta
		var k: float = 1.0 - absf(1.0 - c.peek / 0.3)
		c.pos = c.cover + c.peek_vec * clampf(k, 0.0, 1.0)
		if not c.fired and c.peek <= 0.3:
			c.fired = true
			_crew_shoot(c, threat, 0.5)
		if c.peek <= 0.0:
			c.pos = c.cover
		return
	if not c.has_cover:
		if low: # nowhere to hide: back off toward the car
			_move(c, (exit_rect.get_center() - c.pos).normalized() * 190.0 * delta)
		else:
			c.cd -= delta
			if c.cd <= 0.0 and _los(c.pos, threat.pos):
				c.cd = 1.1
				_crew_shoot(c, threat, 0.45)
		return
	if c.pos.distance_to(c.cover) > 6.0:
		_move(c, (c.cover - c.pos).normalized() * (200.0 if low else 180.0) * delta)
		if c.pos.distance_to(c.cover) < 10.0:
			c.pos = c.cover
		return
	c.face = (threat.pos - c.pos).normalized()
	c.cd -= delta
	if c.cd > 0.0:
		return
	if low and c.pos.distance_to(threat.pos) > 140.0:
		c.cd = 1.0 # hurt: stays behind the cover unless the guard is on top of him
		return
	c.cd = 1.2 if c.hp >= 3 else 1.9
	for sgn in [1.0, -1.0]:
		var v: Vector2 = (threat.pos - c.cover).normalized().rotated(PI * 0.5 * sgn) * 30.0
		if not _blocked(c.cover + v, 8.0) and _los(c.cover + v, threat.pos):
			c.peek_vec = v
			c.peek = 0.6
			c.fired = false
			return


func _crew_shoot(c: Dictionary, g: Dictionary, acc: float) -> void:
	if g.dead or not _los(c.pos, g.pos):
		return
	var hitp: bool = rng.randf() < acc
	tracers.append({"a": c.pos, "b": g.pos if hitp else g.pos + Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30)), "t": 0.08, "col": Color(1, 0.9, 0.5)})
	c.shot_t = 0.0
	Audio.gunshot("pistol")
	c.face = (g.pos - c.pos).normalized()
	if hitp:
		g.hp -= 1
		g.hit_t = 0.0
		g.dead = g.hp <= 0
		if g.dead:
			Audio.body_fall()
		fx.add_blood(g.pos, c.face, 3)


## A spot beside furniture that hides this friend from the threat. Healthy: close to the fight. Hurt: as far from it as possible.
func _find_cover(c: Dictionary, i: int, tp: Vector2, low: bool) -> Vector2:
	var best := Vector2.INF
	var bs := 1e9
	for w in walls:
		if maxf(w.size.x, w.size.y) > TS * 10.0:
			continue
		for f in [0.2, 0.5, 0.8]:
			for p in [Vector2(w.position.x - 24.0, w.position.y + w.size.y * f), Vector2(w.end.x + 24.0, w.position.y + w.size.y * f),
					Vector2(w.position.x + w.size.x * f, w.position.y - 24.0), Vector2(w.position.x + w.size.x * f, w.end.y + 24.0)]:
				var dc: float = c.pos.distance_to(p)
				if dc > 380.0 or _blocked(p, 10.0):
					continue
				var dt: float = p.distance_to(tp)
				if dt < 70.0 or (not low and (dt > 400.0 or p.distance_to(player.pos) > 360.0)):
					continue
				var taken := false
				for j in crew.size():
					if j != i and crew[j].get("has_cover", false) and crew[j].cover.distance_to(p) < 40.0:
						taken = true
				if taken or _los(p, tp):
					continue
				var sc: float = dc - (dt * 0.6 if low else 0.0)
				if sc < bs:
					bs = sc
					best = p
	return best


func _guards(delta: float) -> void:
	for g in guards:
		if g.dead:
			continue
		var tg := {}
		var best: float = 99999.0
		for t in _targets():
			var d: float = g.pos.distance_to(t.pos)
			var in_cone: bool = g.alert or g.face.dot((t.pos - g.pos).normalized()) > 0.45
			var sight := 420.0 if g.alert else 230.0
			if t == player and sneaking and not g.alert:
				sight = 120.0
			if d < sight and in_cone and d < best and _los(g.pos, t.pos):
				best = d
				tg = t
		if not tg.is_empty():
			if not g.alert:
				g.alert = true
				_noise(g.pos, 300.0) # "HEY!"
			g.seen = tg.pos
			alarm = minf(100.0, alarm + 9.0 * delta)
			g.face = (tg.pos - g.pos).normalized()
			if best > 160.0:
				_move(g, g.face * 70.0 * delta)
			g.cd -= delta
			if g.cd <= 0.0:
				g.cd = rng.randf_range(0.8, 1.3) * [1.0, 0.85, 0.65][g.get("tier", 0)]
				g.shot_t = 0.0
				Audio.gunshot("revolver")
				var hitp: bool = rng.randf() < [0.4, 0.45, 0.5][g.get("tier", 0)]
				tracers.append({"a": g.pos, "b": tg.pos if hitp else tg.pos + Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40)), "t": 0.08, "col": Color(1, 0.5, 0.4)})
				if hitp:
					_hit(tg)
		elif g.alert:
			var to: Vector2 = g.seen - g.pos
			if to.length() > 12.0:
				g.face = to.normalized()
				_move(g, g.face * 110.0 * delta)
		else:
			var goal: Vector2 = g.b if g.to_b else g.a
			if g.pos.distance_to(goal) < 6.0:
				g.to_b = not g.to_b
			else:
				g.face = (goal - g.pos).normalized()
				_move(g, g.face * 55.0 * delta)
	if alarm_off:
		alarm = 0.0
	elif alarm >= 100.0 and not alarm_on:
		alarm_on = true
		wave_t = 0.0
		Audio.alarm_start()
		_spawn_wave()


## Police waves: back-door cops first, then more from the front, then SWAT.
func _spawn_wave() -> void:
	var tiers: Array = [[1, 1, 1], [1, 1, 1, 1], [2, 1, 1, 1], [2, 2, 1]][mini(wave, 3)] if wave < 4 else [2, 2, 2]
	var msgs := ["ALARM! Police coming through the back.", "More cops, now at the front door too.", "SWAT is moving in!", "Another SWAT team! Get out!"]
	_flash(msgs[mini(wave, 3)])
	var spots: Array = reinf_at.duplicate()
	if wave >= 1:
		spots.append(exit_rect.get_center() + Vector2(0, -TS * 2.0))
	var alive := guards.filter(func(g): return not g.dead).size()
	for k in tiers.size():
		if alive + k >= MAX_ALIVE:
			break
		var at: Vector2 = _free_near(spots[k % spots.size()] + Vector2(0, (k / spots.size()) * 22))
		guards.append(_guard(at, at, true, tiers[k]))
	wave += 1


func _hit(t: Dictionary) -> void:
	t.hp -= 1
	t.hit_t = 0.0
	fx.add_blood(t.pos, Vector2.DOWN, 3)
	Audio.hit()
	if t == player:
		trauma = 1.0
	if t.hp <= 0:
		t.down = true
		t.bleed = BLEED
		fx.add_pool(t.pos)
		if t == player:
			_flash("You're down! Hang on...")
		else:
			_flash("%s is down! Hold E to patch him up, or F to drag him to the car." % t.name)


func _objective(delta: float) -> void:
	_panel(delta)
	match step:
		0:
			if vault_rect.has_point(player.pos):
				step = 1
				_flash("The safe. Hold E to crack it.")
		1:
			if Input.is_physical_key_pressed(KEY_E) and player.pos.distance_to(safe_pos) < TS * 1.8:
				crack_tick(delta)
			else:
				crack = maxf(0.0, crack - delta * 0.4)
		2:
			if (exit_rect.has_point(player.pos) or back_rect.has_point(player.pos)) and not player.down:
				_end(true, "")


## Hold E at the alarm panel before anyone raises the alarm: no alarm, no police.
func _panel(delta: float) -> void:
	if alarm_off or alarm_on or player.down:
		return
	if Input.is_physical_key_pressed(KEY_E) and player.pos.distance_to(panel_pos) < TS * 1.6:
		panel_t += delta
		if panel_t >= PANEL_TIME:
			alarm_off = true
			_flash("Alarm panel cut. No police tonight. Stay quiet.")
	else:
		panel_t = maxf(0.0, panel_t - delta)


func crack_tick(delta: float) -> void:
	crack += delta
	drill_t += delta
	if drill_t >= 8.0: # the drill is loud
		drill_t = 0.0
		_noise(safe_pos, 320.0)
	if crack >= CRACK:
		step = 2
		_noise(safe_pos, 260.0)
		_flash("Got it! Get to the car, or slip out the back door.")


# ---------- end ----------
## Result: {"ok": bool, "alarm": bool, "crew": {id: fine|hurt|saved|dead|left}}
func _end(ok: bool, why: String) -> void:
	over = true
	var cr := {}
	for c in crew:
		var st: String = c.state
		if st == "fine":
			if c.down:
				st = "left"
			elif c.hp < 3:
				st = "hurt"
		cr[c.id] = st
	result = {"ok": ok, "alarm": alarm_on, "crew": cr}
	Audio.alarm_stop()
	Audio.heist_end()
	var msg: String = Game.heist_done(result)
	banner.modulate.a = 1.0
	banner.text = (why + "\n" if why != "" else "") + msg
	await get_tree().create_timer(4.0).timeout
	get_tree().change_scene_to_file("res://scenes/city.tscn")


func _hud() -> void:
	var goal: String = (["Find the money. Cut the alarm panel (hold E) and sneak (Shift) to stay quiet.", "Hold E at the safe to crack it. Cops will come if the alarm goes.", "Out! Front door car, or the back door."] if not room.is_empty() else ["Get into the vault (far right).", "Hold E at the safe.", "Get to the car (far left)!"])[step]
	goal += "   %d:%02d" % [int(elapsed) / 60, int(elapsed) % 60]
	if sneaking:
		goal += "   (sneaking)"
	var hint := ""
	if _near_downed() >= 0:
		hint = "Hold E: patch him up   ·   F: drag him"
	hud.text = ""
	hh.set_state({"title": title, "goal": goal, "hp": int(player.hp), "down": player.down, "bleed": player.bleed, "alarm": alarm, "alarm_on": alarm_on,
		"crew": crew, "crack": crack / CRACK if step == 1 else 0.0, "hint": hint})


static func _facing(v: Vector2) -> int:
	if absf(v.x) > absf(v.y):
		return 3 if v.x > 0 else 2
	return 0 if v.y > 0 else 1


func _state(e: Dictionary) -> String:
	if e.get("dead", false) or e.get("state", "") == "dead":
		return "dead" if float(e.get("fall", 1.0)) >= 1.0 else "fall"
	if e.get("down", false):
		return "down"
	if float(e.get("shot_t", 9.0)) < 0.12:
		return "shoot"
	if int(e.get("hp", 3)) < 3:
		return "wounded"
	return "aim"


func _fighter(e: Dictionary, look: Dictionary) -> void:
	var f := _facing(e.get("face", Vector2.DOWN))
	var st := _state(e)
	var tip := PixelPerson.draw_combat(actors, e.pos, look, f, st, _t, clampf(1.0 - float(e.hit_t) * 8.0, 0.0, 1.0), float(e.get("fall", 0.0)), _t * 10.0)
	if float(e.shot_t) < 0.06:
		CombatFx.muzzle_flash(actors, tip, f, float(e.shot_t))


func _draw_actors() -> void:
	if room.is_empty():
		return
	fx.draw(actors)
	var items: Array = []
	for g in guards:
		items.append([g.pos.y, g, g.look])
	for c in crew:
		if c.state != "saved":
			items.append([c.pos.y, c, c.look])
	items.append([player.pos.y, player, PixelPerson.look_for("player")])
	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		var e: Dictionary = it[1]
		if e.has("alert") and not e.dead and not e.alert:
			actors.draw_colored_polygon(PackedVector2Array([e.pos, e.pos + e.face.rotated(0.5) * 160.0, e.pos + e.face.rotated(-0.5) * 160.0]), Color(1, 1, 0.7, 0.06))
		_fighter(e, it[2])
		if e.has("alert") and e.alert and not e.dead:
			actors.draw_string(ThemeDB.fallback_font, e.pos + Vector2(-4, -58), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Pal.RED)
	for t in tracers:
		CombatFx.tracer(actors, t.a, t.b, 0.08 - float(t.t))
	if step < 2:
		actors.draw_arc(safe_pos, 26.0 + sin(_t * 4.0) * 3.0, 0, TAU, 24, Color(1, 0.85, 0.3, 0.7), 2.0)
	actors.draw_rect(exit_rect, Color(0.4, 1, 0.5, 0.12 if step == 2 else 0.04))
	actors.draw_rect(back_rect, Color(0.4, 0.8, 1, 0.16 if step == 2 else 0.05))
	actors.draw_string(ThemeDB.fallback_font, back_rect.position + Vector2(0, -4), "BACK DOOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.85, 1))
	if not alarm_off and not alarm_on:
		actors.draw_arc(panel_pos, 18.0 + sin(_t * 3.0) * 2.0, 0, TAU, 20, Color(0.5, 0.8, 1, 0.8), 2.0)
		actors.draw_string(ThemeDB.fallback_font, panel_pos + Vector2(-26, -24), "ALARM PANEL" if panel_t <= 0.0 else "CUTTING %d%%" % int(panel_t / PANEL_TIME * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.85, 1))


func _draw() -> void:
	if not room.is_empty():
		return
	draw_rect(Rect2(0, 0, W * TS, H * TS), Color("3a342c"))
	draw_rect(_zone(VAULT), Color("4a4238"))
	var ex := exit_rect
	draw_rect(ex, Color("2b2b30"))
	draw_rect(Rect2(ex.position + Vector2(18, 70), Vector2(80, 130)), Color("1e1e24")) # the car
	draw_rect(Rect2(ex.position + Vector2(26, 80), Vector2(64, 34)), Color("5a6e8a"))
	for i in WALLS.size():
		draw_rect(walls[i], Color("1c1814"))
	for i in range(WALLS.size(), walls.size()):
		draw_rect(walls[i], Color("8a6a3a"))
		draw_rect(walls[i].grow(-4), Color("a07a44"))
	draw_circle(safe_pos, 14.0, Color("6a6a70") if step < 2 else Color("2a2a2a"))
	for l in [Vector2(6, 4), Vector2(20, 4), Vector2(20, 20), Vector2(37, 7)]:
		draw_circle(l * TS, 90.0, Color(1, 0.85, 0.5, 0.06)) # hanging lamps
	for g in guards:
		var col: Color = Color("555555") if g.dead else (Color("c0392b") if g.alert else [Color("2e4a7a"), Color("1c3a9a"), Color("202024")][g.get("tier", 0)])
		draw_circle(g.pos, 11.0, col)
		if not g.dead:
			draw_line(g.pos, g.pos + g.face * 18.0, Color.BLACK, 3.0)
			if not g.alert:
				draw_colored_polygon(PackedVector2Array([g.pos, g.pos + g.face.rotated(0.5) * 120.0, g.pos + g.face.rotated(-0.5) * 120.0]), Color(1, 1, 0.7, 0.05))
	for c in crew:
		if c.state == "saved":
			continue
		var cc := Color("444444") if c.state == "dead" else (Color("b08040") if c.down else Color("e9c46a"))
		draw_circle(c.pos, 11.0, cc)
	var pc := Color("b08040") if player.down else Color("f4ead5")
	draw_circle(player.pos, 12.0, pc)
	if not player.down:
		draw_line(player.pos, player.pos + (get_global_mouse_position() - player.pos).normalized() * 22.0, Color.BLACK, 4.0)
	for t in tracers:
		draw_line(t.a, t.b, t.col, 2.0)
