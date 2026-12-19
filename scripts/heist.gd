extends Node2D
## Chapter 4: the playable heist. Top-down, at night.
## WASD move, mouse aim, left click shoot, E (hold) crack the safe / stabilize a downed friend,
## F grab or let go of a downed friend to drag him to the car.
## Health: 3 hit points. 1-2 = WOUNDED (slower), 0 = DOWN (bleeds out in 30 s unless stabilized
## or dragged to the car). No friendly fire. Guards hear gunshots; seeing you fills the alarm,
## and a full alarm brings reinforcements through the back door.
## Steps: 1 get into the vault, 2 crack the safe, 3 get to the car with the money.

const TS := 32.0
const W := 44
const H := 26
const BLEED := 30.0
const GUARD_HP := 2
const SAVE_KEY := "heist_result"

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
var banner: Label
var title := "The Heist"
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	for w in WALLS + CRATES:
		walls.append(Rect2(w[0] * TS, w[1] * TS, w[2] * TS, w[3] * TS))
	player = {"pos": Vector2(3, 12) * TS, "hp": 3, "down": false, "bleed": BLEED}
	var h: Dictionary = Game._chap("heist") if Game.has_method("_chap") else {}
	title = h.get("title", "The Heist")
	for id in _crew_ids():
		crew.append({"id": id, "name": Game.person_name(id).get_slice(" ", 0), "pos": player.pos + Vector2(-30, 30 * crew.size() + 30), "hp": 3, "down": false, "bleed": BLEED, "cd": 1.0, "state": "fine"})
	for g in [[[14, 3], [14, 22]], [[19, 8], [29, 8]], [[24, 14], [24, 23]], [[29, 15], [18, 15]], [[35, 10], [41, 10]], [[38, 6], [34, 2]]]:
		guards.append({"pos": Vector2(g[0][0], g[0][1]) * TS, "a": Vector2(g[0][0], g[0][1]) * TS, "b": Vector2(g[1][0], g[1][1]) * TS, "to_b": true, "hp": GUARD_HP, "alert": false, "seen": Vector2.ZERO, "cd": 1.0, "dead": false, "face": Vector2.RIGHT})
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
	banner = Retro.label("", 30, Retro.EDGE, true)
	banner.position = Vector2(400, 380)
	banner.size = Vector2(800, 200)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(banner)
	_flash("%s\nWASD move, mouse aim, click to shoot" % title)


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
	for t in tracers:
		t.t -= delta
	tracers = tracers.filter(func(t): return t.t > 0.0)
	trauma = maxf(0.0, trauma - delta * 1.8)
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
	var spd := 170.0 if player.hp >= 3 else 115.0
	if dragging >= 0:
		spd = 85.0
	_move(player, d.normalized() * spd * delta)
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
	trauma = minf(1.0, trauma + 0.25)
	_noise(player.pos, 520.0)
	if Audio.has_method("gunshot"):
		Audio.call("gunshot", "pistol")
	if hit >= 0:
		_hurt_guard(hit)


func _hurt_guard(i: int) -> void:
	var g: Dictionary = guards[i]
	g.hp -= 1
	g.alert = true
	g.seen = player.pos
	if g.hp <= 0:
		g.dead = true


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
			elif dragging == i and _zone(EXIT).has_point(c.pos):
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
		var slot: Vector2 = player.pos + Vector2(-34, -24 + 48 * i)
		if c.pos.distance_to(slot) > 20.0:
			_move(c, (slot - c.pos).normalized() * minf(175.0, c.pos.distance_to(slot) * 4.0) * delta)
		c.cd -= delta
		if c.cd <= 0.0:
			for g in guards:
				if not g.dead and g.alert and c.pos.distance_to(g.pos) < 380.0 and _los(c.pos, g.pos):
					c.cd = 0.9
					var hitp: bool = rng.randf() < 0.45
					tracers.append({"a": c.pos, "b": g.pos if hitp else g.pos + Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30)), "t": 0.08, "col": Color(1, 0.9, 0.5)})
					if hitp:
						g.hp -= 1
						g.dead = g.hp <= 0
					break


