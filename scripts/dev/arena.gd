class_name Arena
extends Node2D
## DEV ONLY (Game.DEV_ARENA). Combat test arena: room-to-room fights for agents and Owen. Remove with scripts/dev/,
## scenes/arena.tscn, the title button and Game.DEV_ARENA.
## Agents: Arena.start(tree, config) opens it; headless tests drive ArenaSim directly (tests/test_arena.gd).
## Keys: WASD move, mouse aim, click fire/punch, R reload/clear jam, H heal self (hold), E revive (hold), F drag,
## 1-5 weapon (fist pistol revolver shotgun tommy), V vest, G god mode, N spawn enemy, T spawn teammate,
## K kill enemies, Space next room when clear, Esc back to title.

static var pending: Dictionary = {}

const PRESET := {"seed": 1, "player": {"weapon": "pistol", "vest": false, "medkits": 3}, "rooms": [
	{"enemies": [], "allies": 0, "cover": false},
	{"enemies": ["fist", "fist"], "allies": 0, "cover": false},
	{"enemies": ["pistol", "pistol"], "allies": 0, "cover": true},
	{"enemies": ["revolver", "shotgun"], "allies": 1, "cover": true},
	{"enemies": ["pistol", "fist", "tommy"], "allies": 2, "cover": false}]}

var sim := ArenaSim.new()
var fx := CombatFx.new()
var cam: Camera2D
var hud: Label
var tracers: Array = []
var _t := 0.0
var _looks: Dictionary = {}
var _msg := ""
var _msg_t := 0.0


## Open the arena from anywhere (title button, an agent's script). config = ArenaSim.setup config; {} = preset tour.
static func start(tree: SceneTree, config: Dictionary = {}) -> void:
	pending = config if not config.is_empty() else PRESET.duplicate(true)
	tree.change_scene_to_file("res://scenes/arena.tscn")


func _ready() -> void:
	sim.setup(pending if not pending.is_empty() else PRESET.duplicate(true))
	cam = Camera2D.new()
	cam.position = Vector2(ArenaSim.ROOM_W, ArenaSim.ROOM_H) * ArenaSim.TS * 0.5
	cam.zoom = Vector2(1.0, 1.0)
	add_child(cam)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Retro.label("", 16)
	hud.position = Vector2(12, 8)
	hud.size = Vector2(1000, 400)
	layer.add_child(hud)


func _look(f: Dictionary) -> Dictionary:
	if not _looks.has(f.id):
		var suit: Color = {"p": Color("3a3a4a"), "a": Color("4a6a4a"), "e": Color("7a3030")}[f.team]
		_looks[f.id] = PixelPerson.look_extra(suit, Color("e0b48c"))
	return _looks[f.id]


func _say(m: String) -> void:
	_msg = m
	_msg_t = 2.5


func _process(delta: float) -> void:
	_t += delta
	_msg_t -= delta
	var p: Dictionary = sim.player()
	if sim.can_act(p):
		var d := Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_A): d.x -= 1
		if Input.is_physical_key_pressed(KEY_D): d.x += 1
		if Input.is_physical_key_pressed(KEY_W): d.y -= 1
		if Input.is_physical_key_pressed(KEY_S): d.y += 1
		var spd: float = 170.0 if float(p.hp) >= ArenaSim.MAX_HP else 115.0
		if p.dragging >= 0:
			spd = 85.0
		if not p.action.is_empty():
			spd = 0.0
		sim.move(p, d.normalized() * spd * delta)
		if p.dragging < 0 or d != Vector2.ZERO:
			p.face = (get_global_mouse_position() - p.pos).normalized()
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			sim.fire(p, get_global_mouse_position())
		_hold(p, "heal", KEY_H)
		_hold(p, "revive", KEY_E)
	sim.step(delta)
	_play_events()
	for f in sim.fighters:
		if f.has("last_tracer"):
			tracers.append({"a": f.last_tracer[0], "b": f.last_tracer[1], "t": 0.08})
			f.erase("last_tracer")
	for tr in tracers:
		tr.t -= delta
	tracers = tracers.filter(func(x: Dictionary) -> bool: return x.t > 0.0)
	if sim.room_clear() and sim.room_idx + 1 < sim.rooms.size():
		_say("Room clear. Space for the next room.")
	_hud()
	queue_redraw()


func _hold(p: Dictionary, kind: String, key: Key) -> void:
	if Input.is_physical_key_pressed(key):
		if p.action.is_empty():
			sim.start_action(p, kind)
	elif not p.action.is_empty() and p.action.kind == kind:
		sim.cancel_action(p)


