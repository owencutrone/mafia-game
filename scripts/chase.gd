class_name Chase
extends Node2D
## Getaway chase (after a heist that tripped the alarm): top-down, the road scrolls up. WASD steers, Shift is a handbrake drift.
## Survive DURATION seconds: cop cars charge (red warning), roadblocks have one gap. 5 car HP. Ends back in the city.
## Pure rules live in step(); drawing and input are thin so tests can drive step() headless.

const W := 640.0
const H := 720.0
const ROAD := Rect2(120, 0, 400, 720) # four lanes
const DURATION := 40.0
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


func _ready() -> void:
	rng.randomize()
	pay = int(Game.facts.get("chase_pay", 0))
	var cl := CanvasLayer.new()
	add_child(cl)
	msg = Label.new()
	msg.position = Vector2(20, 14)
	msg.add_theme_font_size_override("font_size", 18)
	cl.add_child(msg)
	var cam := Camera2D.new()
	cam.position = Vector2(W / 2.0, H / 2.0)
	add_child(cam)
	Audio.chase_start()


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
	t += delta
	_inv = maxf(0.0, _inv - delta)
	shake = maxf(0.0, shake - delta * 2.0)
	var accel := 900.0 * (1.5 if drift else 1.0)
	vel.x = move_toward(vel.x, d.x * 260.0, accel * delta) # sideways steering has momentum
	vel.y = move_toward(vel.y, d.y * 150.0, 500.0 * delta)
	car += vel * delta
	car.y = clampf(car.y, 120.0, H - 40.0)
	var speed := 420.0 + 60.0 * (t / DURATION)
	scroll += speed * delta
	if car.x < ROAD.position.x + CAR.x / 2.0 or car.x > ROAD.end.x - CAR.x / 2.0:
		car.x = clampf(car.x, ROAD.position.x + CAR.x / 2.0, ROAD.end.x - CAR.x / 2.0) # curb: scrape, lose speed
		vel.x = 0.0
		_hurt(false)
	# cops: spawn behind and weave toward you
	_spawn -= delta
	if _spawn <= 0.0 and cops.size() < 2 + int(t / 20.0):
		_spawn = rng.randf_range(2.5, 4.0)
		cops.append({"pos": Vector2(rng.randf_range(ROAD.position.x + 40, ROAD.end.x - 40), H + 60), "vel": Vector2.ZERO})
	for c in cops:
		var to: Vector2 = car - c.pos
		if float(c.get("lunge", 9.0)) > 0.0: # weaves toward you until he commits; a charge goes straight
			c.vel.x = move_toward(c.vel.x, clampf(to.x, -1, 1) * 150.0, 300.0 * delta)
			c.pos.x += c.vel.x * delta
		c.lunge = float(c.get("lunge", rng.randf_range(3.0, 6.0))) - delta
		if c.lunge <= -1.0: # wound up (the siren flashes red for 1 s), now he charges: dodge sideways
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
			_hurt(true)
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
			_hurt(true)
	blocks = blocks.filter(func(b): return b.y < H + 60.0)
	if hp <= 0:
		done = true
		won = false
	elif t >= DURATION:
		done = true
		won = true


func _hurt(big: bool) -> void:
	if _inv > 0.0:
		return
	_inv = 0.8 if big else 0.4
	shake = 1.0 if big else 0.4
	if big:
		hp -= 1
		Audio.hit()
	else:
		Audio.play_sfx("hit_punch", 0.0, -8.0)


func _finish() -> void:
	Audio.chase_end()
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
	for c in cops:
		draw_rect(Rect2(c.pos - CAR / 2.0, CAR), Color("f0f0f0"))
		draw_rect(Rect2(c.pos - Vector2(8, 4), Vector2(16, 8)), Color("2a5bd7") if int(t * 8.0) % 2 == 0 else Color("d72a2a"))
		if float(c.get("lunge", 9.0)) <= 0.0:
			draw_rect(Rect2(c.pos - CAR / 2.0 - Vector2(3, 3), CAR + Vector2(6, 6)), Color(1, 0.2, 0.2, 0.45)) # warning
	var o := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 5.0 * shake
	var blink: bool = _inv > 0.0 and int(t * 20.0) % 2 == 0
	if not blink:
		draw_rect(Rect2(car - CAR / 2.0 + o, CAR), Color("1e1e24"))
		draw_rect(Rect2(car - Vector2(8, 10) + o, Vector2(16, 14)), Color("5a6a7a"))
	if msg != null and not done:
		msg.text = "GETAWAY   car %s   %ds" % ["|".repeat(maxi(hp, 0)), int(ceil(DURATION - t))]
