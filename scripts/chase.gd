class_name Chase
extends Node2D
## Getaway chase: top-down free driving (CarPhysics, the same WASD drift model as the city) through a walled road grid, with the real cop
## pursuit AI (scripts/world/pursuit.gd: flow-field cops, PIT, SUV, roadblocks). W/S gas and brake-reverse, A/D steer, Shift or Space handbrake.
## Survive `length` seconds (or shake every star). You lose when the car is wrecked (hp 0) or boxed in and busted. Nothing hits you in the first
## 3 s and cops always spawn off screen. Pure rules live in step(); drawing and input are thin so tests can drive step() headless.

const W := 640.0
const H := 720.0
const TS := 48.0
const BLOCK := 8 ## tiles per city block; the first 2 tiles of every block are road (roads are 96 px wide, twice the city's)
const SIZE := 80 ## arena is SIZE x SIZE tiles, walled in
const DURATION := 40.0
const GRACE := 3.0
const PERRO := true
## Santo Perro story chase. `cfg` comes from the mission step (FightCfg.read()), or a test sets it before add_child. All keys optional:
##   length seconds (default 40), vehicle "sedan" (default) | "boat" | "lowrider" | "van" | "hatchback" | "hearse", hp, cops (more = more stars, default 2 stars),
##   rivals (gang cars: +1 star and the PIT cops are painted gang colours), lines [["d"|"y", "text"], ...] (spread evenly over the chase),
##   title, why_fail "text". ("ambush" is ignored: cops always come from off screen.)
## Result: Missions.finish_action(ok, {why, flags: {hp_left}}) then Missions.leave.
const VEHICLES := { # top = top speed px/s, grip = lateral grip, hp, body colour
	"sedan": {"top": 270.0, "grip": 7.5, "hp": 5, "col": "1e1e24", "name": "DeLuca Sedan"},
	"boat": {"top": 250.0, "grip": 6.0, "hp": 7, "col": "6a3b2a", "name": "The Boat"},
	"lowrider": {"top": 255.0, "grip": 8.0, "hp": 5, "col": "7a2a8a", "name": "El Tri Lowrider"},
	"van": {"top": 235.0, "grip": 6.0, "hp": 6, "col": "d8d4c4", "name": "Stingrays Van"},
	"hearse": {"top": 245.0, "grip": 6.5, "hp": 6, "col": "15151a", "name": "The Hearse"},
	"hatchback": {"top": 285.0, "grip": 9.0, "hp": 5, "col": "2a6a9a", "name": "Hatchback"},
}
const CAR := Vector2(34, 18) ## drawn size (length, width); heading 0 = facing +x

var car := CarPhysics.new()
var pu := Pursuit.new()
var hp := 5
var t := 0.0
var done := false
var won := false
var _inv := 0.0
var _result_shown := false
var rng := RandomNumberGenerator.new()
var shake := 0.0
var msg: Label
var pay := 0
var cfg := {}
var story := false
var length := DURATION
var start_stars := 3
var car_col := Color("1e1e24")
var gang := false
var rival_col := Color("5a1f6a")
var lines: Array = []
var line_i := 0
var line_text := ""
var line_t := 0.0
var marks: Array = [] ## skid marks [{pos, age}]
var sparks: Array = [] ## [{pos, vel, age}]
var last_hurt := "" ## what hurt you last: wall, ram, pit, block (for the difficulty bots)
var why := "" ## how it ended: "wrecked", "busted", "time", "lost"
var banner := ""
var banner_t := 0.0
var _started := false
var _screech := 0.0
var cam: Camera2D


static func is_road(p: Vector2i) -> bool:
	if p.x < 0 or p.y < 0 or p.x >= SIZE or p.y >= SIZE:
		return false
	return p.x % BLOCK < 2 or p.y % BLOCK < 2


