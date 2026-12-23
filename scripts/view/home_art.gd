class_name HomeArt
extends RefCounted
## Furniture for homes, the hideout and story places (rooms with "art": "home"; "theme" picks the variant).
## Everything is seen in 3/4 view: a piece keeps its footprint on its tiles and rises above it, so
## people behind it are partly hidden. draw() returns false for kinds it does not know.
## Colours above 1.0 are lamps and flames: they stay bright in a dark room. Walls and rugs: home_wall.gd.

const TS := 48.0
const INK := Color("1a1210")
const CREAM := Color("f4ead5")
const GOLD := Color("d9a648")
const WALNUT := Color("6b3f22")
const OAK := Color("a06a38")


static func b(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color) -> void:
	ci.draw_rect(Rect2(x, y, w, h), c)


## A solid piece: footprint R on the floor, h tall. Shadow, top face, front face, lit edges.
static func block(ci: CanvasItem, R: Rect2, h: float, top: Color, front: Color, shadow := true) -> void:
	if shadow:
		b(ci, R.position.x + 3, R.end.y - 3, R.size.x + 4, 7, Color(0.03, 0.01, 0.03, 0.28))
		b(ci, R.end.x, R.position.y + 6, 7, R.size.y - 6, Color(0.03, 0.01, 0.03, 0.22))
	var x := R.position.x
	var w := R.size.x
	b(ci, x, R.position.y - h, w, R.size.y, top)
	b(ci, x, R.end.y - h, w, h, front)
	b(ci, x, R.position.y - h, w, 1.5, top.lightened(0.25))
	b(ci, x, R.end.y - h - 1.5, w, 1.5, top.lightened(0.18))
	b(ci, x, R.end.y - h, w, 1.5, front.darkened(0.35))
	b(ci, x, R.end.y - 3, w, 3, front.darkened(0.4))


## Doors or drawers across a front face.
static func panels(ci: CanvasItem, x: float, y: float, w: float, h: float, n: int, c: Color, knob := GOLD) -> void:
	var pw := w / n
	for i in n:
		var px := x + i * pw
		b(ci, px + 3, y + 3, pw - 6, h - 6, c.darkened(0.28))
		b(ci, px + 4.5, y + 4.5, pw - 9, h - 9, c.lightened(0.05))
		b(ci, px + 4.5, y + 4.5, pw - 9, 1.5, c.lightened(0.2))
		b(ci, px + (pw - 10.5 if i % 2 == 0 else 7.5), y + h * 0.5 - 1.5, 3, 3, knob)


static func leg(ci: CanvasItem, x: float, y: float, h: float, c: Color, w := 6.0) -> void:
	b(ci, x, y, w, h, c)
	b(ci, x, y, 1.5, h, c.lightened(0.2))


static func flame(ci: CanvasItem, x: float, y: float, t: float, s := 1.0) -> void:
	var k := sin(t * 11.0 + x) * 0.8 + sin(t * 7.0 + x * 2.0) * 0.6
	b(ci, x - 3 * s, y - 6 * s, 6 * s, 6 * s, Color(2.2, 1.0, 0.35, 0.8))
	b(ci, x - 1.5 * s + k * 0.7, y - (10.0 + k) * s, 3 * s, (9.0 + k) * s, Color(2.6, 1.7, 0.6))
	b(ci, x - s, y - 5 * s, 2 * s, 4 * s, Color(3, 2.8, 2.0))


static func candle(ci: CanvasItem, x: float, y: float, h: float, t: float, c := CREAM) -> void:
	b(ci, x - 2.25, y - h, 4.5, h, c)
	b(ci, x - 2.25, y - h, 1.5, h, c.lightened(0.5))
	flame(ci, x, y - h, t, 0.75)


static func steam(ci: CanvasItem, x: float, y: float, t: float, n := 3) -> void:
	for i in n:
		var p := fposmod(t * 0.35 + float(i) / n + x * 0.013, 1.0)
		var r := 3.0 + p * 7.0
		b(ci, x + sin(p * 6.0 + i) * 5.0 - r / 2, y - p * 42.0, r, r, Color(1.2, 1.15, 1.1, 0.3 * (1.0 - p)))


static func plate(ci: CanvasItem, x: float, y: float, food: Color) -> void:
	b(ci, x - 7.5, y - 3, 15, 7.5, Color("fbf6ea"))
	b(ci, x - 6, y - 4.5, 12, 10.5, Color("fbf6ea"))
	b(ci, x - 6, y + 4.5, 12, 1.5, Color("b8ac98"))
	b(ci, x - 4.5, y - 1.5, 9, 4.5, food)
	b(ci, x - 3, y - 3, 4.5, 3, food.lightened(0.22))


static func bottle(ci: CanvasItem, x: float, y: float, c: Color, h := 15.0) -> void:
	b(ci, x - 3, y - h + 4.5, 6, h - 4.5, c)
	b(ci, x - 1.5, y - h - 1.5, 3, 7.5, c)
	b(ci, x - 3, y - h + 6, 1.5, h - 7.5, c.lightened(0.45))
	b(ci, x - 3, y - h * 0.45, 6, 4.5, Color("e8dcc0"))


static func glass(ci: CanvasItem, x: float, y: float, c := Color("8a1c2c")) -> void:
	b(ci, x - 3, y - 9, 6, 6, Color(0.9, 0.95, 1, 0.5))
	b(ci, x - 3, y - 7.5, 6, 4.5, c)
	b(ci, x - 0.75, y - 3, 1.5, 3, Color(0.9, 0.95, 1, 0.7))


static func flowers(ci: CanvasItem, x: float, y: float, cols: Array, n := 9, r := 12.0) -> void:
	for pass_i in 2:
		for i in n:
			var a := float(i) * 2.4
			var d := r * sqrt(float(i) / n)
			var p := Vector2(x + cos(a) * d, y + sin(a) * d * 0.75)
			if pass_i == 0:
				b(ci, p.x - 4.5, p.y, 9, 4.5, Color("3f6b34"))
				continue
			var c := Color(str(cols[i % cols.size()]))
			b(ci, p.x - 3, p.y - 3, 6, 6, c)
			b(ci, p.x - 1.5, p.y - 3, 3, 1.5, c.lightened(0.45))
			b(ci, p.x - 1.5, p.y - 0.75, 3, 1.5, c.darkened(0.25))


static func plant(ci: CanvasItem, cx: float, by: float, h: float, pot: Color, t: float, palm := false) -> void:
	b(ci, cx - 13.5, by - 3, 30, 6, Color(0, 0, 0, 0.25))
	b(ci, cx - 10.5, by - 18, 21, 18, pot)
	b(ci, cx - 12, by - 21, 24, 6, pot.lightened(0.15))
	b(ci, cx - 10.5, by - 15, 3, 15, pot.lightened(0.2))
	var g := Color("3f7a3a")
	var sway := sin(t * 1.1 + cx) * 1.5
	if palm:
		b(ci, cx - 2.25, by - h, 4.5, h - 20, Color("7a5a34"))
		for i in 7:
			var a := -PI + float(i) * PI / 6.0
			for k in 7:
				var d := 4.5 * k
				b(ci, cx + cos(a) * d + sway * k * 0.25 - 3, by - h + sin(a) * d * 0.7 + k * k * 0.6 - 3, 6, 4.5, g.lightened(0.05 * (k % 3)).darkened(0.1 * (i % 2)))
		return
	for i in 11:
		var side := -1.0 if i % 2 == 0 else 1.0
		var y := by - 21 - (h - 27) * float(i) / 11.0
		var w := 15.0 - float(i) * 0.7
		var px := cx + side * w * 0.5 - w * 0.5 + sway * float(i) / 11.0
		b(ci, px, y - 4.5, w, 6, g.darkened(0.15) if i % 3 == 0 else g)
		b(ci, px, y - 4.5, w, 1.5, g.lightened(0.25))


## A chair at a person's tile. facing: where the sitter looks (0 down, 1 up, 2 left, 3 right).
## front=false draws what is behind the sitter, front=true what covers them.
static func chair(ci: CanvasItem, p: Vector2, facing: int, c: Color, front := false) -> void:
	var x := p.x
	var y := p.y + 18
	if facing == 1:
		if front:
			b(ci, x - 13.5, y - 27, 27, 21, c)
			b(ci, x - 13.5, y - 28.5, 27, 3, c.lightened(0.25))
			for i in 3:
				b(ci, x - 7.5 + i * 6, y - 22.5, 3, 12, c.darkened(0.4))
			b(ci, x - 13.5, y - 6, 4.5, 9, c.darkened(0.25))
			b(ci, x + 9, y - 6, 4.5, 9, c.darkened(0.25))
	elif not front:
		if facing == 0:
			b(ci, x - 15, y - 42, 30, 36, c.darkened(0.15))
			b(ci, x - 15, y - 43.5, 30, 3, c.lightened(0.2))
			b(ci, x - 10.5, y - 37.5, 21, 24, c.darkened(0.4))
		else:
			var s := 1.0 if facing == 2 else -1.0
			b(ci, x + s * 13.5 - 3, y - 39, 6, 39, c)
			b(ci, x - 13.5, y - 12, 27, 6, c.lightened(0.1))
			b(ci, x - s * 12 - 2.25, y - 6, 4.5, 9, c.darkened(0.25))


