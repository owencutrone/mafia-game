class_name Landmarks
extends RefCounted
## Extra rooftop and front-face art that makes key buildings recognisable at a glance
## (Retro 70s: flat shapes, no outlines). Called after the plain building body is drawn.
## r = roof rect, h = how tall the front face looks, t = time (for blinking bulbs), night 0..1.

const GOLD := Color("e9c46a")
const RED := Color("c4473a")
const CREAM := Color("f4ead5")
const DARK := Color("2a1d14")


static func has(pid: String) -> bool:
	return pid in ["casino", "church", "police", "cityhall", "dragon", "barbershop", "dealer", "pizzeria", "funeral", "club", "bathhouse", "arms", "tattoo", "pub", "starbar", "karaoke", "diner", "docks", "taqueria"]


## Every enterable place gets this: cream cornice, striped awning, a lit door with a stoop and a roof
## sign plate, so it reads as a "cool" building next to the plain filler blocks.
static func base(ci: CanvasItem, r: Rect2, h: float, c: Color, t: float) -> void:
	ci.draw_rect(r.grow(-1), CREAM, false, 2.0)
	ci.draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, 2)), CREAM.darkened(0.1))
	var cx := r.get_center().x
	var fy := r.end.y
	var ac := c.lightened(0.1).darkened(0.25)
	var x := r.position.x + 6
	var k := 0
	while x < r.end.x - 10:
		ci.draw_rect(Rect2(x, fy + 1, 7, 5), ac if k % 2 == 0 else CREAM)
		x += 7
		k += 1
	if h > 12:
		ci.draw_rect(Rect2(cx - 4, fy + 7, 8, h - 7), Color("3a2418")) # door
		ci.draw_rect(Rect2(cx - 3, fy + 8, 6, 3), Color("f4c76a")) # lit door window
		ci.draw_rect(Rect2(cx - 7, fy + h - 2, 14, 2), CREAM.darkened(0.2)) # stoop


static func draw(ci: CanvasItem, pid: String, r: Rect2, h: float, t: float, night: float) -> void:
	match pid:
		"casino": _casino(ci, r, h, t, night)
		"church": _church(ci, r, h)
		"police": _police(ci, r, h, t, night)
		"cityhall": _cityhall(ci, r, h)
		"dragon": _pagoda(ci, r, h)
		"barbershop": _pole(ci, r, h, t)
		"dealer": _pennants(ci, r, h, t)
		"pizzeria": _pizza(ci, r, h)
		"funeral": _funeral(ci, r, h)
		"club": _marquee(ci, r, h, t, Color("c070ff"))
		"karaoke": _marquee(ci, r, h, t, Color("ff5aa8"))
		"starbar": _star(ci, r, h, t)
		"bathhouse": _marquee(ci, r, h, t, Color("5ad8ff"))
		"arms": _crosshair(ci, r, h)
		"tattoo": _anchor(ci, r, h)
		"pub": _mug(ci, r, h)
		"diner": _diner(ci, r, h, t)
		"docks": _crates(ci, r)
		"taqueria": _pennants(ci, r, h, t)


