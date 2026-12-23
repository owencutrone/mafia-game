class_name Chase
extends Node2D
## Getaway chase (after a heist that tripped the alarm): top-down, the road scrolls up. WASD steers, Shift is a handbrake drift.
## Survive DURATION seconds: cop cars charge (red warning), roadblocks have one gap. 5 car HP. Ends back in the city.
## Pure rules live in step(); drawing and input are thin so tests can drive step() headless.

const W := 640.0
const H := 720.0
const ROAD := Rect2(120, 0, 400, 720) # four lanes
const DURATION := 40.0
const PERRO := true
## Santo Perro story chase. `cfg` comes from the mission step (FightCfg.read()), or a test sets it before add_child. All keys optional:
##   length seconds (default 40), vehicle "sedan" (default) | "boat" | "lowrider" | "van" | "hatchback", hp, cops (most at once, default 2 + a bit over time),
##   lines [["d"|"y", "text"], ...] (the driver / you, spread evenly over the chase; "ride" sets who drives), title, why_fail "text".
## Result: Missions.finish_action(ok, {why, flags: {hp_left}}) then Missions.leave.
const VEHICLES := { # steer = sideways top speed, grip = sideways accel, hp, body colour
	"sedan": {"steer": 260.0, "grip": 900.0, "hp": 5, "col": "1e1e24", "name": "DeLuca Sedan"},
	"boat": {"steer": 215.0, "grip": 650.0, "hp": 7, "col": "6a3b2a", "name": "The Boat"},
	"lowrider": {"steer": 250.0, "grip": 1000.0, "hp": 5, "col": "7a2a8a", "name": "El Tri Lowrider"},
	"van": {"steer": 205.0, "grip": 620.0, "hp": 6, "col": "d8d4c4", "name": "Stingrays Van"},
	"hearse": {"steer": 225.0, "grip": 800.0, "hp": 6, "col": "15151a", "name": "The Hearse"},
	"hatchback": {"steer": 300.0, "grip": 1150.0, "hp": 4, "col": "2a6a9a", "name": "Hatchback"},
}
const CAR := Vector2(22, 38)

var car := Vector2(320, 600)
var vel := Vector2.ZERO
var hp := 5
var t := 0.0
var scroll := 0.0
var cops: Array = [] # [{pos, vel}]
var blocks: Array = [] # [{y, gap_x}] y in screen space, scrolls down
var done := false
var won := false
var _spawn := 2.0
var _block_t := 6.0
var _inv := 0.0
var _result_shown := false
var rng := RandomNumberGenerator.new()
var shake := 0.0
var msg: Label
var pay := 0
var cfg := {}
var story := false
var length := DURATION
var steer := 260.0
var grip := 900.0
var max_cops := 0
var car_col := Color("1e1e24")
var lines: Array = []
var line_i := 0
var line_text := ""
var line_t := 0.0
var marks: Array = [] # tire marks left by the handbrake and by collisions: [{pos, age}] scrolling down with the road
var sparks: Array = [] # [{pos, vel, age}]
var tilt := 0.0 # the car's body slews with its sideways speed; the handbrake exaggerates it
var _freeze := 0.0 # hit-stop: a short freeze on a big crash
var _screech := 0.0
var _spawned := 0
var rivals := 0 # cfg "rivals": gang cars (dark, no siren) that join from t = 3 s. They PIT like cops, but come from ahead when cfg "ambush" is true
var ambush := false
var rival_col := Color("5a1f6a")
var _rival_t := 3.0
var _rival_waves := 0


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
	if story:
		var v: Dictionary = VEHICLES.get(str(cfg.get("vehicle", "sedan")), VEHICLES.sedan)
		length = float(cfg.get("length", DURATION))
		steer = float(v.steer)
		grip = float(v.grip)
		hp = int(cfg.get("hp", v.hp))
		max_cops = int(cfg.get("cops", 0))
		rivals = int(cfg.get("rivals", 0))
		ambush = bool(cfg.get("ambush", false))
		if cfg.has("rival_col"):
			rival_col = Color(str(cfg.rival_col))
		car_col = Color(str(v.col))
		lines = cfg.get("lines", [])
		pay = 0
	var cl := CanvasLayer.new()
	add_child(cl)
	msg = Label.new()
	msg.position = Vector2(20, 14)
	msg.add_theme_font_size_override("font_size", 18)
	cl.add_child(msg)
	if story:
		Coach.banner(cl, "chase", Vector2(20, H - 40))
	var cam := Camera2D.new()
	cam.position = Vector2(W / 2.0, H / 2.0)
	add_child(cam)
	Audio.chase_start()
	get_tree().create_timer(0.4).timeout.connect(Audio.engine_start)