static func draw(ci: CanvasItem, kind: String, r: Rect2i, t: float, room: Dictionary) -> bool:
	var R := Rect2(Vector2(r.position) * TS, Vector2(r.size) * TS)
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var e := R.end.y
	var cx := R.get_center().x
	var theme := str(room.get("theme", ""))
	match kind:
		"fridge":
			var c := Color("9fc4b4")
			block(ci, Rect2(x + 3, e - 24, w - 6, 18), 84, c.lightened(0.1), c)
			b(ci, x + 3, e - 66, w - 6, 3, c.darkened(0.35))
			b(ci, x + 6, e - 87, 3, 78, c.lightened(0.35))
			b(ci, x + w - 13.5, e - 60, 4.5, 21, Color("eef2f0"))
			b(ci, x + w - 13.5, e - 81, 4.5, 10.5, Color("eef2f0"))
			b(ci, x + 13.5, e - 54, 10.5, 12, Color("f8f0d8")) # a grandchild's drawing
			b(ci, x + 15, e - 51, 4.5, 4.5, Color("d8543a"))
			b(ci, x + 21, e - 49.5, 1.5, 6, Color("3f7a3a"))
			b(ci, x + 12, e - 36, 6, 6, Color("e9c46a"))
			b(ci, x + 9, e - 117, 30, 13.5, Color("b8783c")) # bread box on top
			b(ci, x + 9, e - 117, 30, 3, Color("d89a58"))
		"sink":
			var c := Color("7d9a86")
			block(ci, Rect2(x + 1, y, w - 2, 42), 24, Color("ece2cc"), c)
			panels(ci, x + 1, e - 30, w - 2, 21, r.size.x * 2, c)
			b(ci, x + 12, y - 15, w - 48, 24, Color("8a9298"))
			b(ci, x + 15, y - 12, w - 54, 18, Color("5a7884"))
			for i in 4: # suds
				b(ci, x + 18 + i * 8 + sin(t * 1.4 + i) * 2.0, y - 7.5 + (i % 2) * 6, 7.5, 4.5, Color(0.95, 1, 1, 0.75))
			b(ci, x + w / 2 - 18, y - 27, 4.5, 15, Color("d4dade"))
			b(ci, x + w / 2 - 18, y - 27, 4.5, 4.5, Color.WHITE)
			b(ci, x + w / 2 - 18, y - 16.5, 12, 3, Color("d4dade"))
			if fposmod(t, 1.4) < 0.5:
				b(ci, x + w / 2 - 8, y - 13 + fposmod(t, 1.4) * 26, 1.5, 3, Color("cdeeff"))
			for i in 4: # the drying rack
				b(ci, x + w - 31.5 + i * 7.5, y - 24, 3, 21, Color("f8f4ea"))
				b(ci, x + w - 28.5 + i * 7.5, y - 21, 1.5, 18, Color("a8b4b8"))
			b(ci, x + w - 34.5, y - 6, 31.5, 4.5, Color("a86c3c"))
		"counter":
			if theme == "diner":
				_diner_counter(ci, R, t)
			else:
				_counter(ci, R, r, t, theme)
		"stove":
			_stove(ci, R, r, t)
		"table":
			_table(ci, R, theme)
		"crates":
			if theme == "nonna":
				_produce(ci, R)
			else:
				_crates(ci, R, r)
		"shelf":
			_shelf(ci, R, theme)
		"catbed":
			var y0 := e - 9
			b(ci, x + 6, y0 - 9, 39, 13.5, Color(0, 0, 0, 0.22))
			b(ci, x + 6, y0 - 15, 36, 18, Color("8a5a34"))
			b(ci, x + 9, y0 - 18, 30, 15, Color("c8452e"))
			var br := sin(t * 1.6) * 0.9
			b(ci, x + 12, y0 - 24 - br, 24, 15 + br, Color("e08a3a"))
			b(ci, x + 9, y0 - 19.5, 9, 9, Color("e08a3a"))
			b(ci, x + 9, y0 - 24, 3, 4.5, Color("e08a3a"))
			b(ci, x + 15, y0 - 24, 3, 4.5, Color("e08a3a"))
			b(ci, x + 10.5, y0 - 15, 3, 1.5, INK)
			for i in 3:
				b(ci, x + 21 + i * 5, y0 - 24 - br, 2.25, 9, Color("b0602a"))
			b(ci, x + 33, y0 - 13.5 + sin(t * 2.2) * 1.5, 9, 4.5, Color("b0602a"))
			b(ci, x + 6, y0 - 7.5, 36, 10.5, Color("a87040"))
			for i in 6:
				b(ci, x + 7.5 + i * 6, y0 - 7.5, 3, 10.5, Color("8a5a34"))
		"long_table":
			_feast(ci, R, t)
		"fireplace":
			_fireplace(ci, R, t, theme)
		"bed":
			_bed(ci, R, theme)
		"nightstand":
			block(ci, Rect2(x + 6, y + 3, w - 12, 30), 24, OAK, OAK.darkened(0.35))
			panels(ci, x + 6, e - 36, w - 12, 18, 1, OAK.darkened(0.3))
			b(ci, x + 21, y - 21, 4.5, 12, GOLD)
			b(ci, x + 12, y - 36, 22.5, 15, Color(1.5, 1.2, 0.75))
			b(ci, x + 15, y - 39, 16.5, 4.5, Color(1.35, 1.0, 0.6))
			b(ci, x + 9, y - 10.5, 9, 6, Color("a8402e"))
		"couch", "armchair":
			_couch(ci, R, theme)
		"tv":
			block(ci, Rect2(x + 3, y, w - 6, 33), 18, WALNUT.lightened(0.1), WALNUT)
			block(ci, Rect2(x + 6, y - 9, w - 12, 12), 33, Color("4a3426"), Color("33241c"), false)
			var fl := 0.8 + 0.25 * sin(t * 13.0) * sin(t * 3.7)
			b(ci, x + 9, y - 27, 24, 19.5, Color(0.55 * fl, 0.85 * fl, 1.2 * fl))
			b(ci, x + 12 + fposmod(t * 5.0, 12.0), y - 19.5, 6, 12, Color("28344a"))
			b(ci, x + 9, y - 27 + fposmod(t * 14.0, 18.0), 24, 1.5, Color(1, 1, 1, 0.35))
			b(ci, x + 35, y - 25.5, 4.5, 4.5, GOLD)
			b(ci, x + 35, y - 18, 4.5, 4.5, GOLD)
			ci.draw_line(Vector2(cx, y - 42), Vector2(cx - 12, y - 60), Color("c8ccd0"), 1.5)
			ci.draw_line(Vector2(cx, y - 42), Vector2(cx + 10, y - 58), Color("c8ccd0"), 1.5)
		"plant":
			plant(ci, cx, e - 6, 63, Color("b8603a") if theme != "mansion" else Color("e4ded2"), t, theme in ["beach", "mansion"])
		"desk":
			var c := WALNUT if theme != "apartment" else OAK
			block(ci, Rect2(x + 2, y + 3, w - 4, 36), 24, c.lightened(0.14), c)
			panels(ci, x + 2, e - 33, w - 4, 21, maxi(2, r.size.x * 2), c)
			b(ci, x + 6, y - 15, 21, 15, Color("3f6b4c")) # blotter and papers
			b(ci, x + 9, y - 13.5, 12, 10.5, CREAM)
			b(ci, x + 10.5, y - 10.5, 9, 1.5, Color("8a8478"))
			b(ci, x + 10.5, y - 7.5, 6, 1.5, Color("8a8478"))
			b(ci, x + w - 16.5, y - 13.5, 9, 4.5, GOLD.darkened(0.2)) # banker's lamp
			b(ci, x + w - 13.5, y - 25.5, 3, 13.5, GOLD)
			b(ci, x + w - 21, y - 33, 18, 7.5, Color(0.3, 1.1, 0.55))
			b(ci, x + w - 21, y - 25.5, 18, 1.5, Color(1.8, 1.6, 1.0))
		"safe":
			block(ci, Rect2(x + 4.5, y + 6, w - 9, 30), 42, Color("5a626a"), Color("444b53"))
			b(ci, x + 9, e - 48, w - 18, 31.5, Color("30363c"))
			b(ci, x + 10.5, e - 46.5, w - 21, 28.5, Color("565f68"))
			Pal.pxc(ci, Vector2(cx, e - 33), 7.5, Color("c8ced4"))
			Pal.pxc(ci, Vector2(cx, e - 33), 4.5, Color("3a4046"))
			b(ci, x + w - 16.5, e - 36, 3, 9, GOLD)
			b(ci, x + 10.5, e - 46.5, w - 21, 1.5, Color("8a949e"))
		"jukebox":
			_jukebox(ci, R, t)
		"bar":
			_bar(ci, R, t, theme)
		"staircase":
			_staircase(ci, R)
		"column":
			var c := Color(str(room.get("column", "efe8da")))
			b(ci, x + 6, e - 6, 42, 8, Color(0, 0, 0, 0.3))
			b(ci, x + 4.5, e - 12, 39, 12, c.darkened(0.15))
			b(ci, x + 7.5, e - 16.5, 33, 6, c)
			b(ci, x + 10.5, e - 126, 27, 111, c.darkened(0.06))
			for i in 4:
				b(ci, x + 13.5 + i * 6, e - 126, 1.5, 111, c.darkened(0.2 + i * 0.04))
			b(ci, x + 10.5, e - 126, 4.5, 111, c.lightened(0.5))
			b(ci, x + 31.5, e - 126, 6, 111, c.darkened(0.22))
			b(ci, x + 4.5, e - 138, 39, 9, c)
			b(ci, x + 4.5, e - 129, 39, 4.5, GOLD)
		"statue":
			block(ci, Rect2(x + 9, y + 12, 30, 24), 24, Color("d8d2c4"), Color("b8b0a0"))
			var c := Color("f2eee4")
			b(ci, x + 16.5, y - 27, 15, 27, c)
			b(ci, x + 13.5, y - 24, 4.5, 15, c.darkened(0.1))
			b(ci, x + 30, y - 33, 4.5, 15, c.darkened(0.12))
			b(ci, x + 19.5, y - 39, 9, 10.5, c)
			b(ci, x + 18, y - 9, 12, 12, c.darkened(0.12))
			b(ci, x + 16.5, y - 27, 3, 27, Color.WHITE)
			b(ci, x + 18, y - 40.5, 12, 3, Color("6f9a5a"))
		"piano":
			_piano(ci, R)
		"divider":
			for i in r.size.y:
				var yy := y + i * TS
				b(ci, x + 15, yy - 36, 18, 84, WALNUT.darkened(0.15 if i % 2 else 0.0))
				b(ci, x + 18, yy - 30, 12, 66, Color("d8c8a4") if i % 2 else Color("cbb88e"))
				b(ci, x + 21, yy - 15, 6, 24, Color("a8402e"))
				b(ci, x + 15, yy - 36, 18, 3, GOLD)
		"surfboards":
			b(ci, x + 6, e - 15, w - 9, 9, Color(0, 0, 0, 0.25))
			for i in 3:
				var bx := x + 4.5 + i * 14.0
				var c: Color = [Color("e8643c"), Color("f4ead5"), Color("2f9aa0")][i]
				b(ci, bx + 3, e - 111, 6, 102, c)
				b(ci, bx, e - 99, 12, 78, c)
				b(ci, bx, e - 99, 3, 78, c.lightened(0.35))
				b(ci, bx + 5.25, e - 105, 1.5, 90, Color("2a3a4a"))
				b(ci, bx, e - 66, 12, 6, Color("e9c46a") if i != 1 else Color("d8432e"))
		"telescope":
			for d: float in [-13.5, 0.0, 13.5]:
				ci.draw_line(Vector2(cx, y), Vector2(cx + d, e - 9), WALNUT, 3.0)
			ci.draw_line(Vector2(cx - 15, y + 10), Vector2(cx + 15, y - 24), GOLD.darkened(0.2), 9.0)
			ci.draw_line(Vector2(cx - 15, y + 8), Vector2(cx + 15, y - 26), GOLD.lightened(0.3), 3.0)
			ci.draw_line(Vector2(cx + 12, y - 20), Vector2(cx + 19, y - 28), INK, 10.0)
		"aquarium":
			_aquarium(ci, R, r, t)
		"hammock":
			leg(ci, x + 3, y - 21, 69, WALNUT)
			leg(ci, x + w - 9, y - 21, 69, WALNUT)
			b(ci, x + 15, e - 6, w - 30, 6, Color(0, 0, 0, 0.18))
			var sw := sin(t * 0.9) * 2.0
			var step := (w - 24) / 15.0
			for i in 15:
				var arc := sin(float(i) / 14.0 * PI)
				var yy := y - 9 + arc * (24.0 + sw)
				var c: Color = [Color("d8543a"), CREAM, Color("2f9aa0"), Color("e9c46a")][i % 4]
				b(ci, x + 9 + i * step, yy, step + 1, 24, c)
				b(ci, x + 9 + i * step, yy + 21, step + 1, 4.5, c.darkened(0.35))
			b(ci, x + 24, y + 2 + sw, 27, 13.5, CREAM)
		"altar":
			_altar(ci, R, t)
		"pew":
			var c := Color("7a4826")
			b(ci, x + 3, e - 6, w, 8, Color(0, 0, 0, 0.26))
			b(ci, x + 3, y + 3, w - 6, 18, c.lightened(0.1)) # seat
			b(ci, x + 6, y + 6, w - 12, 9, Color("7a1c2c")) # cushion
			b(ci, x + 3, y + 13.5, w - 6, 28.5, c) # back, toward us
			b(ci, x + 3, y + 13.5, w - 6, 4.5, c.lightened(0.25))
			for i in r.size.x * 2:
				b(ci, x + 9 + i * 24, y + 22.5, 13.5, 15, c.darkened(0.28))
				b(ci, x + 10.5 + i * 24, y + 24, 10.5, 12, c.darkened(0.1))
			for s: float in [x, x + w - 7.5]:
				b(ci, s, y, 7.5, 45, c.darkened(0.2))
				b(ci, s, y - 1.5, 7.5, 4.5, c.lightened(0.3))
		"shrine":
			if theme == "wall":
				_memorial(ci, R, t)
			else:
				for i in r.size.y * 3: # tiers of votive lights
					var yy := y - 9 + i * 15.0
					b(ci, x + 3, yy + 9, w - 6, 9, Color("3a2a22"))
					b(ci, x + 3, yy + 9, w - 6, 1.5, GOLD)
					for k in 4:
						var lit := (i * 7 + k * 5) % 6 != 0
						var c := Color(1.5, 0.3, 0.2) if (i + k) % 3 else Color(0.4, 0.6, 1.5)
						b(ci, x + 6 + k * 9.6, yy + 1.5, 6, 7.5, c if lit else c.darkened(0.65))
						if lit:
							flame(ci, x + 9 + k * 9.6, yy + 3, t + i + k * 0.7, 0.5)
		"organ":
			block(ci, Rect2(x, y, w, 36), 30, WALNUT.lightened(0.15), WALNUT)
			var n := int(w / 12.0)
			for i in n:
				var h := 57.0 + 30.0 * absf(float(i) / (n - 1) - 0.5) * 2.0
				var px := x + 3 + i * (w - 6) / n
				b(ci, px, y - 24 - h, 9, h, Color("c8a24c"))
				b(ci, px, y - 24 - h, 3, h, Color("f6dc92"))
				b(ci, px + 7.5, y - 24 - h, 1.5, h, Color("7a5a20"))
				b(ci, px + 1.5, y - 36, 6, 6, INK)
			b(ci, x + 9, y - 21, w - 18, 7.5, Color("f8f4ea"))
			for i in int((w - 18) / 6.0):
				b(ci, x + 13 + i * 6, y - 21, 2.25, 4.5, INK)
			panels(ci, x, e - 39, w, 24, 3, WALNUT)
		"font":
			b(ci, x + 6, e - 9, 39, 9, Color(0, 0, 0, 0.25))
			b(ci, x + 13.5, e - 15, 21, 9, Color("a89c88"))
			b(ci, x + 18, e - 36, 12, 24, Color("c8bda8"))
			b(ci, x + 6, e - 51, 36, 18, Color("d8cdb8"))
			b(ci, x + 6, e - 51, 36, 3, Color("f4ecdc"))
			b(ci, x + 10.5, e - 48, 27, 6, Color("5aa0b8"))
			b(ci, x + 13.5 + fposmod(t * 4.0, 15.0), e - 46.5, 6, 1.5, Color("cdf0ff"))
		"confessional":
			var c := Color("5a3018")
			block(ci, Rect2(x, y + 24, w, e - y - 30), 90, c.lightened(0.15), c)
			var fy := e - 96
			b(ci, x + 6, fy + 9, w - 12, 78, c.darkened(0.45))
			for i in 7:
				b(ci, x + 7.5 + i * 5, fy + 9, 3.5, 78, Color("7a1c2c").lightened(0.08 * (i % 2)))
			b(ci, x + 3, fy + 3, w - 6, 6, GOLD)
			b(ci, cx - 1.5, fy - 12, 3, 13.5, GOLD)
			b(ci, cx - 4.5, fy - 9, 9, 3, GOLD)
		"lilies":
			b(ci, cx - 9, e - 9, 24, 6, Color(0, 0, 0, 0.22))
			b(ci, cx - 7.5, e - 27, 15, 21, Color("c8a24c"))
			b(ci, cx - 6, e - 27, 3, 21, Color("f6dc92"))
			flowers(ci, cx, e - 39, ["fbf6ea", "f8e4ec", "fbf6ea"], 12, 16)
		"wreath":
			ci.draw_line(Vector2(cx, y - 24), Vector2(cx - 12, e - 6), Color("3a2a20"), 3.0)
			ci.draw_line(Vector2(cx, y - 24), Vector2(cx + 12, e - 6), Color("3a2a20"), 3.0)
			for i in 28:
				var a := TAU * i / 14.0 + (0.2 if i >= 14 else 0.0)
				var p := Vector2(cx + cos(a) * 18, y - 9 + sin(a) * 18)
				if i < 14:
					b(ci, p.x - 6, p.y - 6, 12, 12, Color("2f5a30"))
				else:
					b(ci, p.x - 3, p.y - 3, 7, 7, [Color("fbf6ea"), Color("c8324a"), Color("f0a8b8")][i % 3] as Color)
			b(ci, x + 4.5, y - 3, w - 9, 9, Color("7a1c2c"))
			b(ci, x + 10.5, y, w - 21, 1.5, GOLD)
		"candelabra":
			b(ci, cx - 9, e - 9, 21, 6, Color(0, 0, 0, 0.2))
			b(ci, cx - 7.5, e - 12, 15, 6, GOLD)
			b(ci, cx - 1.5, e - 57, 3, 48, GOLD)
			b(ci, cx - 15, e - 57, 30, 3, GOLD)
			for i in 3:
				candle(ci, cx - 13.5 + i * 13.5, e - 57 - (6 if i == 1 else 0), 12, t + i * 1.3)
		"coffin":
			_coffin(ci, R)
		"lectern":
			b(ci, cx - 9, e - 9, 24, 6, Color(0, 0, 0, 0.22))
			b(ci, cx - 9, e - 13.5, 18, 6, WALNUT)
			b(ci, cx - 3, e - 42, 6, 30, WALNUT.lightened(0.1))
			b(ci, cx - 16.5, e - 57, 33, 18, WALNUT.lightened(0.2))
			b(ci, cx - 13.5, e - 55.5, 13, 13.5, CREAM)
			b(ci, cx + 0.5, e - 55.5, 13, 13.5, Color("e8dcc0"))
			for i in 3:
				b(ci, cx - 11, e - 52.5 + i * 3.5, 9, 1, Color("6a6458"))
			b(ci, cx + 9, e - 63, 1.5, 12, Color("f8f8f0"))
		"booth":
			_booth(ci, R, r)
		"goal":
			_goal(ci, R)
		"bench":
			var c := Color("2f5f8a")
			b(ci, x + 3, e - 6, w, 7, Color(0, 0, 0, 0.25))
			b(ci, x + 3, y - 6, w - 6, 18, c)
			b(ci, x + 3, y - 7.5, w - 6, 3, c.lightened(0.35))
			b(ci, x + 3, y + 13.5, w - 6, 13.5, c.lightened(0.15))
			b(ci, x + 3, y + 27, w - 6, 4.5, c.darkened(0.4))
			for i in r.size.x + 1:
				b(ci, x + 6 + i * (w - 18) / r.size.x, y + 30, 6, 12, Color("9aa2a8"))
			b(ci, x + 12, y + 9, 15, 12, Color("d8432e"))
			b(ci, x + w - 36, y + 7.5, 7.5, 13.5, Color("e8eef2"))
		"dumpster":
			block(ci, Rect2(x + 3, y + 3, w - 6, 39), 36, Color("2c5a40"), Color("356b4c"))
			b(ci, x + 3, y - 33, w - 6, 24, Color("23272a"))
			b(ci, x + 3, y - 33, w - 6, 3, Color("4a5054"))
			b(ci, cx - 1, y - 33, 2, 24, Color("4a5054"))
			for i in 3:
				b(ci, x + 12 + i * (w - 27) / 2.0, e - 39, 3, 30, Color("264e38"))
			b(ci, x + 18, e - 33, 24, 10.5, Color("d8cdb0", 0.8))
			b(ci, x + 21, e - 30, 15, 1.5, INK)
			b(ci, x + w - 27, y - 40, 15, 12, Color("33343a")) # an overfull bag
			b(ci, x + w - 24, y - 42, 6, 3, Color("5a5c64"))
			for i in 4:
				b(ci, x + 6 + i * 21, e - 15 + (i % 2) * 3, 6, 6, Color("7a4a2a", 0.7))
		"barrels":
			for j in r.size.y:
				for i in r.size.x:
					var bx := x + i * TS + 24
					var by := y + j * TS + 42
					var c: Color = [Color("8a4a2c"), Color("40606c")][(i + j) % 2]
					b(ci, bx - 13.5, by - 3, 33, 6, Color(0, 0, 0, 0.25))
					b(ci, bx - 15, by - 36, 30, 36, c)
					b(ci, bx - 15, by - 36, 4.5, 36, c.lightened(0.25))
					b(ci, bx + 9, by - 36, 6, 36, c.darkened(0.3))
					for k in 3:
						b(ci, bx - 15, by - 34.5 + k * 13.5, 30, 3, c.darkened(0.35))
					b(ci, bx - 13.5, by - 42, 27, 9, c.darkened(0.2))
					if theme == "alley" and i + j == 0: # a fire to warm your hands
						b(ci, bx - 10.5, by - 40.5, 21, 6, Color(1.6, 0.6, 0.15))
						for k in 4:
							flame(ci, bx - 9 + k * 6, by - 37, t + k * 0.8, 1.4 + 0.7 * absf(sin(t * 3.3 + k * 1.9)))
						steam(ci, bx, by - 62, t, 3)
		"fence":
			b(ci, x, e - 6, w, 6, Color(0, 0, 0, 0.25))
			for i in int(w / 12.0):
				var c := Color("7a5c3e").lightened((RoomShell.hsh(i, r.position.x, 3) - 0.5) * 0.2)
				b(ci, x + i * 12, e - 60 - (i % 3) * 3, 10.5, 57 + (i % 3) * 3, c)
				b(ci, x + i * 12, e - 60 - (i % 3) * 3, 1.5, 57, c.lightened(0.2))
			b(ci, x, e - 48, w, 4.5, Color("5a4028"))
			b(ci, x, e - 18, w, 4.5, Color("5a4028"))
		_:
			return false
	return true