## The Golden Horseshoe: gold roof sign with a big horseshoe, chasing marquee bulbs, red carpet, dice.
static func _casino(ci: CanvasItem, r: Rect2, h: float, t: float, night: float) -> void:
	var cx := r.get_center().x
	# gold cornice around the roof
	ci.draw_rect(r.grow(-2), GOLD.darkened(0.25), false, 3.0)
	# rooftop sign board (tall, so you can't miss it)
	var sw := r.size.x - 12.0
	var sb := Rect2(cx - sw / 2, r.position.y + 6, sw, 30)
	ci.draw_rect(Rect2(sb.position + Vector2(4, 5), sb.size), Pal.SHADOW)
	ci.draw_rect(sb, Color("7a1f2b"))
	ci.draw_rect(sb.grow(-3), GOLD.darkened(0.15), false, 2.0)
	# horseshoe: a gold U with nail dots
	var hc := Vector2(sb.position.x + 24, sb.get_center().y + 3)
	ci.draw_arc(hc, 10, 0.0, PI, 14, GOLD, 5.0)
	ci.draw_rect(Rect2(hc.x - 12.5, hc.y - 9, 5, 9), GOLD)
	ci.draw_rect(Rect2(hc.x + 7.5, hc.y - 9, 5, 9), GOLD)
	ci.draw_rect(Rect2(hc.x - 12.5, hc.y - 9, 5, 3), CREAM)
	ci.draw_rect(Rect2(hc.x + 7.5, hc.y - 9, 5, 3), CREAM)
	# CASINO letters as blocky pixels via a bold string stand-in: playing-card suits
	var sx := sb.position.x + 40.0
	var suits := ["\u2660", "\u2665"]
	for i in 2:
		var col := CREAM if i == 0 else RED.lightened(0.25)
		ci.draw_string(ThemeDB.fallback_font, Vector2(sx + i * 15, sb.get_center().y + 7), suits[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
	# chasing bulbs round the sign
	var n := int(sw / 8)
	for i in n:
		var on := (i + int(t * 6.0)) % 3 == 0
		var c := Color("fff1a8") if on else GOLD.darkened(0.35)
		ci.draw_rect(Rect2(sb.position.x + 2 + i * 8, sb.position.y - 3, 4, 4), c)
		ci.draw_rect(Rect2(sb.position.x + 2 + i * 8, sb.end.y - 1, 4, 4), c)
	# front: red awning with gold fringe, carpet and doormen
	var fy := r.end.y
	var aw := Rect2(cx - 30, fy + 1, 60, minf(10.0, h * 0.5))
	var k := 0
	var x := aw.position.x
	while x < aw.end.x:
		ci.draw_rect(Rect2(x, aw.position.y, 6, aw.size.y), RED if k % 2 == 0 else CREAM)
		x += 6
		k += 1
	ci.draw_rect(Rect2(aw.position.x, aw.end.y, aw.size.x, 2), GOLD)
	if h > 14:
		ci.draw_rect(Rect2(cx - 5, fy + 12, 10, h - 12), Color("7a1f2b")) # red carpet
		ci.draw_rect(Rect2(cx - 9, fy + 12, 2, 6), GOLD)
		ci.draw_rect(Rect2(cx + 7, fy + 12, 2, 6), GOLD)
	# giant dice on the roof corner
	var d := Rect2(r.end.x - 24, r.end.y - 22, 14, 14)
	ci.draw_rect(Rect2(d.position + Vector2(3, 3), d.size), Pal.SHADOW)
	ci.draw_rect(d, CREAM)
	for p in [Vector2(3, 3), Vector2(10, 3), Vector2(6.5, 6.5), Vector2(3, 10), Vector2(10, 10)]:
		ci.draw_rect(Rect2(d.position + p, Vector2(2, 2)), DARK)
	# spotlight beams at night
	if night > 0.3:
		for sgn in [-1.0, 1.0]:
			var base := Vector2(cx + sgn * (sw / 2 + 6), r.position.y + 2)
			ci.draw_colored_polygon(PackedVector2Array([base, base + Vector2(sgn * 8 + sin(t) * 6, -70), base + Vector2(sgn * 18 + sin(t) * 6, -66)]), Color(1, 0.93, 0.6, 0.16 * night))


static func _church(ci: CanvasItem, r: Rect2, h: float) -> void:
	var cx := r.get_center().x
	# steeple on the roof with a cross
	var st := Rect2(cx - 8, r.position.y + 4, 16, 18)
	ci.draw_rect(Rect2(st.position + Vector2(4, 5), st.size), Pal.SHADOW)
	ci.draw_rect(st, CREAM)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(cx - 11, st.position.y), Vector2(cx, st.position.y - 14), Vector2(cx + 11, st.position.y)]), Color("6e5a46"))
	ci.draw_rect(Rect2(cx - 1, st.position.y - 24, 2, 12), GOLD)
	ci.draw_rect(Rect2(cx - 4, st.position.y - 20, 8, 2), GOLD)
	ci.draw_rect(Rect2(cx - 3, st.position.y + 5, 6, 9), DARK) # bell opening
	# front: arched door and stained glass
	var fy := r.end.y
	if h > 14:
		ci.draw_rect(Rect2(cx - 5, fy + 6, 10, h - 6), Color("5a3a22"))
		ci.draw_arc(Vector2(cx, fy + 6), 5, PI, TAU, 8, Color("5a3a22"), 3.0)
		for sx in [-18.0, 14.0]:
			ci.draw_rect(Rect2(cx + sx, fy + 4, 5, 9), Color("5ad8ff").darkened(0.2))
			ci.draw_rect(Rect2(cx + sx + 1, fy + 5, 3, 3), Color("e76f51"))