func _process(delta: float) -> void:
	var d := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): d.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): d.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): d.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): d.y += 1
	step(delta, d, Input.is_physical_key_pressed(KEY_SHIFT))
	if done and not _result_shown:
		_result_shown = true
		_finish()
	queue_redraw()


## One tick. d = steering input, drift = handbrake (quicker sideways, less grip, a little speed lost).
func step(delta: float, d: Vector2, drift := false) -> void:
	if done:
		return
	_tick_fx(delta, drift)
	if _freeze > 0.0:
		_freeze -= delta # hit-stop: the world holds for a beat when you smash into something
		return
	t += delta
	_inv = maxf(0.0, _inv - delta)
	shake = maxf(0.0, shake - delta * 2.0)
	var accel := grip * (1.5 if drift else 1.0)
	vel.x = move_toward(vel.x, d.x * steer, accel * delta) # sideways steering has momentum
	vel.y = move_toward(vel.y, d.y * 150.0, 500.0 * delta)
	car += vel * delta
	car.y = clampf(car.y, 120.0, H - 40.0)
	var speed := 420.0 + 60.0 * (t / length)
	scroll += speed * delta
	if car.x < ROAD.position.x + CAR.x / 2.0 or car.x > ROAD.end.x - CAR.x / 2.0:
		car.x = clampf(car.x, ROAD.position.x + CAR.x / 2.0, ROAD.end.x - CAR.x / 2.0) # curb: scrape, lose speed
		vel.x = 0.0
		_hurt(false, "curb")
	# cops: spawn behind and weave toward you
	_spawn -= delta
	if _spawn <= 0.0 and cops.size() < (max_cops if max_cops > 0 else (2 + int(t / 20.0) if not story else 2)):
		_spawn = rng.randf_range(2.5, 4.0)
		_spawned += 1
		var pit: bool = t > 12.0 and _spawned % 4 == 0 # every third cop after 10 s is a PIT cop: pulls alongside and shoves you
		cops.append({"pos": Vector2(rng.randf_range(ROAD.position.x + 40, ROAD.end.x - 40), H + 60), "vel": Vector2.ZERO, "pit": pit, "side": 0.0})
	for c in cops:
		var to: Vector2 = car - c.pos
		if c.get("peel", false): # falls back off the bottom of the screen
			c.pos.y += 260.0 * delta
			continue
		if c.get("pit", false):
			_pit_cop(c, delta)
			continue
		if float(c.get("lunge", 9.0)) > 0.0: # weaves toward you until he commits; a charge goes straight
			c.vel.x = move_toward(c.vel.x, clampf(to.x, -1, 1) * 150.0, 300.0 * delta)
			c.pos.x += c.vel.x * delta
		c.lunge = float(c.get("lunge", rng.randf_range(3.0, 6.0))) - delta
		if c.lunge <= -1.2: # wound up (the siren flashes red for 1.2 s), now he charges: dodge sideways
			c.pos.y -= 330.0 * delta
			if c.pos.y < car.y - 20.0:
				c.lunge = rng.randf_range(5.0, 8.0)
		elif c.lunge <= 0.0:
			pass # winding up: holds still, aimed at where you are
		else:
			c.pos.y = move_toward(c.pos.y, car.y + 110.0, 90.0 * delta)
		if absf(c.pos.x - car.x) < CAR.x and absf(c.pos.y - car.y) < CAR.y:
			c.pos.y += 130.0 # bounce off
			c.lunge = 5.0
			vel.x += signf(car.x - c.pos.x) * 140.0
			_hurt(true, "lunge")
	cops = cops.filter(func(c): return not (c.get("peel", false) and c.pos.y > H + 80.0))
	_rival_cars(delta)
	# roadblocks come down the road with one gap
	_block_t -= delta
	if _block_t <= 0.0:
		_block_t = rng.randf_range(4.0, 6.0)
		blocks.append({"y": -40.0, "gap": rng.randf_range(ROAD.position.x + 70, ROAD.end.x - 70)})
	for b in blocks:
		b.y += speed * delta
		if absf(b.y - car.y) < 26.0 and absf(b.gap - car.x) > 52.0:
			b.y = H + 100.0 # smashed through, it's gone
			vel = Vector2(0, 0)
			scroll -= 60.0
			_hurt(true, "block")
	blocks = blocks.filter(func(b): return b.y < H + 60.0)
	if hp <= 0:
		done = true
		won = false
	elif t >= length:
		done = true
		won = true
	_tick_lines(delta)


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


