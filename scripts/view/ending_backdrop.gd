class_name EndingBackdrop
extends Control
## Pixel backdrops for the five endings (Endgame.PATHS ids): top_family, kingpin, retire, escape,
## taken_down. Drawn in code like the rest of the game, Retro 70s palette, gently animated.
## Use: var bd := EndingBackdrop.new(); bd.kind = "retire"; bd.custom_minimum_size = Vector2(720, 260)

var kind := "top_family"
var _t := 0.0
const PX := 4.0


func _init() -> void:
	clip_contents = true


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := size
	if s.x < 10.0:
		s = custom_minimum_size
	draw_rect(Rect2(Vector2.ZERO, s), Color.BLACK)
	match kind:
		"top_family": _skyline(s, true)
		"kingpin": _skyline(s, false)
		"skyline": _tower(s)
		"city_hall": _hall(s)
		"nightlife": _neon(s)
		"retire": _porch(s)
		"escape": _beach(s)
		"taken_down": _prison(s)
		_: _skyline(s, true)
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.95, 0.85, 0.6, 0.5), false, 3.0)


func _bands(s: Vector2, top: Color, bottom: Color, h: float, steps := 14) -> void:
	for i in steps:
		var f := float(i) / (steps - 1)
		draw_rect(Rect2(0, h * float(i) / steps, s.x, h / steps + 1.0), top.lerp(bottom, f))


func _pxc(p: Vector2, rad: float, col: Color) -> void:
	var y := -rad
	while y < rad:
		var cy := y + PX / 2
		var hw := sqrt(maxf(rad * rad - cy * cy, 0.0))
		var x0 := snappedf(p.x - hw, PX)
		var x1 := snappedf(p.x + hw, PX)
		if x1 > x0:
			draw_rect(Rect2(x0, snappedf(p.y + y, PX), x1 - x0, PX), col)
		y += PX


func _person(p: Vector2, col: Color, hat := true) -> void:
	draw_rect(Rect2(p + Vector2(-5, -22), Vector2(10, 22)), col)
	_pxc(p + Vector2(0, -27), 5, col)
	if hat:
		draw_rect(Rect2(p + Vector2(-8, -31), Vector2(16, 3)), col)
		draw_rect(Rect2(p + Vector2(-5, -37), Vector2(10, 7)), col)


