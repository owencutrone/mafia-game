class_name DriveHud
extends Control
## Bottom-left driving readout: speedometer (mph) and the wanted meter for the cop pursuit.
## city.gd calls update_from() each frame. Hidden on foot with no cops around.

const MAX_MPH := 120.0
const PX_TO_MPH := 0.4 # a 300 px/s car reads 120 mph

var speed_px := 0.0
var driving := false
var stars := 0
var phase := "idle"
var lose_frac := 0.0 ## 0..1 of the way to dropping a star while hiding
var car_damage := 0.0 ## 0..100, from Cars.damage
var injury := 0.0 ## 0..100, from Crash.injury
var _t := 0.0
var cover_tags: Array = [] ## from Cover.hud_tags: DISGUISED, FAKE PLATES, CAR KNOWN, NAMED, SAFEHOUSE


func _init() -> void:
	custom_minimum_size = Vector2(150, 116)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func update_from(car: CarPhysics, in_car: bool, pu: Pursuit) -> void:
	speed_px = absf(car.speed)
	driving = in_car
	stars = pu.stars if pu != null else 0
	phase = pu.phase if pu != null else "idle"
	lose_frac = clampf(pu.lose_t / Pursuit.LOSE_TIME, 0.0, 1.0) if pu != null else 0.0
	if driving and Game.vehicle != "":
		car_damage = Cars.damage(Game, Game.vehicle)
	injury = Crash.injury(Game)
	cover_tags = Cover.hud_tags(Game) if Game.facts.has("biz") else []
	visible = driving or stars > 0 or not cover_tags.is_empty()
	if visible:
		queue_redraw()


func mph() -> int:
	return int(round(minf(speed_px * PX_TO_MPH, 999.0)))


func _process(delta: float) -> void:
	_t += delta


func _draw() -> void:
	draw_style_box(Retro.box(Retro.BG, Retro.EDGE, 6, 4), Rect2(Vector2.ZERO, size))
	var f := ThemeDB.fallback_font
	var c := Vector2(48, 58)
	var frac := clampf(mph() / MAX_MPH, 0.0, 1.0)
	draw_arc(c, 32, deg_to_rad(135), deg_to_rad(405), 40, Color(1, 1, 1, 0.15), 5.0)
	if frac > 0.0:
		draw_arc(c, 32, deg_to_rad(135), deg_to_rad(135 + 270 * frac), 40, Retro.HOT.lerp(Color("e9c46a"), 1.0 - frac), 5.0)
	var txt := str(mph())
	draw_string(f, c + Vector2(-20, 4), txt, HORIZONTAL_ALIGNMENT_CENTER, 40, 20, Color.WHITE)
	draw_string(f, c + Vector2(-20, 20), "MPH", HORIZONTAL_ALIGNMENT_CENTER, 40, 10, Retro.EDGE)
	# condition in words and numbers (never color alone)
	if driving:
		var st := Crash.state(car_damage)
		var dcol := Color.WHITE if st == "clean" else (Color("ffd23f") if st == "dented" else Color("ff6b57"))
		draw_string(f, Vector2(10, 100), "CAR %d%% %s" % [int(car_damage), st.to_upper()], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, dcol)
	if injury >= 1.0:
		draw_string(f, Vector2(10, 111), "HURT %d%%" % int(injury), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ff6b57") if injury >= 40.0 else Color("ffd23f"))
	# wanted stars
	var on_col := Color("d62828")
	var blink := stars > 0 and (phase == "search" and fmod(_t, 0.8) < 0.4 or phase == "chase" and fmod(_t, 0.5) < 0.25)
	draw_string(f, Vector2(88, 24), "WANTED", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Retro.EDGE)
	for i in 5:
		var sp := Vector2(94 + (i % 3) * 18, 44 + (i / 3) * 20)
		var lit := i < stars
		var col := on_col if lit else Color(1, 1, 1, 0.18)
		if lit and blink and i == stars - 1:
			col = Color("ffd23f")
		_star(sp, 8.0, col)
	if stars > 0: # words and a count too, so the meter never relies on red versus grey alone
		var word := "SEARCHING" if phase == "search" else ("BUSTED" if phase == "busted" else "CHASE")
		draw_string(f, Vector2(88, 78), "%d/5 %s" % [stars, word], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
	for i in mini(cover_tags.size(), 2): # cover status in words (red = bad news, blue = helping you)
		var bad: bool = cover_tags[i] in ["NAMED", "CAR KNOWN"]
		draw_string(f, Vector2(92, 99 + i * 9), cover_tags[i], HORIZONTAL_ALIGNMENT_LEFT, 56, 8, Color("ff6b57") if bad else Color("4aa3ff"))
	if stars > 0 and phase == "search":
		draw_rect(Rect2(88, 87, 52, 4), Color(1, 1, 1, 0.15))
		draw_rect(Rect2(88, 87, 52 * lose_frac, 4), Color("4aa3ff"))


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)