func _init() -> void:
	car.is_road = Chase.is_road
	pu.is_road = Chase.is_road
	car.pos = Vector2(9.0 * TS, 9.0 * TS) # centre of an intersection
	car.heading = 0.0


func _ready() -> void:
	rng.randomize()
	pay = int(Game.facts.get("chase_pay", 0))
	var from_runner := cfg.is_empty()
	if from_runner:
		cfg = FightCfg.read()
	if FightCfg.auto_win(get_tree(), from_runner and not cfg.is_empty(), cfg):
		set_process(false)
		set_process_unhandled_input(false)
		return
	story = not cfg.is_empty()
	setup(cfg)
	var cl := CanvasLayer.new()
	add_child(cl)
	msg = Label.new()
	msg.position = Vector2(20, 14)
	msg.add_theme_font_size_override("font_size", 18)
	cl.add_child(msg)
	if story:
		Coach.banner(cl, "chase", Vector2(20, H - 40))
	cam = Camera2D.new()
	cam.position = car.pos
	add_child(cam)
	Audio.chase_start()
	get_tree().create_timer(0.4).timeout.connect(Audio.engine_start)


## Apply a cfg (also used by tests, no scene needed).
func setup(c: Dictionary) -> void:
	cfg = c
	story = not c.is_empty()
	var v: Dictionary = VEHICLES.get(str(c.get("vehicle", "sedan")), VEHICLES.sedan)
	length = float(c.get("length", DURATION))
	hp = int(c.get("hp", v.hp))
	car.max_speed = float(v.top)
	car.lateral_grip = float(v.grip)
	car_col = Color(str(v.col))
	lines = c.get("lines", [])
	var rivals := int(c.get("rivals", 0))
	gang = rivals > 0
	if c.has("rival_col"):
		rival_col = Color(str(c.rival_col))
	start_stars = clampi(2 + int(c.get("cops", 0)) / 2 + (1 if gang else 0), 1, 5) if story else 3
	if story:
		pay = 0
	pu.rng.seed = rng.randi()
	pu._spawn_t = GRACE # nothing spawns during the grace period


func _process(delta: float) -> void:
	var d := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): d.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): d.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): d.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): d.y += 1
	step(delta, d, Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_SPACE))
	if cam != null:
		cam.position = car.pos
	if done and not _result_shown:
		_result_shown = true
		_finish()
	queue_redraw()


## One tick. d.y < 0 = gas, d.y > 0 = brake / reverse, d.x = steering, drift = handbrake.
func step(delta: float, d: Vector2, drift := false) -> void:
	if done:
		return
	_tick_fx(delta, drift)
	t += delta
	_inv = maxf(0.0, _inv - delta)
	shake = maxf(0.0, shake - delta * 2.0)
	banner_t -= delta
	car.throttle = 1.0 if d.y < 0.0 else 0.0
	car.braking = 1.0 if d.y > 0.0 else 0.0
	car.steer_input = d.x
	car.handbrake = drift
	car.step(delta)
	if car.last_impact > 220.0:
		_hurt("wall")
	var wanted := start_stars if not _started else pu.stars
	_started = true
	pu.update(delta, car, wanted)
	for h in pu.hits:
		_hurt(str(h.kind) if h.kind != "patrol" else "ram", true)
		car.velocity_world = car.velocity_world.limit_length(car.max_speed * 1.2)
	for e in pu.events:
		match str(e):
			"block_up": _say("Roadblock ahead!")
			"block_smashed": _say("Smashed through!")
			"star_down": _say("They are losing you...")
			"lost": _say("You lost them.")
			"hit_pit": Audio.play_sfx("fender_crash", 0.0, -6.0)
	if hp <= 0:
		_end(false, "wrecked")
	elif pu.busted:
		_end(false, "busted")
	elif t >= GRACE and pu.stars <= 0 and pu.phase == "idle":
		_end(true, "lost")
	elif t >= length:
		_end(true, "time")
	_tick_lines(delta)


