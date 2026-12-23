class_name PhoneIcon
extends Control
## Flat glyphs for the phone's app tiles, drawn in code (no image files): one bold ink shape each.

## Every app id must have a glyph below (tests/test_phone_apps.gd checks).
const GLYPHS := ["messages", "contacts", "jobs", "notes", "gangs", "cash", "hustle", "stats", "cars", "homes", "life", "medals", "perks", "services", "heists", "turf"]

var kind := ""
var tile := Color(0, 0, 0, 0) # app tile colour; transparent = just the glyph
var tint := Color(0.2, 0.2, 0.25) # glyph detail colour (the tile colour, darkened)


func _draw() -> void:
	var s := minf(size.x, size.y)
	if tile.a > 0.0:
		tint = tile.darkened(0.45)
		_tile(s)
	var c := size / 2.0
	var ink := Color(1, 1, 1, 0.97)
	var u := s / 100.0 * (0.74 if tile.a > 0.0 else 1.0) # 100-unit box
	var o := c - Vector2(50, 50) * u
	match kind:
		"messages":
			_round(o, 18, 24, 64, 44, 10, ink, u)
			draw_colored_polygon(PackedVector2Array([o + Vector2(32, 66) * u, o + Vector2(32, 82) * u, o + Vector2(50, 66) * u]), ink)
			for i in 3:
				draw_circle(o + Vector2(36 + i * 14, 46) * u, 4 * u, tint)
		"contacts":
			draw_circle(o + Vector2(50, 36) * u, 15 * u, ink)
			draw_colored_polygon(_arc(o + Vector2(50, 84) * u, 30 * u, PI, TAU), ink)
		"jobs":
			_round(o, 16, 38, 68, 42, 6, ink, u)
			draw_rect(Rect2(o + Vector2(36, 24) * u, Vector2(28, 8) * u), ink, false, 5 * u)
			draw_rect(Rect2(o + Vector2(16, 56) * u, Vector2(68, 4) * u), tint)
		"notes":
			_round(o, 24, 16, 52, 68, 5, ink, u)
			for i in 4:
				draw_rect(Rect2(o + Vector2(33, 30 + i * 13) * u, Vector2(34 if i < 3 else 20, 4) * u), tint)
		"gangs": # a fedora
			draw_colored_polygon(_ellipse(o + Vector2(50, 66) * u, 40 * u, 11 * u), ink)
			_round(o, 28, 26, 44, 40, 14, ink, u)
			draw_rect(Rect2(o + Vector2(28, 52) * u, Vector2(44, 8) * u), tint)
		"cash":
			_round(o, 12, 28, 76, 44, 5, ink, u)
			draw_circle(o + Vector2(50, 50) * u, 12 * u, tint)
			draw_circle(o + Vector2(50, 50) * u, 5 * u, ink)
		"hustle": # a bill with a dollar hole
			_round(o, 12, 30, 76, 40, 6, ink, u)
			draw_circle(o + Vector2(50, 50) * u, 11 * u, tint)
			draw_rect(Rect2(o + Vector2(46, 42) * u, Vector2(8, 16) * u), ink)
			draw_rect(Rect2(o + Vector2(20, 22) * u, Vector2(60, 5) * u), ink)
		"stats": # three bars
			for k in 3:
				_round(o, 18 + k * 26, 62 - k * 18, 18, 22 + k * 18, 4, ink, u)
		"medals": # a medal on a ribbon
			draw_colored_polygon(PackedVector2Array([o + Vector2(30, 14) * u, o + Vector2(46, 14) * u, o + Vector2(58, 50) * u, o + Vector2(42, 50) * u]), ink)
			draw_colored_polygon(PackedVector2Array([o + Vector2(70, 14) * u, o + Vector2(54, 14) * u, o + Vector2(42, 50) * u, o + Vector2(58, 50) * u]), ink.darkened(0.2))
			draw_circle(o + Vector2(50, 66) * u, 21 * u, ink)
			draw_circle(o + Vector2(50, 66) * u, 11 * u, tint)
		"perks": # a star
			var star := PackedVector2Array()
			for k in 10:
				var r := (36.0 if k % 2 == 0 else 15.0) * u
				var a := -PI / 2.0 + k * PI / 5.0
				star.append(o + Vector2(50, 54) * u + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(star, ink)
		"cars":
			draw_colored_polygon(PackedVector2Array([o + Vector2(10, 62) * u, o + Vector2(14, 46) * u, o + Vector2(32, 44) * u,
				o + Vector2(40, 30) * u, o + Vector2(66, 30) * u, o + Vector2(78, 46) * u, o + Vector2(92, 50) * u, o + Vector2(92, 62) * u]), ink)
			for x in [30, 72]:
				draw_circle(o + Vector2(x, 66) * u, 11 * u, ink)
				draw_circle(o + Vector2(x, 66) * u, 5 * u, tint)
		"homes":
			draw_colored_polygon(PackedVector2Array([o + Vector2(50, 18) * u, o + Vector2(90, 50) * u, o + Vector2(10, 50) * u]), ink)
			draw_rect(Rect2(o + Vector2(20, 50) * u, Vector2(60, 34) * u), ink)
			draw_rect(Rect2(o + Vector2(43, 62) * u, Vector2(14, 22) * u), tint)
		"life": # a champagne coupe
			draw_colored_polygon(PackedVector2Array([o + Vector2(24, 22) * u, o + Vector2(76, 22) * u, o + Vector2(50, 56) * u]), ink)
			draw_rect(Rect2(o + Vector2(47, 54) * u, Vector2(6, 26) * u), ink)
			draw_rect(Rect2(o + Vector2(30, 78) * u, Vector2(40, 6) * u), ink)
		"services": # a bell on a desk: ring for help
			draw_colored_polygon(_arc(o + Vector2(50, 62) * u, 28 * u, PI, TAU), ink)
			draw_rect(Rect2(o + Vector2(18, 62) * u, Vector2(64, 8) * u), ink)
			draw_circle(o + Vector2(50, 28) * u, 5 * u, ink)
			draw_rect(Rect2(o + Vector2(30, 76) * u, Vector2(40, 7) * u), ink)
		"turf": # a map of four blocks
			for q in 4:
				_round(o, 18 + (q % 2) * 34, 18 + (q / 2) * 34, 30, 30, 5, ink if q != 1 else tint, u)
		"heists": # a money bag
			draw_circle(o + Vector2(50, 62) * u, 28 * u, ink)
			draw_colored_polygon(PackedVector2Array([o + Vector2(38, 24) * u, o + Vector2(62, 24) * u, o + Vector2(56, 40) * u, o + Vector2(44, 40) * u]), ink)
			draw_rect(Rect2(o + Vector2(40, 38) * u, Vector2(20, 5) * u), tint)
			draw_rect(Rect2(o + Vector2(47, 50) * u, Vector2(6, 24) * u), tint)
			draw_rect(Rect2(o + Vector2(40, 56) * u, Vector2(20, 5) * u), tint)


func _round(o: Vector2, x: float, y: float, w: float, h: float, r: float, col: Color, u: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(r * u))
	sb.draw(get_canvas_item(), Rect2(o + Vector2(x, y) * u, Vector2(w, h) * u))


func _arc(c: Vector2, r: float, a0: float, a1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 17:
		var a := lerpf(a0, a1, i / 16.0)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Rounded gradient tile with a soft shadow and a faint top gloss, like a modern app icon.
func _tile(s: float) -> void:
	var r := s * 0.26
	var pts := PackedVector2Array()
	for i in 4:
		var c := Vector2(r if i % 3 == 0 else s - r, r if i < 2 else s - r)
		for j in 9:
			var a := (i * 90.0 + j * 11.25 + 180.0) * PI / 180.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(0, s * 0.05))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.45))
	var cols := PackedColorArray()
	for p in pts:
		cols.append(tile.lightened(0.22).lerp(tile.darkened(0.18), clampf(p.y / s, 0.0, 1.0)))
	draw_polygon(pts, cols)
	var rim := pts.duplicate()
	rim.append(pts[0])
	draw_polyline(rim, Color(1, 1, 1, 0.22), 1.2, true)
