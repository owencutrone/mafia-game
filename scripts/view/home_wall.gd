class_name HomeWall
extends RefCounted
## Walls, rugs, stands and light for home rooms (rooms with "art": "home"). RoomShell calls wall(),
## stands() and pitch() while it paints its cached layer; the view calls decor(), live_wall() and
## overhead() every frame. Wall props sit on the tall wall face: y runs from -head (ceiling) to 48 (floor).

const TS := 48.0
const INK := Color("1a1210")
const CREAM := Color("f4ead5")
const GOLD := Color("d9a648")


static func b(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color) -> void:
	ci.draw_rect(Rect2(x, y, w, h), c)


static func _frame(ci: CanvasItem, x: float, y: float, w: float, h: float, wood: Color) -> void:
	b(ci, x - 3, y - 3, w + 6, h + 6, wood.darkened(0.45))
	b(ci, x - 1.5, y - 1.5, w + 3, h + 3, wood)
	b(ci, x - 1.5, y - 1.5, w + 3, 1.5, wood.lightened(0.3))


## Static wall pieces painted into the cached shell. Returns false for kinds it does not know.
static func wall(ci: CanvasItem, kind: String, x: float, room: Dictionary, night: float) -> bool:
	var wc := Color(str(room.get("wall", "5a3a28")))
	match kind:
		"window":
			var curtain := Color(str(room.get("curtain", "8a2a3a")))
			var sky := Color("8cc4e8").lerp(Color("141a3a"), night)
			_frame(ci, x + 3, -36, 42, 54, Color("5a3a22"))
			b(ci, x + 3, -36, 42, 54, sky)
			b(ci, x + 3, -36, 42, 22, sky.lightened(0.12 * (1.0 - night)))
			if night > 0.4: # stars and a moon
				for i in 5:
					b(ci, x + 8 + i * 7.5, -31 + (i * 7) % 17, 1.5, 1.5, Color(1, 1, 0.85, night))
				ci.draw_circle(Vector2(x + 31, -22), 4.5, Color(0.95, 0.95, 0.8, night))
			else: # roofs and a cloud
				b(ci, x + 3, 3, 42, 15, Color("5a6a7a").lerp(Color("2a3040"), night))
				b(ci, x + 9, -24, 15, 4.5, Color(1, 1, 1, 0.7))
				b(ci, x + 13.5, -27, 9, 4.5, Color(1, 1, 1, 0.7))
			b(ci, x + 22.5, -36, 3, 54, Color("5a3a22"))
			b(ci, x + 3, -10.5, 42, 3, Color("5a3a22"))
			b(ci, x - 3, 18, 54, 4.5, Color("c8b898")) # sill
			b(ci, x - 3, 18, 54, 1.5, Color("e8dcc0"))
			b(ci, x - 3, -44, 54, 4.5, Color("3a2a1c")) # pole
			b(ci, x - 4.5, -45, 4.5, 6, GOLD)
			b(ci, x + 48, -45, 4.5, 6, GOLD)
			for s in [0, 1]: # curtains, drawn back
				var cx: float = x - 6 if s == 0 else x + 36
				for i in 4:
					b(ci, cx + i * 4.5, -41, 4.5, 63, curtain.lightened(0.06 if i % 2 == 0 else -0.04))
				b(ci, cx, -41, 18, 1.5, curtain.lightened(0.3))
				b(ci, cx, 4.5, 18, 3, GOLD)
			return true
		"painting":
			var seed := int(x)
			_frame(ci, x + 3, -27, 42, 33, Color("9a7a2a"))
			b(ci, x + 3, -27, 42, 33, Color("2a4a6a"))
			b(ci, x + 3, -27, 42, 12, Color("e8b878")) # sunset sea
			b(ci, x + 3, -15, 42, 3, Color("f4d898"))
			for i in 5:
				b(ci, x + 6 + i * 7.5, -12 + (i * 5 + seed) % 12, 6, 1.5, Color("6a9ac0"))
			b(ci, x + 24, -24, 9, 6, Color("1a1a2a")) # a boat
			b(ci, x + 28.5, -33, 1.5, 9, Color("1a1a2a"))
			return true
		"mirror":
			b(ci, x + 9, -33, 30, 48, Color("6a4a22"))
			b(ci, x + 12, -30, 24, 42, Color("a8c4d0"))
			b(ci, x + 12, -30, 24, 6, Color("c8dce4"))
			for i in 4: # glint
				b(ci, x + 15 + i * 4.5, -9 - i * 7.5, 4.5, 4.5, Color(1, 1, 1, 0.45))
			return true
		"clock":
			ci.draw_circle(Vector2(x + 24, -12), 14, Color("5a3a22"))
			ci.draw_circle(Vector2(x + 24, -12), 12, CREAM)
			for i in 12:
				var a := i * TAU / 12.0
				ci.draw_line(Vector2(x + 24, -12) + Vector2(sin(a), -cos(a)) * 9.0, Vector2(x + 24, -12) + Vector2(sin(a), -cos(a)) * 11.0, INK, 1.5)
			return true # the hands are live_wall()
		"sconce":
			b(ci, x + 19.5, -21, 9, 15, GOLD.darkened(0.3))
			b(ci, x + 15, -27, 18, 9, Color("f8e8b8"))
			b(ci, x + 15, -27, 18, 1.5, Color("fffbe8"))
			b(ci, x + 21, -6, 6, 4.5, GOLD.darkened(0.4))
			return true
		"map":
			_frame(ci, x + 3, -30, 42, 33, Color("5a3a22"))
			b(ci, x + 3, -30, 42, 33, Color("e0cfa0"))
			for i in 6:
				b(ci, x + 7 + (i * 11) % 30, -26 + (i * 7) % 20, 9, 5, Color("a8a070") if i % 2 else Color("8ab070"))
			b(ci, x + 9, -12, 27, 1.5, Color("b02a2a"))
			return true
		"flag":
			b(ci, x + 6, -36, 36, 3, Color("6a4a22"))
			b(ci, x + 9, -33, 30, 33, Color("2a5a3a"))
			b(ci, x + 9, -33, 10, 33, Color("3a7a4a"))
			b(ci, x + 21, -21, 12, 9, GOLD)
			return true
	return false