# ---------- bigger pieces ----------
static func _counter(ci: CanvasItem, R: Rect2, r: Rect2i, t: float, theme: String) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var c := Color("7d9a86") if theme != "apartment" else Color("8a5a38")
	block(ci, Rect2(x + 1, y, w - 2, 42), 24, Color("d9a868"), c)
	panels(ci, x + 1, R.end.y - 30, w - 2, 21, r.size.x * 2, c)
	if theme == "apartment": # a hot plate and a kettle
		b(ci, x + 9, y - 13.5, 27, 18, Color("3a3a40"))
		for i in 2:
			b(ci, x + 12 + i * 12, y - 10.5, 9, 9, Color("1c1c20"))
		b(ci, x + 13.5, y - 25.5, 13.5, 13.5, Color("c8ccd0"))
		b(ci, x + 13.5, y - 27, 13.5, 3, Color.WHITE)
		b(ci, x + 27, y - 22.5, 6, 3, Color("4a3020"))
		steam(ci, x + 19, y - 28, t)
		return
	for i in r.size.x:
		var ox := x + i * TS
		match (i + r.position.x) % 4:
			0: # tomatoes on a board
				b(ci, ox + 6, y - 13.5, 36, 24, Color("a8703a"))
				b(ci, ox + 6, y + 9, 36, 3, Color("6b3f22"))
				for k in 5:
					var q := Vector2(ox + 9 + (k % 3) * 9, y - 10.5 + (k / 3) * 9)
					b(ci, q.x, q.y, 7.5, 7.5, Color("d63a26"))
					b(ci, q.x + 1.5, q.y + 1.5, 3, 1.5, Color("ff8a6a"))
					b(ci, q.x + 3, q.y - 1.5, 3, 1.5, Color("3f7a3a"))
				b(ci, ox + 30, y, 10.5, 3, Color("dfe5e8"))
				b(ci, ox + 25.5, y, 4.5, 3, INK)
			1: # fresh pasta drying
				for k in 6:
					b(ci, ox + 6 + k * 6, y - 15 + (k % 2) * 3, 4.5, 19.5, Color("f0d68a"))
					b(ci, ox + 7.5 + k * 6, y - 15 + (k % 2) * 3, 1.5, 19.5, Color("d8b45e"))
				b(ci, ox + 4.5, y - 16.5, 39, 3, Color("8a5228"))
				b(ci, ox + 9, y + 6, 18, 3, Color(1, 1, 1, 0.6))
			2: # bread and a bowl
				b(ci, ox + 4.5, y - 12, 25.5, 12, Color("c47f36"))
				b(ci, ox + 7.5, y - 15, 19.5, 4.5, Color("e0a052"))
				for k in 3:
					b(ci, ox + 9 + k * 6, y - 13.5, 3, 6, Color("f3d9a0"))
				b(ci, ox + 31.5, y - 10.5, 13.5, 10.5, Color("3f7f9a"))
				b(ci, ox + 31.5, y - 12, 13.5, 3, Color("f8f4ea"))
			_: # oil, vinegar, basil
				bottle(ci, ox + 10, y + 3, Color("9aa33a"), 21)
				bottle(ci, ox + 19, y + 4.5, Color("5a1c1c"), 18)
				b(ci, ox + 28.5, y - 7.5, 13.5, 12, Color("c4633a"))
				b(ci, ox + 25.5, y - 21, 19.5, 13.5, Color("4a9440"))
				b(ci, ox + 28.5, y - 24, 9, 6, Color("6cb85a"))
				b(ci, ox + 36, y - 18, 6, 4.5, Color("6cb85a"))