func _play_events() -> void:
	for e in sim.events:
		if e.begins_with("shot:"):
			Audio.gunshot(e.get_slice(":", 1))
		elif e.begins_with("hit:"):
			Audio.hit()
		elif e.begins_with("dead") or e.begins_with("down"):
			Audio.body_fall()
	sim.events.clear()


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	var p: Dictionary = sim.player()
	match ev.physical_keycode:
		KEY_R: sim.reload(p)
		KEY_F: sim.toggle_drag(p)
		KEY_1: sim.set_weapon(p, "fist")
		KEY_2: sim.set_weapon(p, "pistol")
		KEY_3: sim.set_weapon(p, "revolver")
		KEY_4: sim.set_weapon(p, "shotgun")
		KEY_5: sim.set_weapon(p, "tommy")
		KEY_V: p.vest = not p.vest
		KEY_G: sim.god = not sim.god
		KEY_N: sim.spawn("e", ["pistol", "fist", "shotgun", "revolver"][randi() % 4], Vector2(ArenaSim.ROOM_W - 3, 2 + randi() % 8) * ArenaSim.TS)
		KEY_T: sim.spawn("a", "pistol", Vector2(3, 2 + randi() % 8) * ArenaSim.TS)
		KEY_K:
			for f in sim.alive_enemies():
				f.dead = true
		KEY_SPACE:
			if sim.room_clear() and not sim.next_room():
				_say("Last room cleared. You win.")
		KEY_ESCAPE: get_tree().change_scene_to_file("res://scenes/title.tscn")


func _hud() -> void:
	var p: Dictionary = sim.player()
	var s := "ARENA [DEV]  room %d/%d  enemies %d   god %s\n" % [sim.room_idx + 1, sim.rooms.size(), sim.alive_enemies().size(), "ON" if sim.god else "off"]
	s += "HP %.1f/3  %s  vest %s  medkits %d\n" % [p.hp, ArenaSim.state_of(p).to_upper(), "yes" if p.vest else "no", p.medkits]
	s += "%s  ammo %d/%d%s%s" % [p.weapon, p.ammo, p.reserve, "  JAMMED (R)" if p.jammed else "", "  RELOADING" if p.reload_t > 0.0 else ""]
	if p.down:
		s += "\nDOWN: bleeding out in %d s" % int(p.bleed)
	if not p.action.is_empty():
		s += "\n%s %d%%" % [p.action.kind, int(100.0 * p.action.t / p.action.need)]
	for f in sim.fighters:
		if f.team == "a":
			s += "\nally %s HP %.1f %s" % [f.name, f.hp, ArenaSim.state_of(f)]
	if _msg_t > 0.0:
		s += "\n" + _msg
	s += "\n1-5 weapon  R reload  H heal  E revive  F drag  V vest  G god  N enemy  T ally  K kill  Space next  Esc quit"
	hud.text = s


func _draw() -> void:
	var W: float = ArenaSim.ROOM_W * ArenaSim.TS
	var H: float = ArenaSim.ROOM_H * ArenaSim.TS
	draw_rect(Rect2(0, 0, W, H), Color("3a342c"))
	for w in sim.walls:
		draw_rect(w, Color("1c1814"))
	for c in sim.covers:
		draw_rect(c, Color("8a6a3a"))
		draw_rect(c.grow(-4), Color("a07a44"))
	var order: Array[Dictionary] = sim.fighters.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.y < b.pos.y)
	for f in order:
		var st: String = "aim"
		if f.dead:
			st = "dead"
		elif f.down:
			st = "down"
		elif f.shot_t < 0.12:
			st = "shoot"
		elif f.team != "e" and float(f.hp) < ArenaSim.MAX_HP:
			st = "wounded"
		var face: int = _facing(f.face)
		var tip: Vector2 = PixelPerson.draw_combat(self, f.pos, _look(f), face, st, _t, clampf(1.0 - float(f.hit_t) * 8.0, 0.0, 1.0), 1.0 if f.dead else 0.0, _t * 10.0)
		if f.shot_t < 0.06:
			CombatFx.muzzle_flash(self, tip, face, f.shot_t)
		if not f.dead:
			draw_rect(Rect2(f.pos + Vector2(-12, -62), Vector2(24.0 * clampf(f.hp / ArenaSim.MAX_HP, 0, 1), 3)), Color(0.4, 1, 0.4) if f.team != "e" else Color(1, 0.4, 0.4))
	for tr in tracers:
		CombatFx.tracer(self, tr.a, tr.b, 0.08 - float(tr.t))


static func _facing(v: Vector2) -> int:
	if absf(v.x) > absf(v.y):
		return 3 if v.x > 0 else 2
	return 0 if v.y > 0 else 1
