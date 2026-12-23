class_name RangeGame
extends CanvasLayer
## One lane of Sarge's range. stage = {kind: paper|reload|silhouette|cover, title, tip, shots}. WASD walks, the mouse aims,
## click fires, R reloads or clears a jam, hold S behind the cover block to duck. Never a fail state: Sarge just grades you.
## Result: {shots, hits, score, kills, hurt}. Esc skips the lane.

signal finished(result: Dictionary)

const W := 1600.0
const H := 900.0
const LINE_Y := 724.0
const COVER := Rect2(620, 742, 360, 60)
const MEN_X := [470.0, 800.0, 1130.0]

var stage: Dictionary = {}
var kind := "paper"
var goal := 6
var _board := Control.new()
var pos := Vector2(800, 810)
var ammo := GunRange.MAG
var reload_t := 0.0
var clear_t := 0.0
var jammed := false
var pulls := 0
var shots := 0
var hits := 0
var score := 0
var kills := 0
var hurt := 0
var moving := false
var kick := 0.0
var done := false
var armed := true
var duck := false
var msg := ""
var msg_t := 0.0
var holes: Array = [] # [Vector2, Color]
var flash := 0.0
var _t := 0.0
var rng := RandomNumberGenerator.new()
# cover drill: one gunman at a time
var men: Array = [] # silhouettes: {x, hp}
var pop := {} # {x, phase 0 wait 1 up 2 aiming 3 down, t, hp, fired}
var pops_done := 0
var _end_t := -1.0


static func play(parent: Node, st: Dictionary) -> Dictionary:
	var g := RangeGame.new()
	g.stage = st
	parent.add_child(g)
	var res: Dictionary = await g.finished
	g.queue_free()
	return res


func _ready() -> void:
	layer = 40
	rng.randomize()
	kind = str(stage.get("kind", "paper"))
	goal = int(stage.get("shots", 6))
	armed = kind != "paper"
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw_board)
	add_child(_board)
	if kind == "silhouette":
		for x in MEN_X:
			men.append({"x": x, "hp": 99.0})
	if kind == "cover":
		pops_done = 0
		pop = {"x": 1180.0, "phase": 0, "t": 1.4, "hp": 2.0, "fired": false}
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _say(t: String, secs := 1.6) -> void:
	msg = t
	msg_t = secs


func _process(delta: float) -> void:
	_t += delta
	msg_t -= delta
	kick = maxf(0.0, kick - delta * 6.0)
	flash = maxf(0.0, flash - delta * 2.5)
	if done:
		_board.queue_redraw()
		return
	var d := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A): d.x -= 1
	if Input.is_physical_key_pressed(KEY_D): d.x += 1
	duck = kind == "cover" and Input.is_physical_key_pressed(KEY_S) and pos.x > COVER.position.x and pos.x < COVER.end.x
	if kind != "cover" and not duck:
		if Input.is_physical_key_pressed(KEY_W): d.y -= 1
		if Input.is_physical_key_pressed(KEY_S): d.y += 1
	elif kind == "cover" and not duck:
		pass
	if duck:
		d = Vector2.ZERO
	moving = d != Vector2.ZERO
	pos = (pos + d.normalized() * 260.0 * delta).clamp(Vector2(110, 690), Vector2(1490, 850))
	if kind == "cover":
		pos.y = 810.0
	if kind == "paper" and not armed and pos.y <= LINE_Y + 18.0:
		armed = true
		_say("On the line. Now aim with the mouse and click.", 2.4)
	if reload_t > 0.0:
		reload_t -= delta
		if reload_t <= 0.0:
			ammo = GunRange.MAG
			_say("Loaded.", 0.8)
	if clear_t > 0.0:
		clear_t -= delta
		if clear_t <= 0.0:
			jammed = false
			_say("Cleared.", 0.8)
	if kind == "cover":
		_pop(delta)
	if _end_t >= 0.0:
		_end_t -= delta
		if _end_t < 0.0:
			done = true
	_board.queue_redraw()


func _input(ev: InputEvent) -> void:
	# Whatever the range uses is used up here: a click must not also drive the car behind it, Esc must not also open the pause menu.
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if done:
			finish()
		else:
			_fire()
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.physical_keycode == KEY_R and not done:
			get_viewport().set_input_as_handled()
			_reload()
		elif ev.physical_keycode == KEY_ESCAPE or (done and ev.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E]):
			get_viewport().set_input_as_handled()
			finish()


func finish() -> void:
	if is_queued_for_deletion():
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finished.emit({"shots": shots, "hits": hits, "score": score, "kills": kills, "hurt": hurt})


func _reload() -> void:
	if jammed:
		if clear_t <= 0.0:
			clear_t = GunRange.CLEAR_TIME
			_say("Racking the slide...", 0.8)
	elif ammo < GunRange.MAG and reload_t <= 0.0:
		reload_t = GunRange.RELOAD_TIME
		_say("Reloading... (cover helps)", 1.0)