static func _stove(ci: CanvasItem, R: Rect2, r: Rect2i, t: float) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var e := R.end.y
	var c := Color("e6dcc6")
	block(ci, Rect2(x + 1, y, w - 2, 42), 27, Color("34343a"), c)
	b(ci, x + 1, y - 36, w - 2, 12, c)
	b(ci, x + 1, y - 37.5, w - 2, 3, Color.WHITE)
	for i in r.size.x * 2:
		b(ci, x + 13.5 + i * 24, y - 33, 6, 6, Color("b8322a"))
	for i in r.size.x: # ovens with a warm window
		var ox := x + i * TS
		b(ci, ox + 6, e - 27, 36, 19.5, Color("c9bda2"))
		b(ci, ox + 10.5, e - 21, 27, 10.5, Color("3a1a10"))
		b(ci, ox + 12, e - 18, 24, 6, Color(1.5, 0.62, 0.2, 0.75 + 0.15 * sin(t * 5.0 + i)))
		b(ci, ox + 9, e - 25.5, 30, 2.25, Color("9aa2a8"))
		for k in 5:
			b(ci, ox + 12 + k * 5.4, y - 1.5, 3, 3, Color(0.5, 0.9, 2.0, 0.9)) # gas flame
		match i % 3:
			0: # the big sauce pot
				b(ci, ox + 9, y - 25.5, 30, 24, Color("b8bec4"))
				b(ci, ox + 9, y - 25.5, 6, 24, Color("e4e8ec"))
				b(ci, ox + 33, y - 25.5, 6, 24, Color("868e96"))
				b(ci, ox + 7.5, y - 28.5, 33, 4.5, Color("dfe4e8"))
				b(ci, ox + 10.5, y - 28.5, 27, 3, Color("c4321e"))
				b(ci, ox + 15 + fposmod(t * 6.0, 15.0), y - 28.5, 3, 1.5, Color("ff8a5a"))
				b(ci, ox + 28.5 + sin(t * 1.8) * 4.0, y - 43.5, 3, 16.5, Color("a8703a"))
				steam(ci, ox + 22, y - 32, t, 4)
			1: # pan with sizzling garlic
				b(ci, ox + 7.5, y - 10.5, 28.5, 10.5, Color("26262a"))
				b(ci, ox + 9, y - 12, 25.5, 6, Color("8a5a1c"))
				b(ci, ox + 36, y - 9, 12, 3, INK)
				for k in 4:
					b(ci, ox + 12 + k * 6, y - 11.5 + sin(t * 14.0 + k * 2.0), 3, 3, Color("f6e6b0"))
			_: # copper pot
				b(ci, ox + 10.5, y - 19.5, 25.5, 18, Color("c06a34"))
				b(ci, ox + 10.5, y - 19.5, 4.5, 18, Color("f0a468"))
				b(ci, ox + 9, y - 22.5, 28.5, 4.5, Color("d98a4e"))
				b(ci, ox + 21, y - 25.5, 4.5, 3, INK)
				steam(ci, ox + 23, y - 26, t, 2)