static func _police(ci: CanvasItem, r: Rect2, h: float, t: float, night: float) -> void:
	var cx := r.get_center().x
	# blue lamp over the door and a flashing beacon on the roof
	var fy := r.end.y
	ci.draw_rect(Rect2(cx - 14, fy + 1, 28, 8), Color("2f4f9a"))
	ci.draw_rect(Rect2(cx - 12, fy + 3, 24, 4), CREAM)
	ci.draw_circle(Vector2(cx - 18, fy + 5), 3.5, Color("4aa8ff"))
	var flash := int(t * 4.0) % 2 == 0
	var bc := Vector2(r.end.x - 14, r.position.y + 12)
	ci.draw_rect(Rect2(bc.x - 6, bc.y - 3, 12, 8), Color("2a2a34"))
	ci.draw_rect(Rect2(bc.x - 6, bc.y - 6, 6, 5), Color("ff3a3a") if flash else Color("5a1a1a"))
	ci.draw_rect(Rect2(bc.x, bc.y - 6, 6, 5), Color("3a6aff") if not flash else Color("1a2a5a"))
	# badge star on the roof
	var sc := Vector2(cx, r.get_center().y)
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * TAU / 10
		pts.append(sc + Vector2(cos(a), sin(a)) * (13.0 if i % 2 == 0 else 6.0))
	ci.draw_colored_polygon(pts, GOLD)


static func _cityhall(ci: CanvasItem, r: Rect2, h: float) -> void:
	var cx := r.get_center().x
	# copper dome with lantern
	var dc := Vector2(cx, r.get_center().y)
	ci.draw_circle(dc + Vector2(4, 6), 22, Pal.SHADOW)
	ci.draw_circle(dc, 22, CREAM)
	ci.draw_circle(dc, 17, Color("4aa88f"))
	ci.draw_circle(dc + Vector2(-5, -5), 7, Color("7acfb4"))
	ci.draw_rect(Rect2(dc.x - 2, dc.y - 28, 4, 10), GOLD)
	# front: columns and steps
	var fy := r.end.y
	var x := r.position.x + 10
	while x < r.end.x - 10:
		ci.draw_rect(Rect2(x, fy + 1, 4, h - 1), CREAM)
		x += 12
	ci.draw_rect(Rect2(r.position.x + 6, r.end.y - 4, r.size.x - 12, 2), CREAM.darkened(0.15))


static func _pagoda(ci: CanvasItem, r: Rect2, h: float) -> void:
	var cx := r.get_center().x
	for i in 2: # stacked curved tile roofs in red with gold tips
		var w := r.size.x - 10 - i * 22
		var y := r.position.y + 8 + i * 14
		ci.draw_rect(Rect2(cx - w / 2, y, w, 8), Color("b03a2e"))
		ci.draw_rect(Rect2(cx - w / 2 - 4, y + 6, w + 8, 3), Color("7a2a20"))
		ci.draw_rect(Rect2(cx - w / 2 - 6, y + 2, 4, 3), GOLD)
		ci.draw_rect(Rect2(cx + w / 2 + 2, y + 2, 4, 3), GOLD)
	ci.draw_circle(Vector2(cx, r.position.y + 6), 3, GOLD)
	# paper lanterns on the front
	var fy := r.end.y
	for sx in [-18.0, 18.0]:
		ci.draw_rect(Rect2(cx + sx - 4, fy + 2, 8, 9), Color("e63a2a"))
		ci.draw_rect(Rect2(cx + sx - 4, fy + 2, 8, 2), GOLD)