## Moving bits on top of the cached wall: clock hands, sconce flames.
static func live_wall(ci: CanvasItem, room: Dictionary, t: float) -> void:
	if room.get("outdoor", false):
		return
	var tm: float = Game.hour()
	for wp in room.get("wall_props", []):
		var x := float(wp[0]) * TS
		match str(wp[1]):
			"clock":
				var c := Vector2(x + 24, -12)
				var ha: float = fmod(tm, 12.0) / 12.0 * TAU
				var ma: float = fposmod(tm, 1.0) * TAU
				ci.draw_line(c, c + Vector2(sin(ha), -cos(ha)) * 6.0, INK, 2.0)
				ci.draw_line(c, c + Vector2(sin(ma), -cos(ma)) * 9.0, INK, 1.5)
			"sconce":
				var k := sin(t * 9.0 + x) * 0.15 + sin(t * 5.3 + x * 2.0) * 0.1
				b(ci, x + 18, -40 - k * 4, 12, 13, Color(2.4, 1.7, 0.7, 0.55 + k))
				b(ci, x + 21, -36 - k * 4, 6, 9, Color(3, 2.6, 1.8, 0.8))


## Floor decor: rugs with borders and fringe. Returns false for kinds the view draws itself.
static func decor(ci: CanvasItem, d: Array, _t: float, room: Dictionary) -> bool:
	var r: Rect2i = d[0]
	var R := Rect2(Vector2(r.position) * TS, Vector2(r.size) * TS)
	match d[1]:
		"rug":
			var c := Color(str(room.get("rug", "8a2a2a")))
			b(ci, R.position.x + 3, R.position.y + 3, R.size.x, R.size.y, Color(0, 0, 0, 0.2))
			b(ci, R.position.x, R.position.y, R.size.x, R.size.y, c.darkened(0.3))
			b(ci, R.position.x + 4.5, R.position.y + 4.5, R.size.x - 9, R.size.y - 9, c)
			b(ci, R.position.x + 9, R.position.y + 9, R.size.x - 18, R.size.y - 18, GOLD.darkened(0.25))
			b(ci, R.position.x + 10.5, R.position.y + 10.5, R.size.x - 21, R.size.y - 21, c.darkened(0.12))
			var cx := R.get_center().x
			var cy := R.get_center().y
			var n := maxi(2, int(R.size.x / 48.0) - 1)
			for i in n: # a row of diamonds down the middle
				var dx: float = R.position.x + 30 + i * (R.size.x - 60) / maxf(1.0, n - 1)
				if n == 1:
					dx = cx
				ci.draw_colored_polygon(PackedVector2Array([Vector2(dx, cy - 8), Vector2(dx + 8, cy), Vector2(dx, cy + 8), Vector2(dx - 8, cy)]), GOLD.darkened(0.15))
			for i in int(R.size.x / 6.0): # fringe
				b(ci, R.position.x + 3 + i * 6, R.position.y - 3, 1.5, 3, CREAM.darkened(0.2))
				b(ci, R.position.x + 3 + i * 6, R.end.y, 1.5, 3, CREAM.darkened(0.2))
			return true
	return false