static func _fireplace(ci: CanvasItem, R: Rect2, t: float, theme: String) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var c := Color("a49a8c") if theme != "mansion" else Color("e4ded2")
	block(ci, Rect2(x, y, w, 24), 78, c.lightened(0.1), c)
	b(ci, x - 4.5, y - 57, w + 9, 7.5, c.lightened(0.2))
	b(ci, x - 4.5, y - 51, w + 9, 1.5, c.darkened(0.4))
	for j in 6: # stone joints
		b(ci, x, y - 42 + j * 12, w, 1.5, c.darkened(0.16))
	b(ci, x + 13.5, y - 27, w - 27, 51, Color("1c0f0c"))
	b(ci, x + 13.5, y - 30, w - 27, 3, c.lightened(0.3))
	b(ci, x + 18, y - 24, w - 36, 45, Color(0.7, 0.2, 0.08, 0.5))
	b(ci, x + 21, y + 13.5, w - 42, 6, Color("5a3018"))
	b(ci, x + 25.5, y + 7.5, w - 51, 6, Color("7a4424"))
	for i in int((w - 45) / 7.5):
		flame(ci, x + 27 + i * 7.5, y + 12, t + i * 0.7, 1.3 + 0.8 * absf(sin(t * 3.0 + i * 1.7)))
	b(ci, x + 6, y + 21, w - 12, 9, Color("5a5148")) # hearth
	candle(ci, x + 12, y - 57, 12, t + 1.0)
	candle(ci, x + w - 12, y - 57, 12, t + 2.0)
	b(ci, x + w / 2 - 9, y - 72, 18, 15, WALNUT) # mantel clock
	b(ci, x + w / 2 - 6, y - 69, 12, 10.5, CREAM)
	b(ci, x + w / 2 - 0.75, y - 67.5, 1.5, 5, INK)


static func _table(ci: CanvasItem, R: Rect2, theme: String) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var d := R.size.y
	if theme == "beach":
		block(ci, Rect2(x + 6, y + 9, w - 12, d - 15), 18, Color("d8c49a"), Color("a88a5c"))
		b(ci, x + 18, y + 3, 18, 10.5, Color("f8f0e0"))
		b(ci, x + 21, y, 10.5, 6, Color("f0b8a0")) # a conch
		glass(ci, x + w - 24, y + 15, Color("f0903a"))
		return
	b(ci, x + 9, R.end.y - 6, w - 6, 9, Color(0.03, 0.01, 0.03, 0.28))
	leg(ci, x + 6, R.end.y - 21, 21, WALNUT)
	leg(ci, x + w - 12, R.end.y - 21, 21, WALNUT)
	var top := y - 18
	var rows := int(ceilf((d - 6) / 9.0))
	for j in rows: # a red checked cloth that hangs over the front
		for i in int(ceilf(w / 9.0)):
			var cc: Color = [Color("f8efe0"), Color("dc7a66"), Color("bf3a2a")][(i % 2) + (j % 2)]
			b(ci, x + i * 9, top + j * 9, minf(9, w - i * 9), 9, cc)
	var fy := top + rows * 9.0
	for i in int(ceilf(w / 9.0)):
		b(ci, x + i * 9, fy, minf(9, w - i * 9), 13.5 - (i % 2) * 1.5, Color("cfc0ac") if i % 2 == 0 else Color("8f2a20"))
	b(ci, x, fy, w, 1.5, Color(0, 0, 0, 0.3))
	# flour, dough, a rolling pin, wine and Nonna's bowl
	b(ci, x + 12, top + 15, 63, 45, Color("a8703a"))
	b(ci, x + 12, top + 58.5, 63, 3, Color("6b3f22"))
	b(ci, x + 18, top + 21, 48, 30, Color(1, 1, 1, 0.45))
	b(ci, x + 24, top + 22.5, 27, 18, Color("f4e2b4"))
	b(ci, x + 27, top + 19.5, 19.5, 6, Color("fff4d4"))
	b(ci, x + 33, top + 46.5, 36, 6, Color("c88a4c"))
	b(ci, x + 27, top + 48, 48, 3, Color("8a5228"))
	var bx := x + w - 72
	for i in 5:
		b(ci, bx + 3 + i * 6, top + 18 + (i % 2) * 3, 7.5, 9, [Color("d63a26"), Color("e8b83a"), Color("6cb85a")][i % 3] as Color)
	b(ci, bx, top + 25.5, 36, 16.5, Color("f8f4ea"))
	b(ci, bx + 3, top + 39, 30, 6, Color("a8b4b8"))
	b(ci, bx, top + 30, 36, 3, Color("3f7f9a"))
	bottle(ci, x + w - 21, top + 45, Color("2f5a30"), 27)
	glass(ci, x + w - 33, top + 57)
	glass(ci, x + w - 90, top + 21)


static func _feast(ci: CanvasItem, R: Rect2, t: float) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var d := R.size.y
	var h := 21.0
	b(ci, x + 6, R.end.y - 6, w, 9, Color(0.03, 0.01, 0.03, 0.3))
	var cloth := Color("faf3e4")
	b(ci, x, y - h, w, d - 6, cloth)
	b(ci, x, R.end.y - h - 6, w, h + 1.5, cloth.darkened(0.2))
	for i in int(w / 12.0): # folds and a lace edge
		b(ci, x + i * 12 + 3, R.end.y - h - 4.5, 3, h - 1.5, cloth.darkened(0.3))
		b(ci, x + i * 12, R.end.y - 7.5, 6, 4.5, cloth)
	b(ci, x, R.end.y - h - 6, w, 1.5, cloth.darkened(0.35))
	var top := y - h
	var ry := top + d * 0.36
	b(ci, x + 15, ry, w - 30, 16.5, Color("a8322a")) # runner
	b(ci, x + 15, ry, w - 30, 1.5, GOLD)
	b(ci, x + 15, ry + 15, w - 30, 1.5, GOLD)
	var foods := [Color("d8742e"), Color("c4321e"), Color("e8c86a"), Color("8a5a2a")]
	for i in int(w / 48.0):
		plate(ci, x + 24 + i * 48, top + 13.5, foods[i % 4])
		plate(ci, x + 24 + i * 48, top + d - 21, foods[(i + 2) % 4])
		glass(ci, x + 39 + i * 48, top + 16)
		glass(ci, x + 39 + i * 48, top + d - 16, Color("8a1c2c") if i % 3 else Color("e8d8a0"))
	var my := ry + 7.5
	for s: float in [0.12, 0.88]: # candlesticks
		b(ci, x + w * s - 4.5, my, 9, 4.5, GOLD)
		candle(ci, x + w * s, my + 1.5, 24, t + s * 9.0)
	var cx := x + w * 0.5 # the lasagna, the roast, the bread, the wine
	b(ci, cx - 30, my - 12, 60, 27, Color("4a6a7a"))
	b(ci, cx - 27, my - 12, 54, 21, Color("d8742e"))
	for i in 6:
		b(ci, cx - 25.5 + i * 9, my - 10.5 + (i % 2) * 9, 7.5, 6, Color("f6dc92") if i % 3 else Color("b8321e"))
	steam(ci, cx - 9, my - 15, t, 4)
	steam(ci, cx + 12, my - 15, t + 0.5, 3)
	var qx := x + w * 0.27
	b(ci, qx - 21, my - 6, 42, 15, Color("dfe4e8"))
	b(ci, qx - 15, my - 15, 30, 18, Color("9a4a1e"))
	b(ci, qx - 12, my - 15, 24, 4.5, Color("d88a4a"))
	b(ci, qx + 15, my - 9, 7.5, 4.5, CREAM)
	qx = x + w * 0.73
	b(ci, qx - 21, my - 4.5, 42, 12, Color("8a5a34"))
	for i in 4:
		b(ci, qx - 18 + i * 9, my - 9, 7.5, 10.5, Color("d89a4a"))
		b(ci, qx - 18 + i * 9, my - 9, 7.5, 3, Color("f3d09a"))
	bottle(ci, x + w * 0.4, my + 7.5, Color("2f5a30"), 27)
	bottle(ci, x + w * 0.61, my + 7.5, Color("4a1420"), 27)


static func _produce(ci: CanvasItem, R: Rect2) -> void:
	var goods := [["d63a26", "ff8a6a"], ["6a9a3a", "a8d068"], ["e8b83a", "ffe08a"], ["5a2c5a", "9a5a9a"]]
	b(ci, R.position.x + 6, R.end.y - 6, R.size.x - 3, 9, Color(0, 0, 0, 0.25))
	var k := 0
	for j in int(R.size.y / TS):
		for i in int(R.size.x / TS):
			var x := R.position.x + i * TS + 3
			var y := R.position.y + j * TS
			var g: Array = goods[k % 4]
			var c := Color("b8854a")
			b(ci, x, y - 6, 42, 33, c.darkened(0.45))
			for q in 12:
				var p := Vector2(x + 3 + (q % 4) * 9.5 + (3 if (q / 4) % 2 else 0), y - 7.5 + (q / 4) * 9.0)
				b(ci, p.x, p.y, 8, 9, Color(str(g[0])))
				b(ci, p.x + 1.5, p.y + 1.5, 3, 3, Color(str(g[1])))
			for s in 2:
				b(ci, x, y + 22.5 + s * 10.5, 42, 9, c)
				b(ci, x, y + 22.5 + s * 10.5, 42, 1.5, c.lightened(0.25))
			b(ci, x, y - 7.5, 3, 48, c.lightened(0.1))
			b(ci, x + 39, y - 7.5, 3, 48, c.darkened(0.2))
			k += 1


static func _crates(ci: CanvasItem, R: Rect2, r: Rect2i) -> void:
	b(ci, R.position.x + 6, R.end.y - 6, R.size.x - 3, 9, Color(0, 0, 0, 0.28))
	for j in r.size.y:
		for i in r.size.x:
			var v := RoomShell.hsh(i + r.position.x, j + r.position.y, 21)
			var h := 27.0 + floorf(v * 3.0) * 9.0
			var x := R.position.x + i * TS + 3
			var y := R.position.y + j * TS + 3
			var c := Color("b08850").lightened((v - 0.5) * 0.22)
			block(ci, Rect2(x, y, 42, 39), h, c.lightened(0.12), c.darkened(0.12), false)
			b(ci, x + 18, y - h, 6, 39, Color("e4d2a0"))
			b(ci, x + 18, y + 39 - h, 6, 10.5, Color("c4b078"))
			for k in 2:
				b(ci, x, y + 46.5 - h + k * 12, 42, 1.5, c.darkened(0.4))
			if v > 0.45:
				b(ci, x + 27, y + 45 - h, 12, 9, CREAM)
				b(ci, x + 28.5, y + 48 - h, 7.5, 1.5, INK)