func spread() -> float:
	var s := 16.0 * GunRange.looseness(Game)
	if moving:
		s *= 2.4
	return s + kick * 14.0


func _fire() -> void:
	if not armed or duck:
		_say("Stand up and get on the line first." if not armed else "Stand up to shoot.", 1.0)
		return
	if jammed or clear_t > 0.0 or reload_t > 0.0:
		return
	if ammo <= 0:
		_say("Click. Empty. Press R.", 1.2)
		return
	pulls += 1
	if (kind == "reload" and pulls == 4 and not stage.get("_jammed", false)) or rng.randf() < GunRange.jam_chance(Game):
		stage["_jammed"] = true
		jammed = true
		_say("JAM! Press R to rack it.", 2.5)
		Audio.bad()
		return
	ammo -= 1
	shots += 1
	kick = 1.0
	Audio.gunshot("pistol")
	var m := _board.get_local_mouse_position()
	var off := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * spread()
	var p := m + off + Vector2(-GunRange.looseness(Game) * 7.0, 0) # the pistol pulls left
	_resolve(p)
	if kind != "cover" and shots >= goal and _end_t < 0.0:
		_end_t = 0.9
		_say("Lane done. Click to continue.", 5.0)


func _resolve(p: Vector2) -> void:
	var col := Color("14100d")
	if kind == "silhouette":
		for m: Dictionary in men:
			var z := GunRange.zone((p - Vector2(m.x, 560.0)) / 2.2)
			if z != "":
				var pts := GunRange.points(z)
				score += pts
				hits += 1
				_say("%s: %d" % [z.to_upper(), pts], 1.0)
				Audio.hit()
				holes.append([p, Color("d63a2f")])
				return
		_say("MISS", 0.6)
		holes.append([p, col])
	elif kind == "cover":
		if not pop.is_empty() and int(pop.phase) in [1, 2]:
			var z := GunRange.zone((p - Vector2(float(pop.x), 520.0)) / 1.6)
			if z != "":
				pop.hp = float(pop.hp) - GunRange.damage(z)
				hits += 1
				_say(z.to_upper(), 0.8)
				Audio.hit()
				if float(pop.hp) <= 0.0:
					kills += 1
					_pop_down(true)
				return
		_say("MISS", 0.6)
	else:
		var c := Vector2(800, 330)
		var dist := p.distance_to(c)
		if dist <= 150.0:
			hits += 1
			score += int(10 - dist / 16.0)
			Audio.hit()
			holes.append([p, Color("d63a2f")])
			_say("Hit." if dist > 40.0 else "Bullseye!", 0.8)
		else:
			holes.append([p, col])
			_say("MISS: it was on the paper, not near it.", 1.0)


func _pop(delta: float) -> void:
	if pops_done >= goal or pop.is_empty():
		return
	pop.t = float(pop.t) - delta
	match int(pop.phase):
		0:
			if pop.t <= 0.0:
				pop.phase = 1
				pop.t = 0.9
				pop.fired = false
				pop.x = [450.0, 1180.0][rng.randi() % 2]
		1:
			if pop.t <= 0.0:
				pop.phase = 2
				pop.t = 0.9 # the tell: he is aiming. Duck now.
				_say("He's aiming! Duck behind cover (hold S)!", 1.0)
		2:
			if pop.t <= 0.0:
				if not duck:
					hurt += 1
					flash = 1.0
					Audio.bad()
					_say("You got clipped. Cover is for ducking.", 1.4)
				else:
					_say("Rounds hit the block. That's what it's for.", 1.4)
				Audio.gunshot("pistol")
				_pop_down(false)
		3:
			if pop.t <= 0.0:
				pop.phase = 0
				pop.t = 1.2
				pop.hp = 2.0
				if pops_done >= goal and _end_t < 0.0:
					_end_t = 0.6
					_say("Drill done. Click to continue.", 5.0)


func _pop_down(killed: bool) -> void:
	pops_done += 1
	pop.phase = 3
	pop.t = 0.8
	if killed:
		_say("Dropped him. Back down behind the block.", 1.4)


func _draw_man(c: Vector2, s: float, col: Color, tint := Color.WHITE) -> void:
	var x := func(r: Rect2) -> Rect2: return Rect2(c + r.position * s, r.size * s)
	_board.draw_rect(x.call(GunRange.CHEST), col)
	_board.draw_rect(x.call(GunRange.ARM_L), col.darkened(0.15))
	_board.draw_rect(x.call(GunRange.ARM_R), col.darkened(0.15))
	_board.draw_rect(x.call(GunRange.LEGS), col.darkened(0.3))
	_board.draw_circle(c + GunRange.HEAD_C * s, GunRange.HEAD_R * s, col.lightened(0.1))
	if tint != Color.WHITE:
		_board.draw_circle(c + GunRange.HEAD_C * s, GunRange.HEAD_R * s * 0.5, tint)