func _end(w: bool, how: String) -> void:
	done = true
	won = w
	why = how


func _say(s: String) -> void:
	banner = s
	banner_t = 2.0


## Passenger / driver lines, spread evenly over the chase: each shows for a few seconds under the HUD.
func _tick_lines(delta: float) -> void:
	line_t -= delta
	if line_t <= 0.0:
		line_text = ""
	if line_i < lines.size() and t >= length * float(line_i + 1) / float(lines.size() + 1):
		var l = lines[line_i]
		line_i += 1
		line_text = ("%s: %s" % [("Driver" if str(l[0]) == "d" else "You"), str(l[1])]) if l is Array and l.size() >= 2 else str(l)
		line_t = 3.5


func _tick_fx(delta: float, drift: bool) -> void:
	_screech -= delta
	if (drift or car.is_drifting) and car.speed > 90.0:
		if _screech <= 0.0:
			_screech = 0.5
			Audio.play_sfx("tire_screech", 0.0, -10.0)
		for s in [-1.0, 1.0]:
			_mark(car.pos + Vector2(-13.0, 6.0 * s).rotated(car.heading))
	for m in marks:
		m.age += delta
	marks = marks.filter(func(m: Dictionary) -> bool: return m.age < 3.0)
	for sp in sparks:
		sp.age += delta
		sp.pos += sp.vel * delta
	sparks = sparks.filter(func(sp: Dictionary) -> bool: return sp.age < 0.4)


func _mark(at: Vector2) -> void:
	marks.append({"pos": at, "age": 0.0})
	while marks.size() > 160:
		marks.pop_front()


func _spark(n: int) -> void:
	for i in n:
		sparks.append({"pos": car.pos, "vel": Vector2(rng.randf_range(-160, 160), rng.randf_range(-160, 60)), "age": 0.0})


## One point of damage, then 0.9 s of invulnerability so a pile-up cannot drain the car in an instant.
func _hurt(why_: String, _from_cop := false) -> void:
	if _inv > 0.0:
		return
	last_hurt = why_
	_inv = 0.9
	shake = 1.0
	_spark(10)
	hp -= 1
	Audio.hit()
	Audio.play_sfx("fender_crash", 0.0, -6.0)


func _finish() -> void:
	Audio.chase_end()
	if story:
		msg.text = "You lost them." if won else ("Busted. They drag you out of the car." if why == "busted" else str(cfg.get("why_fail", "The car's wrecked and the cops are on you.")))
		msg.text += "\n\n(click or press a key)"
		await get_tree().create_timer(0.6).timeout
		await _any_input()
		if not FightCfg.finish(get_tree(), won, "" if won else str(cfg.get("why_fail", "The car gave out.")), {"hp_left": hp}):
			get_tree().change_scene_to_file("res://scenes/city.tscn")
		return
	var cut := 0
	if won:
		msg.text = "You lost them! Clean getaway."
	else:
		cut = int(Game.facts.get("chase_pay", 0)) / 5 # the cops get the car; the Don takes a cut of the cut
		if cut > 0:
			Game._gain(-cut, 0, "Wrecked the getaway car")
		msg.text = "The car's wrecked and the cops are on you. -$%s" % Retro.fmt(int(cut))
	msg.text += "\n\n(click or press a key)"
	await get_tree().create_timer(0.6).timeout
	var ev: InputEvent = await _any_input()
	get_tree().change_scene_to_file("res://scenes/city.tscn")


var _pressed := false
func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_pressed() and not ev.is_echo() and (ev is InputEventKey or ev is InputEventMouseButton):
		_pressed = true


func _any_input() -> InputEvent:
	_pressed = false
	while not _pressed:
		await get_tree().process_frame
	return null