static func _pole(ci: CanvasItem, r: Rect2, h: float, t: float) -> void:
	# barber pole on the roof corner: red/white/blue stripes scroll
	var p := Vector2(r.position.x + 12, r.position.y + 8)
	ci.draw_rect(Rect2(p, Vector2(8, 26)), CREAM)
	var off := fmod(t * 8.0, 12.0)
	for i in 5:
		var y := p.y - 12 + i * 12 + off
		var a := clampf(y, p.y, p.y + 26)
		var b := clampf(y + 5, p.y, p.y + 26)
		if b > a:
			ci.draw_rect(Rect2(p.x, a, 8, b - a), RED)
		var a2 := clampf(y + 6, p.y, p.y + 26)
		var b2 := clampf(y + 11, p.y, p.y + 26)
		if b2 > a2:
			ci.draw_rect(Rect2(p.x, a2, 8, b2 - a2), Color("2a6fd6"))
	ci.draw_rect(Rect2(p.x - 1, p.y - 3, 10, 3), GOLD)
	ci.draw_rect(Rect2(p.x - 1, p.y + 26, 10, 3), GOLD)


static func _pennants(ci: CanvasItem, r: Rect2, h: float, t: float) -> void:
	# string of triangle pennants across the roof edge
	var y := r.position.y + 6
	var n := int(r.size.x / 12)
	var cols := [RED, GOLD, Color("2a9d8f"), CREAM]
	ci.draw_line(Vector2(r.position.x + 4, y), Vector2(r.end.x - 4, y), DARK, 1)
	for i in n:
		var x := r.position.x + 6 + i * 12
		var sway := sin(t * 3.0 + i) * 1.5
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + 9, y), Vector2(x + 4.5 + sway, y + 9)]), cols[i % 4])


static func _pizza(ci: CanvasItem, r: Rect2, h: float) -> void:
	var c := Vector2(r.end.x - 16, r.position.y + 16)
	ci.draw_circle(c + Vector2(3, 4), 11, Pal.SHADOW)
	ci.draw_circle(c, 11, Color("e0a24a"))
	ci.draw_circle(c, 8, Color("d8432f"))
	for p in [Vector2(-3, -3), Vector2(3, -1), Vector2(-1, 4), Vector2(4, 4)]:
		ci.draw_circle(c + p, 1.6, Color("f4ead5"))
	ci.draw_line(c, c + Vector2(0, -11), Color("e0a24a"), 1) # a slice cut


static func _funeral(ci: CanvasItem, r: Rect2, h: float) -> void:
	var cx := r.get_center().x
	ci.draw_rect(Rect2(cx - 12, r.position.y + 8, 24, 38), Color("2a2a34")) # black awning/roof panel
	ci.draw_rect(Rect2(cx - 2, r.position.y + 14, 4, 24), CREAM)
	ci.draw_rect(Rect2(cx - 7, r.position.y + 20, 14, 4), CREAM) # cross-shaped lily panel
	ci.draw_rect(Rect2(r.position.x + 6, r.end.y + 1, r.size.x - 12, 3), Color("3a3a44"))


static func _marquee(ci: CanvasItem, r: Rect2, h: float, t: float, neon: Color) -> void:
	# chasing marquee bulbs along the front edge plus a neon bar on the roof
	var n := int((r.size.x - 8) / 8)
	for i in n:
		var on := (i + int(t * 5.0)) % 2 == 0
		ci.draw_rect(Rect2(r.position.x + 4 + i * 8, r.end.y + 1, 4, 4), Color("fff1a8") if on else neon.darkened(0.55))
	ci.draw_rect(Rect2(r.position.x + 8, r.position.y + 7, minf(r.size.x - 16, 52), 5), neon)
	ci.draw_rect(Rect2(r.position.x + 8, r.position.y + 7, minf(r.size.x - 16, 52), 2), neon.lightened(0.5))