func _draw_board() -> void:
	var b := _board
	b.draw_rect(Rect2(-1000, 0, W + 2000, H), Color("2a2622"))
	b.draw_rect(Rect2(-1000, 0, W + 2000, 140), Color("1c1916"))
	for i in 5: # lane dividers
		b.draw_rect(Rect2(i * 400 - 4, 140, 8, 560), Color("3a342c"))
	b.draw_rect(Rect2(-1000, 690, W + 2000, 210), Color("4a3a28")) # bench floor
	b.draw_rect(Rect2(-1000, LINE_Y - 4, W + 2000, 8), Color("e0a526") if kind == "paper" and not armed else Color("8a6a2a"))
	var font := ThemeDB.fallback_font
	b.draw_string(font, Vector2(30, 52), str(stage.get("title", "Lane")), HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Retro.EDGE)
	b.draw_string(font, Vector2(30, 98), str(stage.get("tip", "")), HORIZONTAL_ALIGNMENT_LEFT, 1540, 22, Retro.TEXT)
	b.draw_string(font, Vector2(30, 126), "WASD walk   mouse aim   click fire   R reload / clear jam   Esc skip lane", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Retro.DIM)
	if kind in ["paper", "reload"]:
		for r in [150.0, 110.0, 70.0, 30.0]:
			b.draw_circle(Vector2(800, 330), r, Color("f2e8d0") if int(r / 40.0) % 2 == 1 else Color("14100d"))
	elif kind == "silhouette":
		for m: Dictionary in men:
			_draw_man(Vector2(m.x, 560), 2.2, Color("e8dcc0"))
		b.draw_string(font, Vector2(30, 160), "Head 10   Chest 5   Arms and legs 2", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Retro.GREEN)
		b.draw_string(font, Vector2(1380, 160), "Score %d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Retro.EDGE)
	elif kind == "cover":
		for x in [450.0, 1180.0]:
			b.draw_rect(Rect2(x - 70, 470, 140, 90), Color("5a4630")) # crates they pop out of
		if not pop.is_empty() and int(pop.phase) in [1, 2]:
			_draw_man(Vector2(float(pop.x), 520), 1.6, Color("8a3a32") if int(pop.phase) == 2 else Color("e8dcc0"))
			if int(pop.phase) == 2:
				b.draw_string(font, Vector2(float(pop.x) - 10, 340), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 80, Retro.HOT)
		b.draw_rect(COVER, Color("6a6a70"))
		b.draw_rect(Rect2(COVER.position, Vector2(COVER.size.x, 8)), Color("9a9aa0"))
		b.draw_string(font, Vector2(COVER.position.x + 150, COVER.position.y + 40), "COVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Retro.INK)
		b.draw_string(font, Vector2(1380, 160), "Down %d/%d  Hit %d" % [kills, goal, hurt], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Retro.EDGE)
	for h: Array in holes:
		b.draw_circle(h[0], 4.0, h[1])
	# you: a shooter seen from behind (ducking = low)
	var body := Color("4a5a8a")
	var hh := 22.0 if duck else 50.0
	b.draw_rect(Rect2(pos.x - 20, pos.y - hh, 40, hh + 20), body)
	b.draw_circle(Vector2(pos.x, pos.y - hh - 12), 14.0, Color("e0b090"))
	if not duck:
		b.draw_rect(Rect2(pos.x + 10, pos.y - hh - 6, 8, 34), Color("14100d"))
	# ammo pips
	for i in GunRange.MAG:
		b.draw_rect(Rect2(1380 + i * 30, 840, 22, 36), Retro.EDGE if i < ammo else Color("3a342c"))
	if jammed:
		b.draw_string(font, Vector2(1100, 830), "JAMMED", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Retro.HOT)
	elif ammo == 0 and reload_t <= 0.0:
		b.draw_string(font, Vector2(1100, 830), "EMPTY: R", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Retro.HOT)
	if msg_t > 0.0:
		b.draw_string(font, Vector2(0, 640), msg, HORIZONTAL_ALIGNMENT_CENTER, W, 34, Retro.CREAM)
	if flash > 0.0:
		b.draw_rect(Rect2(0, 0, W, H), Color(0.84, 0.23, 0.18, flash * 0.35))
	if armed and not duck and not done:
		var m := b.get_local_mouse_position()
		b.draw_arc(m, spread(), 0, TAU, 40, Color(1, 1, 1, 0.45), 2.0)
		b.draw_line(m + Vector2(-10, 0), m + Vector2(10, 0), Retro.CREAM, 2.0)
		b.draw_line(m + Vector2(0, -10), m + Vector2(0, 10), Retro.CREAM, 2.0)
