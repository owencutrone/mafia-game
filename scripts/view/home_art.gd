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