## Gang cars: join one at a time (never more than `rivals` alive), dark body, no siren. An ambush drops them in from ahead.
func _rival_cars(delta: float) -> void:
	if rivals <= 0:
		return
	var alive := 0
	for c in cops:
		if c.get("rival", false):
			alive += 1
	_rival_t -= delta
	if _rival_t <= 0.0 and alive < rivals and _rival_waves < rivals * 2 - 1: # a gang car gets a second go only if you shook the first; shoves are capped so it is a scare, not a wall
		_rival_waves += 1
		_rival_t = rng.randf_range(4.0, 6.0)
		var y: float = -60.0 if ambush else H + 60.0
		cops.append({"pos": Vector2(rng.randf_range(ROAD.position.x + 40, ROAD.end.x - 40), y), "vel": Vector2.ZERO, "pit": true, "side": 0.0, "rival": true})


## PIT cop: races up beside you (one lane over), then swerves into your flank and falls back.
func _pit_cop(c: Dictionary, delta: float) -> void:
	if c.side == 0.0:
		c.side = 1.0 if car.x < (ROAD.position.x + ROAD.end.x) / 2.0 else -1.0 # comes from the open side
	var winding: bool = float(c.get("shove", 0.0)) > 0.0
	var want_x: float = car.x + c.side * (CAR.x * 0.9 if winding else CAR.x * 2.6)
	c.pos.x = clampf(move_toward(c.pos.x, want_x, (115.0 if winding else 170.0) * delta), ROAD.position.x + CAR.x, ROAD.end.x - CAR.x)
	c.pos.y = move_toward(c.pos.y, car.y + (6.0 if winding else 10.0), 240.0 * delta)
	if absf(c.pos.y - car.y) < 18.0 and absf(c.pos.x - car.x) < CAR.x * 3.0 and not winding and float(c.get("cool", 0.0)) <= 0.0:
		c.shove = 1.0 # swerve in (slow enough that steering away in time works)
	c.cool = float(c.get("cool", 0.0)) - delta
	if winding:
		c.shove -= delta
		if absf(c.pos.x - car.x) < CAR.x:
			vel.x += -c.side * 320.0 # the shove
			_hurt(true, "rival" if c.get("rival", false) else "pit")
			c.shove = 0.0
			c.cool = 8.0
			c.pos.y += 80.0
			c.shoves = int(c.get("shoves", 0)) + 1 # a PIT cop gives up after two good shoves: nobody can outrun one, so they are a tax, not a wall
			if c.shoves >= 1:
				c.peel = true
		elif c.shove <= 0.0:
			c.shove = 0.0
			c.cool = 3.0


func _tick_fx(delta: float, drift: bool) -> void:
	tilt = move_toward(tilt, clampf(vel.x / steer, -1.0, 1.0) * (0.5 if drift else 0.22), 3.0 * delta)
	_screech -= delta
	if drift and absf(vel.x) > 120.0:
		if _screech <= 0.0:
			_screech = 0.5
			Audio.play_sfx("tire_screech", 0.0, -10.0)
		_mark(car + Vector2(-CAR.x * 0.3, CAR.y * 0.4))
		_mark(car + Vector2(CAR.x * 0.3, CAR.y * 0.4))
	for m in marks:
		m.age += delta
		m.pos.y += (420.0 + 60.0 * (t / length)) * delta
	marks = marks.filter(func(m: Dictionary) -> bool: return m.age < 3.0 and m.pos.y < H + 20.0)
	for sp in sparks:
		sp.age += delta
		sp.pos += sp.vel * delta
	sparks = sparks.filter(func(sp: Dictionary) -> bool: return sp.age < 0.4)