func _car_rect(pos: Vector2, heading: float, col: Color) -> void:
	draw_set_transform(pos, heading)
	draw_rect(Rect2(-CAR / 2.0, CAR), col)
	draw_rect(Rect2(Vector2(-3, -6), Vector2(10, 12)), Color("5a6a7a"))
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var vp := get_viewport_rect().size if is_inside_tree() else Vector2(W, H)
	var c := car.pos
	var x0 := int(floor((c.x - vp.x / 2.0) / TS)) - 1
	var x1 := int(floor((c.x + vp.x / 2.0) / TS)) + 1
	var y0 := int(floor((c.y - vp.y / 2.0) / TS)) - 1
	var y1 := int(floor((c.y + vp.y / 2.0) / TS)) + 1
	draw_rect(Rect2(c - vp, vp * 2.0), Color("14181c"))
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			var r := Rect2(tx * TS, ty * TS, TS, TS)
			if Chase.is_road(Vector2i(tx, ty)):
				draw_rect(r, Color("3a3d44"))
				if tx % BLOCK == 0 and ty % BLOCK >= 2 and ty % 2 == 0: # centre line of vertical roads
					draw_rect(Rect2(r.end.x - 2, r.position.y + 8, 4, 32), Color("c9c27a"))
				if ty % BLOCK == 0 and tx % BLOCK >= 2 and tx % 2 == 0:
					draw_rect(Rect2(r.position.x + 8, r.end.y - 2, 32, 4), Color("c9c27a"))
			elif tx >= 0 and ty >= 0 and tx < SIZE and ty < SIZE:
				draw_rect(r, Color("2c3a2b") if (tx + ty) % 5 else Color("353f34")) # lots
				if (tx % BLOCK == 4 and ty % BLOCK == 4):
					draw_rect(r.grow(-6), Color("4a4e57")) # a building
	for m in marks:
		draw_rect(Rect2(m.pos - Vector2(2, 2), Vector2(4, 4)), Color(0.05, 0.05, 0.06, 0.5 * (1.0 - m.age / 3.0)))
	for b in pu.blocks:
		for p in b.cars:
			_car_rect(p, (b.across as Vector2).angle() + PI / 2.0, Color("f0f0f0"))
			draw_circle(p, 3.0, Color("2a5bd7") if int(t * 8.0) % 2 == 0 else Color("d72a2a"))
	for cp in pu.cops:
		var cc: CarPhysics = cp.car
		var col := rival_col if (gang and cp.kind == "pit") else Color("f0f0f0")
		if cp.kind == "suv":
			col = Color("22252b")
		if float(cp.wind) > 0.0:
			draw_circle(cc.pos, 24.0, Color(1, 0.6, 0.1, 0.35))
		_car_rect(cc.pos, cc.heading, col)
		if not (gang and cp.kind == "pit"):
			draw_circle(cc.pos, 3.5, Color("2a5bd7") if int(t * 8.0) % 2 == 0 else Color("d72a2a"))
		if float(cp.stun) > 0.0:
			draw_circle(cc.pos + Vector2(0, -10), 4.0, Color(0.5, 0.5, 0.5, 0.6)) # smoking
	var o := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 4.0 * shake
	var blink: bool = _inv > 0.0 and int(t * 20.0) % 2 == 0
	if not blink:
		_car_rect(car.pos + o, car.heading, car_col)
	for sp in sparks:
		draw_rect(Rect2(sp.pos - Vector2(1, 1), Vector2(3, 3)), Color("ffd060"))
	if msg != null and not done:
		var ttl := str(cfg.get("title", "GETAWAY")) if story else "GETAWAY"
		var stars_s := "*".repeat(pu.stars) if pu.stars > 0 else "-"
		var wait := " (cops in %ds)" % int(ceil(GRACE - t)) if t < GRACE else ""
		msg.text = "%s   car %s   wanted %s   %ds%s" % [ttl, "|".repeat(maxi(hp, 0)), stars_s, int(ceil(length - t)), wait]
		if banner_t > 0.0:
			msg.text += "\n" + banner
		if line_text != "":
			msg.text += "\n" + line_text