static func _star(ci: CanvasItem, r: Rect2, h: float, t: float) -> void:
	var c := Vector2(r.end.x - 18, r.position.y + 18)
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * TAU / 10
		pts.append(c + Vector2(cos(a), sin(a)) * (11.0 if i % 2 == 0 else 5.0))
	ci.draw_colored_polygon(pts, Color("5ad8ff") if int(t * 3.0) % 5 != 0 else Color("2a6a88"))


static func _crosshair(ci: CanvasItem, r: Rect2, h: float) -> void:
	var c := Vector2(r.get_center().x, r.position.y + 18)
	ci.draw_arc(c, 10, 0, TAU, 16, RED, 3.0)
	ci.draw_line(c - Vector2(15, 0), c + Vector2(15, 0), RED, 2)
	ci.draw_line(c - Vector2(0, 15), c + Vector2(0, 15), RED, 2)


static func _anchor(ci: CanvasItem, r: Rect2, h: float) -> void:
	var c := Vector2(r.get_center().x, r.position.y + 20)
	ci.draw_line(c + Vector2(0, -10), c + Vector2(0, 10), CREAM, 3)
	ci.draw_line(c + Vector2(-5, -5), c + Vector2(5, -5), CREAM, 3)
	ci.draw_arc(c + Vector2(0, 2), 9, 0.1, PI - 0.1, 10, CREAM, 3.0)
	ci.draw_circle(c + Vector2(0, -11), 2.5, CREAM)


static func _mug(ci: CanvasItem, r: Rect2, h: float) -> void:
	var c := Vector2(r.end.x - 20, r.position.y + 16)
	ci.draw_rect(Rect2(c + Vector2(4, 5), Vector2(16, 18)), Pal.SHADOW)
	ci.draw_rect(Rect2(c, Vector2(16, 18)), Color("e0a24a"))
	ci.draw_rect(Rect2(c, Vector2(16, 5)), CREAM)
	ci.draw_arc(c + Vector2(18, 9), 5, -PI / 2, PI / 2, 8, Color("e0a24a"), 3.0)


static func _diner(ci: CanvasItem, r: Rect2, h: float, t: float) -> void:
	# chrome stripe, red/cream checker band and a round-corner OPEN neon
	var fy := r.end.y
	ci.draw_rect(Rect2(r.position.x, fy + 1, r.size.x, 3), Color("c8ccd0"))
	var n := int(r.size.x / 6)
	for i in n:
		if i % 2 == 0:
			ci.draw_rect(Rect2(r.position.x + i * 6, fy + 4, 6, 3), RED)
	ci.draw_rect(Rect2(r.end.x - 28, r.position.y + 8, 20, 9), Color("2a2a34"))
	ci.draw_rect(Rect2(r.end.x - 26, r.position.y + 10, 16, 5), Color("ff7a5a") if int(t * 2.0) % 4 != 0 else Color("7a3a2a"))


static func _crates(ci: CanvasItem, r: Rect2) -> void:
	# stacked shipping containers on the pier roof
	var cols := [Color("2a9d8f"), Color("c4473a"), Color("e9c46a")]
	for i in 3:
		var p := Vector2(r.position.x + 10 + (i % 2) * 28, r.position.y + 8 + (i / 2) * 14)
		ci.draw_rect(Rect2(p + Vector2(3, 4), Vector2(24, 11)), Pal.SHADOW)
		ci.draw_rect(Rect2(p, Vector2(24, 11)), cols[i])
		for k in 5:
			ci.draw_line(p + Vector2(4 + k * 4, 1), p + Vector2(4 + k * 4, 10), cols[i].darkened(0.25), 1)