## Over everything: sun shafts from the windows by day, a soft darkening toward the ceiling.
static func overhead(ci: CanvasItem, room: Dictionary, _t: float, night: float) -> void:
	if room.get("outdoor", false) or night > 0.7:
		return
	var a := 0.07 * (1.0 - night)
	for wp in room.get("wall_props", []):
		if str(wp[1]) != "window":
			continue
		var x := float(wp[0]) * TS
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 3, TS + 2), Vector2(x + 45, TS + 2), Vector2(x + 105, TS + 150), Vector2(x + 45, TS + 150)]), Color(1.6, 1.4, 0.9, a))


## Bleachers for the stadium rooms: tiers of seats with a crowd.
static func stands(ci: CanvasItem, x0: float, top: float, W: float, H: float, wc: Color) -> void:
	b(ci, x0, top, W, H, wc.darkened(0.3))
	var rows := int(H / 15.0)
	for j in rows:
		var y := top + j * 15.0
		b(ci, x0, y + 12, W, 3, wc.darkened(0.6))
		for i in int(W / 12.0):
			var h := hash(Vector2i(i, j)) % 100
			if h < 62:
				var skin: Color = [Color("e8c4a0"), Color("c89a70"), Color("8a5a38"), Color("f0d0b0")][h % 4]
				var shirt: Color = [Color("c1432a"), Color("2a5a8a"), Color("e9c46a"), Color("3a7a4a"), Color("d8d8d8")][(h / 4) % 5]
				b(ci, x0 + i * 12 + 3, y + 3, 6, 6, skin)
				b(ci, x0 + i * 12 + 1.5, y + 9, 9, 4.5, shirt)
			else:
				b(ci, x0 + i * 12 + 1.5, y + 9, 9, 3, wc.lightened(0.1))


## A football or ball field for the stadium rooms: mown stripes, chalk lines, centre circle.
static func pitch(ci: CanvasItem, R: Rect2, fc: Color) -> void:
	var n := int(R.size.x / 48.0)
	for i in n:
		b(ci, R.position.x + i * 48.0, R.position.y, 48, R.size.y, fc.lightened(0.05) if i % 2 == 0 else fc.darkened(0.04))
	var ch := Color(0.95, 0.95, 0.9, 0.8)
	b(ci, R.position.x + 6, R.position.y + 6, R.size.x - 12, 3, ch)
	b(ci, R.position.x + 6, R.end.y - 9, R.size.x - 12, 3, ch)
	b(ci, R.position.x + 6, R.position.y + 6, 3, R.size.y - 12, ch)
	b(ci, R.end.x - 9, R.position.y + 6, 3, R.size.y - 12, ch)
	b(ci, R.get_center().x - 1.5, R.position.y + 6, 3, R.size.y - 12, ch)
	ci.draw_arc(R.get_center(), 30, 0, TAU, 32, ch, 3.0)