## Sunrise over the city (the top of the family), or the same skyline at night, all in gold (kingpin).
func _skyline(s: Vector2, dawn: bool) -> void:
	var hz := s.y * 0.68
	if dawn:
		_bands(s, Color("3b2a5a"), Color("f4a261"), hz)
	else:
		_bands(s, Color("0b0d25"), Color("3a2a55"), hz)
		_pxc(Vector2(s.x * 0.2, s.y * 0.2), 18, Color("f4ead5"))
		_pxc(Vector2(s.x * 0.2 + 6, s.y * 0.2 - 3), 15, Color("1a1d3a"))
		for i in 40:
			draw_rect(Rect2(fposmod(i * 97.0, s.x), fposmod(i * 41.0, hz * 0.7), 3, 3), Color(1, 1, 1, 0.5 + 0.4 * sin(_t * 2.0 + i)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for layer in 2: # far and near rows of towers
		if layer == 1 and dawn: # the sun comes up behind the near towers, in front of the far ones
			var sun_y := hz - 80.0 - 30.0 * minf(_t * 0.1, 1.0)
			_pxc(Vector2(s.x * 0.5, sun_y), 44, Color("ffd68a"))
			_pxc(Vector2(s.x * 0.5, sun_y), 34, Color("fff0b8"))
		var col := Color("5a3a6a") if layer == 0 else Color("1d1428")
		if not dawn:
			col = Color("1a1633") if layer == 0 else Color("0a0816")
		var x := -10.0
		while x < s.x:
			var w := rng.randf_range(24, 54)
			var h := rng.randf_range(40, 120) * (0.7 if layer == 0 else 1.0) + (20.0 if layer == 1 else 0.0)
			var top := hz - h + (0.0 if layer == 1 else 14.0)
			draw_rect(Rect2(x, top, w, s.y - top), col)
			if layer == 1:
				for wy in range(int(top) + 8, int(hz) - 4, 12):
					for wx in range(int(x) + 5, int(x + w) - 6, 10):
						if rng.randf() < 0.45:
							var gold := Color("ffd24a") if not dawn else Color("ffcf8a")
							draw_rect(Rect2(wx, wy, 5, 6), gold)
			x += w + rng.randf_range(0, 6)
	if dawn:
		draw_rect(Rect2(0, hz, s.x, s.y - hz), Color("1d1428"))
		draw_rect(Rect2(0, hz, s.x, 5), Color("f4a261", 0.5))
		var ledge := Rect2(s.x * 0.28, hz + 6, s.x * 0.44, 10)
		draw_rect(ledge, Color("3b2417"))
		_person(Vector2(s.x * 0.4, hz + 6), Color("0c0814")) # the boss, looking at it all
	else:
		draw_rect(Rect2(0, hz, s.x, s.y - hz), Color("0a0816"))
		for i in 7: # gold light beams from the rooftops
			var bx := s.x * (0.1 + 0.13 * i)
			draw_colored_polygon(PackedVector2Array([Vector2(bx, hz), Vector2(bx - 14, 0), Vector2(bx + 14, 0)]), Color(1, 0.83, 0.3, 0.07))
		_person(Vector2(s.x * 0.5, hz + 14), Color("000000"))


## A quiet porch at dusk: boards, rail, a rocking chair with a mug, tomatoes, a lake and fireflies.
func _porch(s: Vector2) -> void:
	var hz := s.y * 0.5
	_bands(s, Color("5a4a7a"), Color("f4a261"), hz)
	_pxc(Vector2(s.x * 0.72, hz - 6), 22, Color("ffd68a"))
	draw_rect(Rect2(0, hz, s.x, s.y * 0.2), Color("2f5d6b")) # the lake
	for i in 9:
		draw_rect(Rect2(s.x * 0.6 + sin(_t + i) * 6.0, hz + 4 + i * 5, 40 - i * 3, 2), Color("ffd68a", 0.5 - i * 0.04))
	draw_rect(Rect2(0, hz + s.y * 0.2, s.x, s.y * 0.1), Color("3f6b2a")) # far shore lawn
	var fy := s.y * 0.72
	draw_rect(Rect2(0, fy, s.x, s.y - fy), Color("a0522d")) # porch boards
	for i in range(0, int(s.x), 40):
		draw_rect(Rect2(i, fy, 2, s.y - fy), Color("7a3a1a"))
	for i in range(0, int(s.y - fy), 22):
		draw_rect(Rect2(0, fy + i, s.x, 2), Color("7a3a1a"))
	for i in range(0, int(s.x), 56): # railing posts and rail
		draw_rect(Rect2(i, fy - 48, 8, 50), Color("e8dcc0"))
	draw_rect(Rect2(0, fy - 48, s.x, 6), Color("e8dcc0"))
	draw_rect(Rect2(0, fy - 20, s.x, 4), Color("cfc3a8"))
	# rocking chair
	var c := Vector2(s.x * 0.42, fy + 30)
	var rock := sin(_t * 1.2) * 3.0
	draw_rect(Rect2(c + Vector2(-18 + rock, -52), Vector2(6, 52)), Color("5a3a22"))
	draw_rect(Rect2(c + Vector2(-18 + rock, -22), Vector2(40, 7)), Color("6a4528"))
	draw_rect(Rect2(c + Vector2(-20, -3), Vector2(46 + rock * 2, 4)), Color("3b2417"))
	draw_rect(Rect2(c + Vector2(6 + rock, -34), Vector2(10, 12)), Color("e76f51")) # a mug on the arm, steaming
	for k in 3:
		draw_rect(Rect2(c + Vector2(9 + rock + sin(_t * 2.0 + k) * 2.0, -46 - k * 6), Vector2(2, 4)), Color(1, 1, 1, 0.5 - k * 0.12))
	# tomato plants in pots
	for i in 3:
		var p := Vector2(s.x * (0.7 + i * 0.09), fy + 34)
		draw_rect(Rect2(p + Vector2(-9, -12), Vector2(18, 14)), Color("b5651d"))
		draw_rect(Rect2(p + Vector2(-8, -34), Vector2(16, 22)), Color("3f6b2a"))
		for k in 3:
			_pxc(p + Vector2(-5 + k * 5, -26 + (k % 2) * 7), 3, Color("e0412a"))
	# lantern and fireflies
	var lp := Vector2(s.x * 0.12, fy - 80)
	draw_line(Vector2(lp.x, 0), lp, Color("3b2417"), 2)
	draw_rect(Rect2(lp + Vector2(-6, 0), Vector2(12, 16)), Color("ffd24a"))
	_pxc(lp + Vector2(0, 8), 30, Color(1, 0.85, 0.4, 0.12))
	for i in 12:
		var f := Vector2(fposmod(i * 83.0 + sin(_t * 0.5 + i) * 20.0, s.x), fy - 120 + fposmod(i * 37.0, 110.0) + cos(_t * 0.7 + i) * 8.0)
		var a := 0.5 + 0.5 * sin(_t * 3.0 + i * 2.0)
		draw_rect(Rect2(f, Vector2(3, 3)), Color(1, 0.95, 0.5, a))


## A beach: bright sky, sea with moving foam, a palm, a suitcase and footprints, a plane far up.
func _beach(s: Vector2) -> void:
	var hz := s.y * 0.45
	_bands(s, Color("5fb7e6"), Color("cdeefc"), hz)
	_pxc(Vector2(s.x * 0.8, s.y * 0.14), 22, Color("fff0a0"))
	for i in 3: # clouds
		var cx := fposmod(i * 260.0 + _t * 6.0, s.x + 120.0) - 60.0
		draw_rect(Rect2(cx, 30 + i * 22, 70, 10), Color(1, 1, 1, 0.85))
		draw_rect(Rect2(cx + 14, 24 + i * 22, 40, 10), Color(1, 1, 1, 0.85))
	var px := fposmod(_t * 14.0, s.x + 60.0) - 30.0 # a plane leaving
	draw_rect(Rect2(px, 18, 16, 4), Color("f4ead5"))
	draw_rect(Rect2(px + 5, 12, 4, 14), Color("f4ead5"))
	draw_rect(Rect2(0, hz, s.x, s.y * 0.2), Color("2a9dc4"))
	for k in 5:
		for i in range(0, int(s.x), 60):
			var wx := fposmod(i + k * 23.0 + _t * (8.0 + k), s.x + 40.0) - 20.0
			draw_rect(Rect2(wx, hz + 6 + k * 12, 22 - k * 2, 2), Color(1, 1, 1, 0.55))
	var shore := hz + s.y * 0.2
	draw_rect(Rect2(0, shore, s.x, s.y - shore), Color("f2d49b")) # sand
	draw_rect(Rect2(0, shore - 4 + sin(_t) * 2.0, s.x, 6), Color(1, 1, 1, 0.7)) # foam line
	for i in 8: # footprints walking away
		draw_rect(Rect2(s.x * 0.2 + i * 38, shore + 34 + (i % 2) * 8 - i * 1.5, 6, 4), Color("c9a86a"))
	# palm tree
	var base := Vector2(s.x * 0.8, s.y * 0.96)
	for i in 9:
		draw_rect(Rect2(base + Vector2(sin(i * 0.4) * 6.0 - 5, -i * 16), Vector2(10 - i * 0.3, 17)), Color("8a5a32") if i % 2 == 0 else Color("a8774a"))
	var top := base + Vector2(sin(8 * 0.4) * 6.0, -9 * 16)
	for k in 6:
		var ang := -PI + k * PI / 5.0 + sin(_t * 0.8 + k) * 0.05
		var tip := top + Vector2(cos(ang), sin(ang) * 0.5 + 0.35) * 64.0
		draw_line(top, tip, Color("2f8a3a"), 7)
		draw_line(top, top.lerp(tip, 0.8), Color("4fb04a"), 3)
	_pxc(top + Vector2(0, 4), 5, Color("6a4528"))
	# suitcase and a straw hat on the sand
	draw_rect(Rect2(s.x * 0.5, s.y * 0.82, 30, 20), Color("8a4a32"))
	draw_rect(Rect2(s.x * 0.5, s.y * 0.82, 30, 4), Color("a8664a"))
	draw_rect(Rect2(s.x * 0.5 + 10, s.y * 0.82 - 5, 10, 5), Color("3b2417"))
	draw_rect(Rect2(s.x * 0.5 + 44, s.y * 0.86, 22, 4), Color("e9c46a"))
	draw_rect(Rect2(s.x * 0.5 + 50, s.y * 0.86 - 5, 10, 6), Color("e9c46a"))


## A cell: brick wall, barred window with moonlight, a cot, a bucket, tally marks, a swinging bulb.
func _prison(s: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, s), Color("3a3d46"))
	for y in range(0, int(s.y * 0.72), 18):
		for x in range(-30 + (y / 18 % 2) * 30, int(s.x), 60):
			draw_rect(Rect2(x, y, 58, 16), Color("4a4e58") if (x / 60 + y / 18) % 3 else Color("42464f"))
	var fy := s.y * 0.72
	draw_rect(Rect2(0, fy, s.x, s.y - fy), Color("23252b"))
	var wr := Rect2(s.x * 0.62, s.y * 0.1, 110, 130) # the window
	draw_rect(wr.grow(8), Color("23252b"))
	draw_rect(wr, Color("0e1230"))
	_pxc(wr.position + Vector2(78, 44), 14, Color("f4ead5"))
	for i in 20:
		draw_rect(Rect2(wr.position.x + fposmod(i * 29.0, 110), wr.position.y + fposmod(i * 17.0, 70), 2, 2), Color(1, 1, 1, 0.4 + 0.4 * sin(_t * 2.0 + i)))
	for i in 4:
		draw_rect(Rect2(wr.position.x + 14 + i * 28, wr.position.y - 8, 7, 146), Color("1a1c22"))
	draw_rect(Rect2(wr.position.x - 8, wr.position.y + 60, 126, 6), Color("1a1c22"))
	var lx := wr.position.x - 40 # bars of moonlight on the floor
	for i in 4:
		draw_colored_polygon(PackedVector2Array([Vector2(lx + i * 28 + 20, fy), Vector2(lx + i * 28 + 28, fy), Vector2(lx + i * 28 - 40, s.y), Vector2(lx + i * 28 - 54, s.y)]), Color(0.7, 0.8, 1, 0.12))
	# cot with a blanket
	var cot := Rect2(s.x * 0.08, fy - 34, 190, 24)
	draw_rect(Rect2(cot.position + Vector2(8, 8), cot.size), Color(0, 0, 0, 0.3))
	draw_rect(cot, Color("6a5a48"))
	draw_rect(Rect2(cot.position + Vector2(0, 0), Vector2(150, 24)), Color("5a6a4a"))
	draw_rect(Rect2(cot.position + Vector2(156, 2), Vector2(32, 14)), Color("d8cfae"))
	draw_rect(Rect2(cot.position.x + 6, cot.end.y, 6, 26), Color("2a2c32"))
	draw_rect(Rect2(cot.end.x - 12, cot.end.y, 6, 26), Color("2a2c32"))
	draw_rect(Rect2(s.x * 0.42, fy + 6, 26, 22), Color("6a6e72")) # bucket
	draw_rect(Rect2(s.x * 0.42 - 2, fy + 4, 30, 4), Color("8a8e92"))
	# tally marks on the wall
	for g in 4:
		for k in 4:
			draw_rect(Rect2(s.x * 0.08 + g * 34 + k * 6, s.y * 0.14, 2, 22), Color("d8cfae"))
		draw_line(Vector2(s.x * 0.08 + g * 34 - 2, s.y * 0.14 + 18), Vector2(s.x * 0.08 + g * 34 + 22, s.y * 0.14 + 4), Color("d8cfae"), 2)
	# hanging bulb that sways
	var bx := s.x * 0.36 + sin(_t * 1.1) * 8.0
	draw_line(Vector2(s.x * 0.36, 0), Vector2(bx, s.y * 0.22), Color("1a1c22"), 2)
	_pxc(Vector2(bx, s.y * 0.24), 8, Color("ffe9a0"))
	_pxc(Vector2(bx, s.y * 0.24), 40, Color(1, 0.9, 0.5, 0.07))
	draw_rect(Rect2(0, 0, s.x, s.y), Color(0, 0, 0, 0.18)) # gloom


## Santoro Tower at dusk: one tall lit tower over the old skyline.
func _tower(s: Vector2) -> void:
	var hz := s.y * 0.8
	_bands(s, Color("2a1d4a"), Color("f4a261"), hz)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var x := 0.0
	while x < s.x:
		var w := rng.randf_range(24, 46)
		var h := rng.randf_range(24, 70)
		draw_rect(Rect2(x, hz - h, w, h), Color("3a2a55"))
		x += w + 2
	var tx := s.x * 0.5 - 24.0
	draw_rect(Rect2(tx, hz - s.y * 0.7, 48, s.y * 0.7), Color("120d22"))
	draw_rect(Rect2(tx + 21, hz - s.y * 0.7 - 24, 6, 24), Color("120d22"))
	for wy in range(int(hz - s.y * 0.7) + 8, int(hz) - 6, 10):
		for wx in range(int(tx) + 5, int(tx) + 44, 9):
			if int(wx * 7 + wy * 3) % 5 != 0:
				draw_rect(Rect2(wx, wy, 5, 6), Color("ffd24a"))
	var blink := 0.5 + 0.5 * sin(_t * 3.0)
	draw_rect(Rect2(tx + 21, hz - s.y * 0.7 - 30, 6, 6), Color(1, 0.2, 0.2, blink))
	draw_rect(Rect2(0, hz, s.x, s.y - hz), Color("0a0816"))


## City Hall steps at dusk: columns, a flag, the boss's silhouette on the stairs.
func _hall(s: Vector2) -> void:
	var hz := s.y * 0.7
	_bands(s, Color("3b2a5a"), Color("e9a46a"), hz)
	var bx := s.x * 0.5 - 90.0
	draw_rect(Rect2(bx, hz - 70, 180, 70), Color("d9c9a8"))
	draw_colored_polygon(PackedVector2Array([Vector2(bx - 8, hz - 70), Vector2(bx + 90, hz - 105), Vector2(bx + 188, hz - 70)]), Color("c8b690"))
	for i in 6:
		draw_rect(Rect2(bx + 10 + i * 28, hz - 66, 8, 66), Color("f2e6c8"))
	draw_rect(Rect2(bx + 88, hz - 130, 2, 26), Color("2a2030"))
	draw_rect(Rect2(bx + 90 + sin(_t * 2.0) * 2.0, hz - 130, 16, 10), Color("c0392b"))
	for i in 5:
		draw_rect(Rect2(bx - 10 - i * 4, hz + i * 4, 200 + i * 8, 4), Color("b5a587").darkened(i * 0.05))
	draw_rect(Rect2(0, hz + 20, s.x, s.y), Color("1d1428"))
	_person(Vector2(s.x * 0.5, hz + 20), Color("000000"))


## Three neon club signs over a wet street.
func _neon(s: Vector2) -> void:
	var hz := s.y * 0.75
	_bands(s, Color("0b0d25"), Color("2a1545"), hz)
	var cols := [Color("ff3ea5"), Color("3ee8ff"), Color("ffd24a")]
	for i in 3:
		var cx := s.x * (0.2 + 0.3 * i)
		draw_rect(Rect2(cx - 40, hz - 90, 80, 90), Color("14102a"))
		var a := 0.7 + 0.3 * sin(_t * 4.0 + i * 2.0)
		draw_rect(Rect2(cx - 30, hz - 80, 60, 12), Color(cols[i].r, cols[i].g, cols[i].b, a))
		draw_rect(Rect2(cx - 8, hz - 36, 16, 36), Color(cols[i].r, cols[i].g, cols[i].b, 0.35))
		draw_rect(Rect2(cx - 40, hz + 6, 80, 40), Color(cols[i].r, cols[i].g, cols[i].b, 0.12))
	draw_rect(Rect2(0, hz, s.x, s.y - hz), Color(0.04, 0.03, 0.09, 0.6))
	_person(Vector2(s.x * 0.5, hz + 30), Color("000000"))