static func _shelf(ci: CanvasItem, R: Rect2, theme: String) -> void:
	var x := R.position.x
	var w := R.size.x
	var e := R.end.y
	var c := WALNUT
	if R.size.y > R.size.x: # standing along a side wall
		block(ci, Rect2(x + 3, R.position.y, w - 9, R.size.y - 6), 66, c.lightened(0.15), c)
		var fy := e - 72
		b(ci, x + 6, fy + 3, w - 15, 60, c.darkened(0.5))
		for j in 3:
			for i in 3:
				var v := RoomShell.hsh(i, j, int(x))
				b(ci, x + 7.5 + i * 10.5, fy + 9 + j * 19.5, 9, 12, Color.from_hsv(0.03 + v * 0.13, 0.7, 0.55 + v * 0.35))
				b(ci, x + 7.5 + i * 10.5, fy + 7.5 + j * 19.5, 9, 3, Color("d8d0c0"))
			b(ci, x + 6, fy + 21 + j * 19.5, w - 15, 3, c.lightened(0.2))
		for i in int((R.size.y - 12) / 24.0): # baskets on top
			b(ci, x + 9, R.position.y - 63 + i * 24, 24, 15, Color("b8854a") if i % 2 else Color("8a5a34"))
			b(ci, x + 9, R.position.y - 63 + i * 24, 24, 3, Color("d8b07a"))
		return
	var h := 87.0
	block(ci, Rect2(x + 2, e - 27, w - 4, 21), h, c.lightened(0.15), c)
	var top := e - 6 - h
	b(ci, x + 6, top + 4.5, w - 12, h - 10.5, c.darkened(0.55))
	match theme:
		"nonna", "sunday": # the good china behind glass
			for j in 3:
				for i in int((w - 15) / 13.5):
					var p := Vector2(x + 13.5 + i * 13.5, top + 16.5 + j * 21)
					if (i + j) % 3 == 0:
						b(ci, p.x - 3, p.y - 3, 7.5, 9, Color("cfe4ec"))
						b(ci, p.x - 3, p.y - 3, 1.5, 9, Color.WHITE)
					else:
						b(ci, p.x - 4.5, p.y - 6, 10.5, 12, Color("f8f4ea"))
						b(ci, p.x - 1.5, p.y - 3, 4.5, 6, Color("3f7fa8") if j % 2 else Color("c8452e"))
				b(ci, x + 6, top + 24 + j * 21, w - 12, 3, c.lightened(0.22))
			b(ci, x + w / 2 - 1.5, top + 4.5, 3, 63, c)
			panels(ci, x + 6, e - 27, w - 12, 18, 2, c)
		"stadium":
			for j in 2:
				for i in int((w - 12) / 21.0):
					var p := Vector2(x + 16 + i * 21, top + 34 + j * 36)
					b(ci, p.x - 4.5, p.y - 3, 9, 4.5, Color("3a2a20"))
					b(ci, p.x - 1.5, p.y - 9, 3, 6, GOLD)
					b(ci, p.x - 6, p.y - 21, 12, 12, GOLD)
					b(ci, p.x - 6, p.y - 21, 3, 12, Color("fff2c4"))
				b(ci, x + 6, top + 36 + j * 36, w - 12, 3, c.lightened(0.22))
		_:
			for j in 4:
				var px := x + 8.0
				var i := 0
				while px < x + w - 18:
					var v := RoomShell.hsh(i, j, int(x) + 3)
					var bw := 4.5 + floorf(v * 3.0) * 1.5
					var bh := 10.5 + floorf(v * 4.0) * 1.5
					if v > 0.86:
						b(ci, px, top + 16.5 + j * 19.5, 9, 6, GOLD)
						px += 12
					else:
						var cc: Color = [Color("8a2a2a"), Color("2f5a4a"), Color("2a4668"), Color("a8783a"), Color("5a3a5a")][int(v * 25.0) % 5]
						b(ci, px, top + 22.5 + j * 19.5 - bh, bw, bh, cc)
						b(ci, px, top + 25.5 + j * 19.5 - bh, bw, 1.5, GOLD)
						b(ci, px, top + 22.5 + j * 19.5 - bh, 1, bh, cc.lightened(0.3))
						px += bw + 0.75
					i += 1
				b(ci, x + 6, top + 22.5 + j * 19.5, w - 12, 3, c.lightened(0.22))


static func _bed(ci: CanvasItem, R: Rect2, theme: String) -> void:
	var x := R.position.x + 3
	var y := R.position.y
	var w := R.size.x - 6
	var e := R.end.y - 3
	var quilt := Color("3f6480")
	var frame := OAK.darkened(0.2)
	if theme == "mansion":
		quilt = Color("7a1c34")
		frame = WALNUT
	elif theme == "beach":
		quilt = Color("5aa8b0")
		frame = Color("d8cdb4")
	b(ci, x + 4, e - 4, w + 2, 8, Color(0, 0, 0, 0.28))
	b(ci, x, y - 42, w, 51, frame) # headboard
	b(ci, x, y - 45, w, 4.5, frame.lightened(0.3))
	panels(ci, x + 3, y - 39, w - 6, 27, maxi(2, int(w / 36.0)), frame, frame)
	b(ci, x, y - 12, w, e - y - 3, Color("f4efe4"))
	var pw := (w - 12) / 2 - 3
	for i in 2:
		b(ci, x + 6 + i * (pw + 6), y - 9, pw, 18, Color.WHITE)
		b(ci, x + 6 + i * (pw + 6), y + 6, pw, 3, Color("cfc8ba"))
	b(ci, x - 1.5, y + 15, w + 3, e - y - 30, quilt)
	b(ci, x - 1.5, y + 13.5, w + 3, 7.5, quilt.lightened(0.45))
	for j in int((e - y - 42) / 15.0): # quilting
		for i in int((w - 9) / 15.0):
			b(ci, x + 4.5 + i * 15 + (6 if j % 2 else 0), y + 27 + j * 15, 4.5, 4.5, quilt.lightened(0.22) if (i + j) % 2 else GOLD)
	b(ci, x - 1.5, e - 18, w + 3, 13.5, quilt.darkened(0.35))
	b(ci, x, e - 6, w, 6, frame.darkened(0.3))
	if theme == "mansion": # four posts
		for px: float in [x - 3, x + w - 4.5]:
			for py: float in [y + 6, e]:
				b(ci, px, py - 93, 7.5, 93, WALNUT.lightened(0.1))
				b(ci, px, py - 93, 2, 93, WALNUT.lightened(0.4))
				b(ci, px - 1.5, py - 99, 10.5, 7.5, GOLD)
	elif theme == "apartment":
		b(ci, x + w - 24, e - 33, 27, 15, Color("2a2a34")) # the jacket you threw there
		b(ci, x + w - 24, e - 33, 27, 3, Color("4a4a58"))


static func _couch(ci: CanvasItem, R: Rect2, theme: String) -> void:
	var x := R.position.x + 2
	var y := R.position.y
	var w := R.size.x - 4
	var e := R.end.y - 5
	var c: Color = {"mansion": Color("23594e"), "beach": Color("f0e6d0"), "hideout": Color("6a5a3a")}.get(theme, Color("7a3a34"))
	b(ci, x + 4, e - 3, w, 8, Color(0, 0, 0, 0.28))
	b(ci, x, y - 24, w, 36, c.darkened(0.12)) # back
	b(ci, x, y - 27, w, 4.5, c.lightened(0.25))
	var n := maxi(1, int(R.size.x / TS))
	for i in n:
		var cw := (w - 18) / n
		var ox := x + 9 + i * cw
		b(ci, ox + 1, y - 18, cw - 2, 21, c)
		if theme == "mansion":
			for k in 2:
				b(ci, ox + cw * (0.33 + 0.33 * k), y - 9, 3, 3, GOLD)
		b(ci, ox + 1, y + 3, cw - 2, 18, c.lightened(0.14))
		b(ci, ox + 1, y + 3, cw - 2, 1.5, c.lightened(0.35))
	b(ci, x + 6, y + 21, w - 12, e - y - 21, c.darkened(0.3))
	for s: float in [x, x + w - 10.5]:
		b(ci, s, y - 9, 10.5, e - y + 9, c.darkened(0.05))
		b(ci, s, y - 12, 10.5, 9, c.lightened(0.25))
		b(ci, s, e - 6, 10.5, 6, INK)
	if n > 1:
		var pc: Color = {"beach": Color("2f9aa0")}.get(theme, GOLD)
		b(ci, x + 13.5, y - 12, 16.5, 16.5, pc)
		b(ci, x + 13.5, y - 12, 16.5, 3, pc.lightened(0.3))
		b(ci, x + w - 45, y - 24, 24, 27, Color("c8a878")) # a crocheted throw
		for i in 4:
			b(ci, x + w - 45, y - 19.5 + i * 6, 24, 2.25, Color("a8402e") if i % 2 else Color("3f7f7a"))