func _guards(delta: float) -> void:
	for g in guards:
		if g.dead:
			continue
		var tg := {}
		var best: float = 99999.0
		for t in _targets():
			var d: float = g.pos.distance_to(t.pos)
			var in_cone: bool = g.alert or g.face.dot((t.pos - g.pos).normalized()) > 0.45
			if d < (420.0 if g.alert else 230.0) and in_cone and d < best and _los(g.pos, t.pos):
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
				g.cd = rng.randf_range(0.8, 1.3)
				var hitp: bool = rng.randf() < 0.4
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
	if alarm >= 100.0 and not alarm_on:
		alarm_on = true
		_flash("ALARM! More guards coming through the back.")
		if Audio.has_method("alarm_start"):
			Audio.call("alarm_start")
		for k in 3:
			guards.append({"pos": BACK_DOOR * TS + Vector2(k * 26, 0), "a": BACK_DOOR * TS, "b": BACK_DOOR * TS, "to_b": true, "hp": GUARD_HP, "alert": true, "seen": player.pos, "cd": 1.5, "dead": false, "face": Vector2.LEFT})


func _hit(t: Dictionary) -> void:
	t.hp -= 1
	if t == player:
		trauma = 1.0
	if t.hp <= 0:
		t.down = true
		t.bleed = BLEED
		if t == player:
			_flash("You're down! Hang on...")
		else:
			_flash("%s is down! Hold E to patch him up, or F to drag him to the car." % t.name)


func _objective(delta: float) -> void:
	match step:
		0:
			if _zone(VAULT).has_point(player.pos):
				step = 1
				_flash("The safe. Hold E to crack it.")
		1:
			if Input.is_physical_key_pressed(KEY_E) and player.pos.distance_to(SAFE * TS) < 50.0:
				crack_tick(delta)
		2:
			if _zone(EXIT).has_point(player.pos) and not player.down:
				_end(true, "")


func crack_tick(delta: float) -> void:
	crack += delta
	if crack >= 4.0:
		step = 2
		_noise(SAFE * TS, 260.0)
		_flash("Got it! Get to the car!")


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
	var msg: String = Game.heist_done(result)
	banner.modulate.a = 1.0
	banner.text = (why + "\n" if why != "" else "") + msg
	await get_tree().create_timer(4.0).timeout
	get_tree().change_scene_to_file("res://scenes/city.tscn")


func _hud() -> void:
	var goal: String = ["Get into the vault (far right).", "Hold E at the safe.", "Get to the car (far left)!"][step]
	var hp := "Health " + "■".repeat(int(player.hp)) + "□".repeat(3 - int(player.hp))
	if player.down:
		hp = "DOWN, bleeding out: %ds" % ceili(player.bleed)
	elif player.hp < 3:
		hp += "  (wounded)"
	var lines := ["%s  ·  %s" % [title, goal], "%s   ·   Alarm %d%%%s" % [hp, roundi(alarm), "  ALARM!" if alarm_on else ""]]
	for c in crew:
		var s: String = c.state
		if c.down and s == "fine":
			s = "DOWN %ds" % ceili(c.bleed)
		elif s == "fine":
			s = "■".repeat(int(c.hp))
		lines.append("%s: %s" % [c.name, s])
	if step == 1 and crack > 0.0:
		lines.append("Cracking: %d%%" % roundi(crack / 4.0 * 100.0))
	if _near_downed() >= 0:
		lines.append("Hold E: patch him up   ·   F: drag him")
	hud.text = "\n".join(lines)


func _draw() -> void:
	draw_rect(Rect2(0, 0, W * TS, H * TS), Color("3a342c"))
	draw_rect(_zone(VAULT), Color("4a4238"))
	var ex := _zone(EXIT)
	draw_rect(ex, Color("2b2b30"))
	draw_rect(Rect2(ex.position + Vector2(18, 70), Vector2(80, 130)), Color("1e1e24")) # the car
	draw_rect(Rect2(ex.position + Vector2(26, 80), Vector2(64, 34)), Color("5a6e8a"))
	for i in WALLS.size():
		draw_rect(walls[i], Color("1c1814"))
	for i in range(WALLS.size(), walls.size()):
		draw_rect(walls[i], Color("8a6a3a"))
		draw_rect(walls[i].grow(-4), Color("a07a44"))
	draw_circle(SAFE * TS, 14.0, Color("6a6a70") if step < 2 else Color("2a2a2a"))
	for l in [Vector2(6, 4), Vector2(20, 4), Vector2(20, 20), Vector2(37, 7)]:
		draw_circle(l * TS, 90.0, Color(1, 0.85, 0.5, 0.06)) # hanging lamps
	for g in guards:
		var col := Color("555555") if g.dead else (Color("c0392b") if g.alert else Color("2e4a7a"))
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