func _mark(at: Vector2) -> void:
	marks.append({"pos": at, "age": 0.0})
	while marks.size() > 120:
		marks.pop_front()


func _spark(n: int) -> void:
	for i in n:
		sparks.append({"pos": car, "vel": Vector2(rng.randf_range(-160, 160), rng.randf_range(-160, 60)), "age": 0.0})


var last_hurt := "" ## what hurt you last: curb, block, lunge, pit (for the difficulty bots)


func _hurt(big: bool, why := "") -> void:
	if _inv <= 0.0:
		last_hurt = why
	if _inv > 0.0:
		return
	_inv = 0.8 if big else 0.4
	shake = 1.0 if big else 0.4
	_spark(10 if big else 3)
	if big:
		hp -= 1
		_freeze = 0.06
		Audio.hit()
		Audio.play_sfx("fender_crash", 0.0, -6.0)
	else:
		Audio.play_sfx("hit_punch", 0.0, -8.0)


func _finish() -> void:
	Audio.chase_end()
	if story:
		msg.text = "You lost them." if won else str(cfg.get("why_fail", "The car's wrecked and the cops are on you."))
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


func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), Color("20262c"))
	draw_rect(ROAD, Color("3a3d44"))
	for i in range(1, 4):
		var x := ROAD.position.x + ROAD.size.x * i / 4.0
		var y := fposmod(scroll, 80.0) - 80.0
		while y < H:
			draw_rect(Rect2(x - 2, y, 4, 40), Color("c9c27a"))
			y += 80.0
	for b in blocks:
		draw_rect(Rect2(ROAD.position.x, b.y - 10, b.gap - 52 - ROAD.position.x, 20), Color("b33a3a"))
		draw_rect(Rect2(b.gap + 52, b.y - 10, ROAD.end.x - b.gap - 52, 20), Color("b33a3a"))
	for m in marks:
		draw_rect(Rect2(m.pos - Vector2(2, 3), Vector2(4, 6)), Color(0.05, 0.05, 0.06, 0.5 * (1.0 - m.age / 3.0)))
	for c in cops:
		if c.get("pit", false) and float(c.get("shove", 0.0)) > 0.0:
			draw_rect(Rect2(c.pos - CAR / 2.0 - Vector2(2, 2), CAR + Vector2(4, 4)), Color(1, 0.6, 0.1, 0.5)) # swerving in
		if c.get("rival", false):
			draw_rect(Rect2(c.pos - CAR / 2.0, CAR), rival_col)
			draw_rect(Rect2(c.pos - Vector2(8, 4), Vector2(16, 8)), Color("2a2a34"))
			continue
		draw_rect(Rect2(c.pos - CAR / 2.0, CAR), Color("f0f0f0"))
		draw_rect(Rect2(c.pos - Vector2(8, 4), Vector2(16, 8)), Color("2a5bd7") if int(t * 8.0) % 2 == 0 else Color("d72a2a"))
		if float(c.get("lunge", 9.0)) <= 0.0:
			draw_rect(Rect2(c.pos - CAR / 2.0 - Vector2(3, 3), CAR + Vector2(6, 6)), Color(1, 0.2, 0.2, 0.45)) # warning
	var o := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 5.0 * shake
	var blink: bool = _inv > 0.0 and int(t * 20.0) % 2 == 0
	if not blink:
		draw_set_transform(car + o, tilt)
		draw_rect(Rect2(-CAR / 2.0, CAR), car_col)
		draw_rect(Rect2(Vector2(-8, -10), Vector2(16, 14)), Color("5a6a7a"))
		draw_set_transform(Vector2.ZERO)
	for sp in sparks:
		draw_rect(Rect2(sp.pos - Vector2(1, 1), Vector2(3, 3)), Color("ffd060"))
	if msg != null and not done:
		msg.text = "%s   car %s   %ds" % [str(cfg.get("title", "GETAWAY")) if story else "GETAWAY", "|".repeat(maxi(hp, 0)), int(ceil(length - t))]
		if line_text != "":
			msg.text += "\n" + line_text