static func _jukebox(ci: CanvasItem, R: Rect2, t: float) -> void:
	var x := R.position.x
	var e := R.end.y - 6
	var h1 := fposmod(t * 0.12, 1.0)
	b(ci, x + 6, e - 3, 42, 8, Color(0, 0, 0, 0.28))
	b(ci, x + 4.5, e - 81, 39, 81, Color("7a3a1c"))
	b(ci, x + 9, e - 87, 30, 9, Color("7a3a1c"))
	for i in 12: # bubbling neon tubes
		var c := Color.from_hsv(fposmod(h1 + i * 0.04, 1.0), 0.75, 1.5)
		b(ci, x + 6, e - 78 + i * 6, 4.5, 6, c)
		b(ci, x + 37.5, e - 78 + i * 6, 4.5, 6, c)
	b(ci, x + 10.5, e - 84, 27, 4.5, Color.from_hsv(h1, 0.7, 1.6))
	b(ci, x + 13.5, e - 75, 21, 24, Color("ffe9b0"))
	b(ci, x + 16.5, e - 69, 15, 6, INK)
	b(ci, x + 16.5 + fposmod(t * 6.0, 9.0), e - 67.5, 6, 3, Color("6a6a72"))
	b(ci, x + 13.5, e - 45, 21, 36, Color("4a2010"))
	for i in 5:
		b(ci, x + 15 + i * 4, e - 43.5, 1.5, 33, GOLD)
	if R.size.x < 100:
		return
	var gx := x + 60 # a gumball machine and a cigarette machine
	b(ci, gx, e - 21, 21, 21, Color("c8322a"))
	b(ci, gx + 6, e - 18, 9, 6, Color("d8dce0"))
	b(ci, gx - 1.5, e - 48, 24, 27, Color("dfeef4", 0.55))
	for i in 12:
		b(ci, gx + 1.5 + (i % 4) * 5, e - 28 - (i / 4) * 5, 4.5, 4.5, Color.from_hsv(float(i * 5 % 12) / 12.0, 0.7, 0.95))
	b(ci, gx, e - 52.5, 21, 6, Color("c8322a"))
	var vx := x + 99
	b(ci, vx, e - 75, 39, 75, Color("3f6f7a"))
	b(ci, vx, e - 75, 4.5, 75, Color("6fa0aa"))
	b(ci, vx + 4.5, e - 70.5, 30, 12, Color(1.4, 1.2, 0.7))
	b(ci, vx + 9, e - 66, 21, 3, Color("a8322a"))
	for i in 5:
		b(ci, vx + 6 + i * 6, e - 51, 4.5, 9, [Color("d8432e"), CREAM, Color("3f7a4a")][i % 3] as Color)
		b(ci, vx + 6 + i * 6, e - 37.5, 4.5, 6, Color("d0d6da"))
	b(ci, vx + 6, e - 21, 27, 9, INK)


static func _bar(ci: CanvasItem, R: Rect2, t: float, theme: String) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var e := R.end.y
	if theme == "stadium": # hot dogs and beer
		block(ci, Rect2(x, y + 6, w, 36), 27, Color("e8e2d4"), Color("b8322a"))
		b(ci, x, y - 57, 4.5, 60, Color("9aa2a8"))
		b(ci, x + w - 4.5, y - 57, 4.5, 60, Color("9aa2a8"))
		for i in int(w / 12.0):
			var sc := Color("d8402e") if i % 2 == 0 else CREAM
			b(ci, x + i * 12, y - 75, 12, 18, sc)
			b(ci, x + i * 12 + 1.5, y - 57, 9, 4.5, sc)
		b(ci, x + 12, y - 45, 54, 30, Color("2a2420"))
		b(ci, x + 15, y - 42, 48, 24, Color(1.4, 0.95, 0.5))
		for i in 4: # dogs rolling under the lamp
			b(ci, x + 18, y - 39 + i * 5.5, 39, 4, Color("e8b878"))
			b(ci, x + 16.5, y - 38.5 + i * 5.5 + sin(t * 3.0 + i) * 0.5, 42, 2.5, Color("a83a22"))
		for i in 3:
			b(ci, x + w - 72 + i * 18, y - 27, 7.5, 16.5, Color("d8dce0"))
			b(ci, x + w - 72 + i * 18, y - 34.5, 7.5, 7.5, [Color("d8432e"), GOLD, Color("2f6f9a")][i] as Color)
			b(ci, x + w - 73.5 + i * 18, y - 13.5, 10.5, 13.5, Color("e8b03a"))
			b(ci, x + w - 73.5 + i * 18, y - 15, 10.5, 4.5, Color("fffaf0"))
		return
	var c := Color("d8c49a") if theme == "beach" else WALNUT
	block(ci, Rect2(x, y + 6, w, 36), 30, c.lightened(0.2), c)
	if theme == "beach": # bamboo front, thatch roof
		b(ci, x, y - 66, 4.5, 60, Color("a88a4c"))
		b(ci, x + w - 4.5, y - 66, 4.5, 60, Color("a88a4c"))
		for i in int(w / 7.5):
			b(ci, x + i * 7.5, e - 36, 6, 30, Color("c8a860"))
			b(ci, x + i * 7.5, e - 36, 1.5, 30, Color("e8d090"))
			b(ci, x - 6 + i * 8.2, y - 90 + (i % 2) * 3, 7.5, 27, Color("b89048") if i % 2 else Color("d0a85c"))
	else:
		panels(ci, x, e - 36, w, 27, int(w / 36.0), c)
	for i in int(w / 13.5) - 1:
		bottle(ci, x + 12 + i * 13.5, y - 12 + (i % 2) * 1.5, [Color("8a4a1c"), Color("2f6a4a"), Color("c8d8dc"), Color("7a1c2c"), Color("c8902a")][i % 5] as Color, 18 + (i % 3) * 3)
	glass(ci, x + w - 24, y + 1.5, Color("e8a03a"))


static func _staircase(ci: CanvasItem, R: Rect2) -> void:
	var y := R.position.y
	var w := R.size.x
	var e := R.end.y
	var cx := R.get_center().x
	var c := Color("ece6da")
	b(ci, R.position.x - 3, e - 3, w + 9, 7, Color(0, 0, 0, 0.3))
	var hh := (e - y + 54.0) / 9.0
	for i in 9:
		var yy := y - 54.0 + i * hh
		var hw := w / 2 - 13.5 + i * 1.5
		b(ci, cx - hw, yy, hw * 2, hh, c.darkened(0.42 - i * 0.02))
		b(ci, cx - hw, yy, hw * 2, hh * 0.6, c.darkened(0.15 - i * 0.015))
		b(ci, cx - w * 0.24, yy, w * 0.48, hh, Color("6e1420"))
		b(ci, cx - w * 0.24, yy, w * 0.48, hh * 0.6, Color("a4232f"))
		b(ci, cx - w * 0.24, yy, 3, hh, GOLD)
		b(ci, cx + w * 0.24 - 3, yy, 3, hh, GOLD)
	for s: float in [-1.0, 1.0]:
		for i in 9: # brass rail and balusters
			var yy := y - 54.0 + i * hh
			var gx := cx + s * (w / 2.0 - 13.5 + i * 1.5)
			b(ci, gx - 1.5, yy - 15, 3, 24, Color("3a2a20"))
			b(ci, gx - 3, yy - 18, 6, hh + 1, GOLD)
		var px := cx + s * w / 2.0
		b(ci, px - 6, e - 36, 12, 36, WALNUT)
		b(ci, px - 7.5, e - 42, 15, 7.5, WALNUT.lightened(0.2))
		Pal.pxc(ci, Vector2(px, e - 46), 6, GOLD)


static func _piano(ci: CanvasItem, R: Rect2) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var e := R.end.y
	b(ci, x + 6, e - 9, w - 3, 12, Color(0, 0, 0, 0.3))
	leg(ci, x + 9, e - 27, 27, INK, 7.5)
	leg(ci, x + w - 18, e - 27, 27, INK, 7.5)
	var c := Color("2a2832")
	b(ci, x + 12, y - 51, w - 33, 39, c.lightened(0.1)) # the raised lid
	b(ci, x + 12, y - 51, w - 33, 3, Color("8a889a"))
	b(ci, x + 18, y - 42, w - 48, 30, Color("a8783a"))
	b(ci, x + 3, y - 12, w - 6, 57, c)
	b(ci, x + 6, y - 9, w - 60, 1.5, Color("6a6878"))
	b(ci, x + 3, y + 45, w - 6, 21, c.darkened(0.3))
	b(ci, x + 9, y + 49.5, w - 18, 10.5, Color("f8f4ea"))
	for i in int((w - 18) / 6.0):
		b(ci, x + 9 + i * 6, y + 49.5, 0.75, 10.5, Color("9a9488"))
		if i % 7 in [0, 1, 3, 4, 5]:
			b(ci, x + 13 + i * 6, y + 49.5, 3, 6, INK)
	b(ci, x + w * 0.4, y + 30, 27, 13.5, CREAM)
	b(ci, x + w * 0.4 + 3, y + 34, 21, 1.5, INK)
	b(ci, x + w * 0.4 + 3, y + 38, 16, 1.5, INK)


static func _aquarium(ci: CanvasItem, R: Rect2, r: Rect2i, t: float) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	block(ci, Rect2(x + 3, y + 3, w - 6, 33), 24, Color("e8dcc4"), Color("cdbb98"))
	panels(ci, x + 3, R.end.y - 36, w - 6, 21, r.size.x * 2, Color("cdbb98"))
	b(ci, x + 6, y - 48, w - 12, 39, Color(0.2, 0.62, 0.9))
	b(ci, x + 6, y - 48, w - 12, 9, Color(0.4, 0.95, 1.25))
	b(ci, x + 6, y - 15, w - 12, 6, Color("e8cf94"))
	for i in 4: # weed
		for k in 5:
			b(ci, x + 13.5 + i * (w - 27) / 3.0 + sin(t * 1.7 + k * 0.8 + i) * 2.0, y - 16 - k * 4.5, 3, 4.5, Color("4aa04a"))
	var span := w - 33.0
	for i in 5: # fish
		var p := fposmod(t * (9.0 + i * 3.0) + i * 41.0, span * 2.0)
		var fx := x + 12 + (p if p < span else span * 2.0 - p)
		var fc: Color = [Color(1.4, 0.7, 0.2), Color(1.3, 1.1, 0.4), Color(1.2, 0.4, 0.5)][i % 3]
		var fy := y - 39 + (i * 11) % 24
		b(ci, fx, fy, 7.5, 4.5, fc)
		b(ci, fx + (-3.0 if p < span else 7.5), fy - 1.5, 3, 7.5, fc.darkened(0.15))
	for i in 4:
		var p := fposmod(t * 0.5 + i * 0.25, 1.0)
		b(ci, x + w - 18 + sin(p * 9.0) * 1.5, y - 15 - p * 27, 2.25, 2.25, Color(0.9, 1.2, 1.3, 0.8))
	b(ci, x + 4.5, y - 51, w - 9, 4.5, Color("3a3a40"))
	b(ci, x + 9, y - 45, 3, 27, Color(1, 1, 1, 0.3))


static func _altar(ci: CanvasItem, R: Rect2, t: float) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var e := R.end.y
	var cx := R.get_center().x
	block(ci, Rect2(x - 9, y + 3, w + 18, 39), 30, Color("fbf6ea"), Color("e8ddc4"))
	b(ci, x + 24, y - 27, w - 48, 39, Color("7a1c34"))
	b(ci, x + 24, e - 36, w - 48, 24, Color("7a1c34"))
	b(ci, x + 24, e - 15, w - 48, 3, GOLD)
	for i in int((w + 18) / 6.0):
		b(ci, x - 9 + i * 6, e - 36, 3, 4.5, Color("fbf6ea"))
	b(ci, cx - 1.5, e - 31.5, 3, 13.5, GOLD)
	b(ci, cx - 6, e - 27, 12, 3, GOLD)
	for s: float in [-1.0, 1.0]:
		b(ci, cx + s * 42 - 4.5, y - 13.5, 9, 4.5, GOLD)
		candle(ci, cx + s * 42, y - 13, 21, t + s)
		b(ci, cx + s * 30 - 3, y - 12, 6, 3, GOLD)
		candle(ci, cx + s * 30, y - 12, 13.5, t + s * 2.3)
	b(ci, cx - 6, y - 24, 12, 4.5, GOLD) # chalice
	b(ci, cx - 4.5, y - 27, 9, 6, Color(1.3, 1.0, 0.45))
	b(ci, cx - 1.5, y - 19.5, 3, 6, GOLD)
	b(ci, cx - 4.5, y - 13.5, 9, 3, GOLD)


static func _coffin(ci: CanvasItem, R: Rect2) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var e := R.end.y
	var c := Color("7a3c1c")
	b(ci, x + 3, e - 3, w, 8, Color(0, 0, 0, 0.3))
	b(ci, x + 6, e - 21, w - 12, 18, Color("2a1a22")) # draped stand
	for i in int((w - 12) / 9.0):
		b(ci, x + 6 + i * 9, e - 21, 3, 18, Color("4a2434"))
	block(ci, Rect2(x, y - 3, w, 33), 24, c.lightened(0.1), c, false)
	b(ci, x, y - 54, w, 30, c.darkened(0.15)) # open lid behind
	b(ci, x + 4.5, y - 49.5, w - 9, 25.5, Color("f4e8e4"))
	for i in int((w - 9) / 12.0):
		b(ci, x + 6 + i * 12, y - 48, 1.5, 22, Color("d4c0bc"))
	b(ci, x, y - 54, w, 2, c.lightened(0.4))
	b(ci, x + 4.5, y - 22.5, w - 9, 24, Color("f8f0ec"))
	b(ci, x + 6, y - 19.5, 21, 18, Color.WHITE)
	b(ci, x + 6, e - 33, w - 12, 3, GOLD)
	for i in 3:
		b(ci, x + 12 + i * (w - 30) / 2.0, e - 34.5, 6, 7.5, GOLD.lightened(0.2))
	flowers(ci, x + w - 27, y - 12, ["c8324a", "fbf6ea", "c8324a"], 11, 15)


static func _diner_counter(ci: CanvasItem, R: Rect2, t: float) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var e := R.end.y
	block(ci, Rect2(x, y + 6, w, 36), 27, Color("f0e6d4"), Color("3f9a94"))
	b(ci, x, e - 34.5, w, 4.5, Color("d8dee2")) # chrome bands
	b(ci, x, e - 34.5, w, 1.5, Color.WHITE)
	b(ci, x, e - 18, w, 3, Color("d8dee2"))
	for i in int(w / 24.0):
		b(ci, x + i * 24 + 11, e - 30, 1.5, 21, Color("2c706c"))
	# coffee machine
	b(ci, x + 9, y - 51, 33, 33, Color("c4cad0"))
	b(ci, x + 9, y - 51, 6, 33, Color("f0f4f6"))
	b(ci, x + 7.5, y - 55.5, 36, 6, Color("8a9298"))
	b(ci, x + 18, y - 43.5, 15, 9, Color("d8432e"))
	b(ci, x + 18, y - 30, 13.5, 13.5, Color("3a2010"))
	b(ci, x + 18, y - 31.5, 13.5, 3, Color("e8eef2"))
	steam(ci, x + 24, y - 57, t)
	# the pie case
	var px := x + 66
	b(ci, px, y - 45, 78, 33, Color(0.8, 0.95, 1.0, 0.28))
	for q: float in [13.5, 30.0, 48.0]:
		b(ci, px, y - q, 78, 3, Color("d8dee2"))
	for j in 2:
		for i in 3:
			var c: Color = [Color("d8923a"), Color("a82a3a"), Color("f4dc7a")][(i + j) % 3]
			b(ci, px + 6 + i * 24, y - 36 + j * 16.5, 19.5, 6, Color("d8a45a"))
			b(ci, px + 7.5 + i * 24, y - 39 + j * 16.5, 16.5, 4.5, c)
			b(ci, px + 12 + i * 24, y - 40.5 + j * 16.5, 6, 3, Color("fffaf0"))
	b(ci, px + 4.5, y - 43.5, 3, 27, Color(1, 1, 1, 0.5))
	var ox := x + 171 # place settings along the rest
	while ox < x + w - 27:
		plate(ci, ox + 6, y - 6, Color("c8842e"))
		b(ci, ox + 18, y - 12, 9, 9, Color("fbf6ea"))
		b(ci, ox + 19.5, y - 12, 6, 3, Color("3a2010"))
		b(ci, ox - 13.5, y - 15, 4.5, 10.5, Color("d8322a"))
		b(ci, ox - 8, y - 15, 4.5, 10.5, Color("e8b83a"))
		ox += 54


static func _booth(ci: CanvasItem, R: Rect2, r: Rect2i) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var e := R.end.y
	var c := Color("b8302c")
	b(ci, x + 4, e - 4, w, 8, Color(0, 0, 0, 0.26))
	b(ci, x + 2, y - 24, w - 4, 33, c.darkened(0.12)) # far seat
	b(ci, x + 2, y - 27, w - 4, 4.5, Color("e0e6ea"))
	for i in int(w / 12.0):
		b(ci, x + 6 + i * 12, y - 21, 1.5, 27, c.darkened(0.4))
	b(ci, x + 2, y + 7.5, w - 4, 12, c.lightened(0.12))
	if r.size.y == 1: # just a bench seat
		b(ci, x + 2, y + 19.5, w - 4, 22.5, Color("5a1814"))
		return
	block(ci, Rect2(x + 10, y + 27, w - 20, 30), 15, Color("f0e6d4"), Color("c0c8cc")) # table
	plate(ci, x + 27, y + 24, Color("c8742e"))
	b(ci, x + w * 0.5 - 6, y + 13.5, 4.5, 12, Color("d8322a"))
	b(ci, x + w * 0.5, y + 13.5, 4.5, 12, Color("e8b83a"))
	b(ci, x + w - 36, y + 15, 9, 15, Color("f8d8dc")) # a milkshake
	b(ci, x + w - 36, y + 12, 9, 4.5, Color("fffaf0"))
	b(ci, x + w - 31.5, y + 6, 1.5, 9, Color("d8322a"))
	b(ci, x + 2, e - 30, w - 4, 27, c) # near seat back
	b(ci, x + 2, e - 33, w - 4, 4.5, Color("f0f4f6"))
	for i in int(w / 12.0):
		b(ci, x + 6 + i * 12, e - 27, 1.5, 21, c.darkened(0.3))


static func _memorial(ci: CanvasItem, R: Rect2, t: float) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	block(ci, Rect2(x, y + 3, w, 42), 24, Color("5a1c24"), Color("3f1218"))
	for i in int(w / 12.0):
		b(ci, x + i * 12 + 3, R.end.y - 26, 3, 21, Color("6a2430"))
	b(ci, x, R.end.y - 27, w, 3, GOLD)
	for i in 9:
		candle(ci, x + 15 + i * (w - 30) / 8.0, y - 6 + (i % 2) * 7.5, 9 + (i * 5 % 4) * 3, t + i * 1.1)
	flowers(ci, x + 42, y + 3, ["c8324a", "fbf6ea"], 8, 10)
	flowers(ci, x + w - 42, y + 3, ["fbf6ea", "c8324a"], 8, 10)
	var cx := x + w / 2 # a hat and a glass of whiskey for the dead
	b(ci, cx - 18, y + 6, 36, 4.5, Color("36323a"))
	b(ci, cx - 10.5, y - 3, 21, 10.5, Color("46424c"))
	b(ci, cx - 10.5, y + 3, 21, 3, Color("a8322a"))
	glass(ci, cx + 25, y + 13, Color("d8902a"))


static func _goal(ci: CanvasItem, R: Rect2) -> void:
	var x := R.position.x
	var y := R.position.y
	var w := R.size.x
	var e := R.end.y
	for i in int(w / 6.0):
		b(ci, x + i * 6, y - 30, 1, e - y + 24, Color(1, 1, 1, 0.3))
	for i in int((e - y + 24) / 6.0):
		b(ci, x, y - 30 + i * 6, w, 1, Color(1, 1, 1, 0.3))
	var front := x + w - 4.5 if x < 200 else x
	b(ci, front, y - 33, 4.5, e - y + 30, Color("f8f8f4"))
	b(ci, x, y - 33, w, 3, Color("d0d4d4"))
	b(ci, x, e - 9, w, 3, Color("d0d4d4"))
