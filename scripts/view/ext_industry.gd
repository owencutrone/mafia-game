class_name ExtIndustry
extends RefCounted
## Waterfront, warehouses, yards and the stadium.

const GOLD := BPaint.GOLD
const CREAM := BPaint.CREAM
const RED := Color("c0392f")
const WOOD := Color("7a4a2c")
const TINS: Array[Color] = [Color("2a8a7a"), Color("b8432e"), Color("d8a03a"), Color("2f5f8a"), Color("8a8a84")]
const IDS := ["docks", "stadium", "railyard", "junkyard", "cannery", "dock12", "scrap", "marina", "yacht_club"]


static func paint(pid: String, b: BPaint) -> void:
	match pid:
		"docks": _pier9(b)
		"dock12": _warehouse(b)
		"cannery": _cannery(b)
		"stadium": _stadium(b)
		"railyard": _railyard(b)
		"junkyard": _junk(b, Color("a08a5c"), true)
		"scrap": _junk(b, Color("7a746a"), false)
		"marina": _marina(b)
		"yacht_club": _yacht(b)


## A shipping container seen from above and in front.
static func tin(b: BPaint, x: float, y: float, w: float, c: Color) -> void:
	b.shade(x + 2, y + 5, w, 13, 0.3)
	b.r(x, y, w, 15, BPaint.INK)
	b.ribs(x + 0.5, y + 0.5, w - 1, 8, c.lightened(0.08), 3)
	b.ribs(x + 0.5, y + 8.5, w - 1, 6, c.darkened(0.28), 3)
	b.r(x + 0.5, y + 8, w - 1, 0.5, c.lightened(0.3))


static func yard(b: BPaint, c: Color) -> void:
	b.r(2, 2, b.w - 4, b.h - 4, c)
	b.speck(2, 2, b.w - 4, b.h - 4, c.lightened(0.1), 0.03)
	b.speck(2, 2, b.w - 4, b.h - 4, c.darkened(0.14), 0.03)


## Saw-tooth factory roof: each tooth has a glass side that glows at night.
static func sawtooth(b: BPaint, x: float, y: float, w: float, h: float, n: int, c: Color) -> void:
	b.r(x, y, w, h, BPaint.INK)
	var th := (h - 2) / n
	for i in n:
		var yy := y + 1 + i * th
		b.ribs(x + 1, yy, w - 2, th * 0.62, c, 5)
		b.r(x + 1, yy, w - 2, 1, c.lightened(0.35))
		b.vg(x + 1, yy + th * 0.62, w - 2, th * 0.38, Color("8ab0b4"), Color("4a6a74"))
		b.l(x + 1, yy + th * 0.62, w - 2, th * 0.38, Color(1, 0.84, 0.5, 0.6))
		var xx := x + 9
		while xx < x + w - 2:
			b.r(xx, yy + th * 0.62, 1, th * 0.38, c.darkened(0.45))
			xx += 9


static func roller(b: BPaint, x: float, y: float, w: float, h: float, c: Color, num := 0) -> void:
	b.r(x - 1, y - 1, w + 2, h + 1, BPaint.INK)
	b.planks(x, y, w, h, c, 2.5)
	b.dark(x, y, w, h)
	b.r(x, y + h - 2, w, 2, GOLD)
	for i in int(w / 4.0):
		b.r(x + i * 4, y + h - 2, 2, 2, BPaint.INK)
	if num > 0:
		b.r(x + w / 2 - 3, y + 3, 6, 6, CREAM)
		for i in num:
			b.r(x + w / 2 - 2 + i * 1.8, y + 4, 1, 4, BPaint.INK)


static func _pier9(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	yard(b, Color("7c7466"))
	b.shade(14, 14, w - 22, h * 0.6, 0.3)
	sawtooth(b, 6, 5, w - 12, h * 0.34, 4, Color("8a5a48"))
	var y := h * 0.34 + 4
	var bot := h * 0.68
	b.brick(6, y, w - 12, bot - y, Color("96483a"), 6, 3)
	b.r(6, y + 21, w - 12, 2, CREAM.darkened(0.15))
	b.wall_finish(6, y, w - 12, bot - y, 4)
	for i in 3:
		roller(b, 16 + i * 44, bot - 29, 34, 29, Color("5f8a86"), i + 1)
		b.sconce(33 + i * 44, bot - 33)
	b.door(w - 38, bot - 19, 12, 19, Color("2a4a40"), CREAM)
	b.win(w - 22, bot - 18, 10, 9, CREAM, 1.0, 1)
	b.board(26, y - 2, w - 52, 21, Color("22363a"), CREAM, Color("fff4d8"))
	# loading dock and yard
	b.planks(6, bot, w - 12, 6, Color("a0784a"), 2)
	for i in 8:
		b.r(8 + i * (w - 20) / 7.0, bot + 4, 5, 2, BPaint.INK)
	tin(b, 9, h - 48, 38, TINS[0])
	tin(b, 14, h - 33, 38, TINS[2])
	tin(b, 9, h - 19, 38, TINS[1])
	b.shade(66, h - 40, 58, 18, 0.35) # delivery truck
	b.r(62, h - 43, 38, 17, BPaint.INK)
	b.r(62.5, h - 42.5, 37, 16, CREAM)
	b.r(62.5, h - 36, 37, 3, RED)
	b.r(101, h - 42, 15, 15, BPaint.INK)
	b.r(101.5, h - 41.5, 14, 14, RED)
	b.r(107, h - 41, 5, 13, Color("2c3a48"))
	b.both(115, h - 40, 1, 2.5, BPaint.WARM)
	b.both(115, h - 31, 1, 2.5, BPaint.WARM)
	for i in 6: # crates and barrels
		var x := 130.0 + (i % 3) * 13
		var cy := h - 46.0 + (i / 3) * 14
		b.shade(x + 2, cy + 3, 11, 11, 0.3)
		b.r(x, cy, 11, 12, BPaint.INK)
		b.planks(x + 0.5, cy + 0.5, 10, 11, Color("b88a54"), 3)
		b.line(Vector2(x + 1, cy + 11), Vector2(x + 10, cy + 1), 1, Color("7a5530"))
	for i in 4:
		b.ell(66 + i * 9, h - 12, 4, 3.6, BPaint.INK)
		b.ell(66 + i * 9, h - 12.6, 3.4, 3, [Color("2a6a9a"), RED][i % 2])
		b.ell(66 + i * 9, h - 12.6, 1.6, 1.4, Color("1c2a34"))
	b.ell(w - 26, h - 13, 7, 6, Color("5a4630")) # coil of rope and an anchor
	b.ell(w - 26, h - 13, 5.4, 4.6, Color("c8a86a"))
	b.ell(w - 26, h - 13, 2.6, 2, Color("5a4630"))
	b.anim.append({"k": "flag", "p": Vector2(12, 10), "h": 16.0, "c": Color("2a9d8f")})


static func _warehouse(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	yard(b, Color("6f6a5e"))
	b.shade(12, 12, w - 18, h - 40, 0.3)
	b.r(5, 5, w - 10, 52, BPaint.INK) # curved tin roof
	for i in 17:
		var k := i / 16.0
		b.r(6, 6 + i * 3, w - 12, 3, Color("5f7f8a").lightened(0.35 * maxf(0.0, 1.0 - absf(k - 0.35) * 2.0)).darkened(0.3 * maxf(0.0, k - 0.55)))
	for i in int((w - 12) / 8.0):
		b.r(6 + i * 8, 6, 0.7, 50, Color("3f5660"))
	for i in 4:
		b.skylight(22 + i * 42, 18, 20, 11)
	var y := 56.0
	var bot := h - 38
	b.ribs(5, y, w - 10, bot - y, Color("7a949c"), 4)
	b.wall_finish(5, y, w - 10, bot - y)
	roller(b, 14, bot - 26, 38, 26, Color("d8783a"), 1)
	roller(b, w - 52, bot - 26, 38, 26, Color("d8783a"), 2)
	b.door(w / 2 - 6, bot - 17, 12, 17, Color("24343a"), CREAM)
	b.board(w / 2 - 40, y + 2, 80, 20, Color("1f2f36"), Color("d8783a"), Color.WHITE)
	b.r(5, bot, w - 10, 4, Color("a8a294"))
	tin(b, 8, h - 30, 34, TINS[3])
	tin(b, 14, h - 17, 34, TINS[1])
	tin(b, w - 46, h - 30, 36, TINS[2])
	tin(b, w - 42, h - 17, 34, TINS[0])
	b.shade(w / 2 - 12, h - 22, 30, 14, 0.3) # forklift
	b.r(w / 2 - 14, h - 26, 17, 12, BPaint.INK)
	b.r(w / 2 - 13.5, h - 25.5, 16, 11, Color("f0b428"))
	b.r(w / 2 - 9, h - 24, 7, 8, Color("3a3a40"))
	b.r(w / 2 + 3, h - 25, 9, 1.5, Color("8a8a90"))
	b.r(w / 2 + 3, h - 17, 9, 1.5, Color("8a8a90"))


static func _cannery(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	yard(b, Color("7a7264"))
	b.shade(12, 14, w - 18, h - 40, 0.3)
	sawtooth(b, 5, 18, w - 10, 44, 3, Color("4a7a84"))
	for i in 2: # smokestacks
		var x := 24.0 + i * 20
		b.r(x - 1, 3, 11, 36, BPaint.INK)
		b.brick(x, 4, 9, 34, Color("a85a40"), 4, 2.5)
		b.r(x, 8, 9, 4, CREAM)
		b.r(x - 1, 3, 11, 2.5, Color("6a4a40"))
		b.anim.append({"k": "smoke", "p": Vector2(x + 4.5, 5)})
	# giant fish on the roof
	var fx := w - 58.0
	b.ell(fx + 2, 25, 27, 9, Color(0.07, 0.03, 0.12, 0.35))
	b.poly([Vector2(fx + 18, 20), Vector2(fx + 37, 9), Vector2(fx + 34, 20), Vector2(fx + 37, 31)] as Array[Vector2], BPaint.INK)
	b.ell(fx, 20, 27, 11, BPaint.INK)
	b.poly([Vector2(fx + 18, 20), Vector2(fx + 35, 11), Vector2(fx + 32, 20), Vector2(fx + 35, 29)] as Array[Vector2], Color("e8803a"))
	b.ell(fx, 20, 25.5, 9.6, Color("e8803a"))
	b.ell(fx - 1, 23, 22, 5.6, Color("f8d8a8"))
	b.ell(fx - 17, 17, 2.6, 2.6, Color.WHITE)
	b.ell(fx - 17, 17, 1.2, 1.2, BPaint.INK)
	b.line(Vector2(fx - 10, 13), Vector2(fx - 9, 26), 1, Color("b85a24"))
	for i in 9:
		b.r(fx - 5 + (i % 5) * 5, 14 + (i / 5) * 4, 2.4, 1, Color("c86a2c"))
	var y := 61.0
	var bot := h - 30
	b.brick(5, y, w - 10, bot - y, Color("b87a54"), 6, 3)
	for i in 4:
		b.win(12 + i * 15, bot - 23, 10, 14, CREAM, 0.8, 2)
	b.wall_finish(5, y, w - 10, bot - y)
	roller(b, w - 60, bot - 25, 32, 25, Color("4a7a84"))
	b.door(w - 24, bot - 17, 11, 17, Color("2a4a54"), CREAM)
	b.board(14, y - 1, w - 28, 19, Color("1f4a58"), Color("e8803a"), Color.WHITE)
	for i in 9: # crates of fish on ice
		var x := 9.0 + i * 11
		b.r(x, h - 23, 10, 9, WOOD)
		b.r(x + 1, h - 22, 8, 5, Color("dcecf0"))
		b.r(x + 2, h - 21, 5, 1.4, Color("8a9aa8"))
		b.r(x + 3, h - 19, 5, 1.4, Color("e8904a"))
	for i in 5: # drying nets
		b.r(116 + i * 14, h - 25, 1.5, 18, WOOD)
	for i in 9:
		b.line(Vector2(117 + i * 6, h - 23), Vector2(123 + i * 6, h - 10), 0.5, Color("c8b88a"))
		b.line(Vector2(123 + i * 6, h - 23), Vector2(117 + i * 6, h - 10), 0.5, Color("c8b88a"))


static func _stadium(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var cx := w / 2
	var cy := h / 2 - 9
	b.pavers(2, 2, w - 4, h - 4, Color("a89c84"), 8)
	b.ell(cx + 4, cy + 20, w / 2 - 8, h / 2 - 20, Color(0.07, 0.03, 0.12, 0.3))
	var rx := w / 2 - 7
	var ry := h / 2 - 16
	b.ell(cx, cy + 16, rx, ry, BPaint.INK) # outer wall with arches
	b.ell(cx, cy + 15, rx - 1, ry - 1, Color("a86a4c"))
	for i in 25:
		var a := PI * (i + 0.5) / 25.0
		var p := Vector2(cx + cos(a) * (rx - 3), cy + 5 + sin(a) * (ry - 1))
		b.r(p.x - 2, p.y, 4, 8, Color("4a2a24"))
		b.l(p.x - 2, p.y, 4, 8, Color(1, 0.8, 0.45, 0.85))
	b.ell(cx, cy, rx, ry, BPaint.INK)
	b.ell(cx, cy, rx - 1, ry - 1, CREAM)
	b.dark(0, 0, w, cy + 4)
	# tiers of seats full of people
	var tiers: Array[Color] = [Color("b8342c"), Color("d8cdb4"), Color("2a5a8a")]
	for i in 9:
		b.ell(cx, cy, rx - 4 - i * 2.4, ry - 4 - i * 2.4, tiers[i / 3].darkened(0.12 * (i % 3)))
	for i in 620:
		var a := b.rng.randf() * TAU
		var k := b.rng.randf_range(5, 24)
		b.r(cx + cos(a) * (rx - k), cy + sin(a) * (ry - k), 1.4, 1.4, [CREAM, GOLD, Color("e89a6a"), Color("3a3a44"), RED, Color("7ab0d0")][b.rng.randi() % 6])
	for i in 16: # aisles
		var a := i * TAU / 16.0
		b.line(Vector2(cx + cos(a) * (rx - 4), cy + sin(a) * (ry - 4)), Vector2(cx + cos(a) * (rx - 25), cy + sin(a) * (ry - 25)), 1.2, Color("8a8274"))
	b.ell(cx, cy, rx - 26, ry - 26, Color("5a5a5e"))
	b.ell(cx, cy, rx - 27.5, ry - 27.5, Color("b8643c"))
	b.ell(cx, cy, rx - 33, ry - 33, Color("4f8f3a"))
	var fw := rx * 1.08
	var fh := ry * 0.86
	for i in 8:
		b.r(cx - fw / 2 + i * fw / 8, cy - fh / 2, fw / 8, fh, Color("5fa044") if i % 2 == 0 else Color("4f8f3a"))
	b.frame(cx - fw / 2, cy - fh / 2, fw, fh, Color(1, 1, 1, 0.9), 1)
	b.r(cx - 0.5, cy - fh / 2, 1, fh, Color(1, 1, 1, 0.9))
	b.ell(cx, cy, 9, 9, Color(1, 1, 1, 0.9))
	b.ell(cx, cy, 8, 8, Color("4f8f3a"))
	b.frame(cx - fw / 2, cy - 12, 13, 24, Color(1, 1, 1, 0.9), 0.8)
	b.frame(cx + fw / 2 - 13, cy - 12, 13, 24, Color(1, 1, 1, 0.9), 0.8)
	b._put(b.lit, cx - fw / 2, cy - fh / 2, fw, fh, Color(0.75, 1.0, 0.6, 0.28))
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: # floodlights
		var p := Vector2(cx + s.x * (w / 2 - 12), cy + s.y * (h / 2 - 25))
		b.shade(p.x + 1, p.y + 2, 4, 24, 0.3)
		b.r(p.x - 1, p.y, 2, 22, Color("8a8a90"))
		b.r(p.x - 7, p.y - 6, 14, 8, BPaint.INK)
		for i in 6:
			b.both(p.x - 6 + (i % 3) * 4.4, p.y - 5 + (i / 3) * 3.4, 3.4, 2.6, Color("fffbe0"))
		b.glows.append({"p": p, "r": 40.0, "c": Color("fff4d0")})
	# gate
	b.r(cx - 40, h - 34, 80, 29, BPaint.INK)
	b.brick(cx - 39, h - 33, 78, 28, Color("a86a4c"), 6, 3)
	b.dark(cx - 40, h - 34, 80, 29)
	for i in 5:
		if i != 2:
			b.r(cx - 36 + i * 15.5, h - 15, 10, 10, Color("3a2420"))
			b.l(cx - 36 + i * 15.5, h - 15, 10, 10, Color(1, 0.8, 0.45, 0.85))
	b.door(cx - 7, h - 17, 14, 12, Color("7a2420"), GOLD)
	b.board(cx - 44, h - 37, 88, 18, Color("8a1f1c"), GOLD, Color.WHITE)
	b.bulbs(Vector2(cx - 44, h - 37), Vector2(cx + 44, h - 37), 18)
	b.anim.append({"k": "flag", "p": Vector2(cx - 30, 4), "h": 14.0, "c": RED})
	b.anim.append({"k": "flag", "p": Vector2(cx + 18, 4), "h": 14.0, "c": Color("2a5fb0")})


static func _railyard(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	yard(b, Color("7a7060"))
	for i in 5: # tracks and wagons
		var y := 78.0 + i * 22
		b.r(4, y - 2, w - 8, 14, Color("625a4e"))
		b.speck(4, y - 2, w - 8, 14, Color("8a8070"), 0.1)
		for k in int((w - 10) / 6.0):
			b.r(6 + k * 6, y, 3, 10, Color("5a4030"))
		b.r(4, y + 1.5, w - 8, 1.2, Color("c0c4c8"))
		b.r(4, y + 7.5, w - 8, 1.2, Color("c0c4c8"))
		var x := 8.0 + b.rng.randi_range(0, 24)
		while x < w - 48 and i != 2:
			var c := TINS[b.rng.randi() % 5]
			b.shade(x + 2, y + 2, 38, 12, 0.35)
			b.r(x, y - 5, 38, 16, BPaint.INK)
			b.ribs(x + 0.5, y - 4.5, 37, 9, c.lightened(0.06), 4)
			b.ribs(x + 0.5, y + 4.5, 37, 6, c.darkened(0.3), 4)
			b.r(x + 15, y + 4.5, 8, 6, c.darkened(0.5))
			b.r(x + 38, y + 3, 3, 2, BPaint.INK)
			x += 41.0
			if b.rng.randf() < 0.3:
				x += 30
	# locomotive on the middle track
	var ly := 78.0 + 44
	b.shade(58, ly + 2, 62, 13, 0.4)
	b.r(54, ly - 6, 62, 18, BPaint.INK)
	b.r(55, ly - 5, 60, 10, Color("e2682e"))
	b.r(55, ly + 5, 60, 6, Color("8a3a18"))
	b.r(55, ly - 1, 60, 2, CREAM)
	b.r(100, ly - 4, 8, 8, Color("2c3a48"))
	b.r(62, ly - 4, 26, 4, Color("b04a1c"))
	b.both(114, ly - 3, 1.5, 3, BPaint.WARM)
	b.glows.append({"p": Vector2(124, ly), "r": 26.0, "c": BPaint.WARM})
	b.anim.append({"k": "smoke", "p": Vector2(66, ly - 4)})
	# engine shed and signal box
	b.shade(12, 12, w - 60, 54, 0.3)
	ExtShops.gable(b, 6, 5, w - 62, 30, Color("5f5a5c"))
	b.brick(8, 34, w - 66, 34, Color("8a4a38"), 6, 3)
	for i in 3:
		var x := 16.0 + i * 38
		b.ell(x + 12, 56, 12, 8, CREAM.darkened(0.2))
		b.ell(x + 12, 56, 10.6, 6.6, Color("2a2422"))
		b.r(x + 1.4, 56, 21.2, 12, Color("2a2422"))
		b.l(x + 3, 54, 18, 14, Color(1, 0.75, 0.4, 0.55))
	b.wall_finish(8, 34, w - 66, 34)
	b.board(12, 32, w - 74, 16, Color("2a2a30"), Color("e2682e"), Color("fff0d8"))
	var sx := w - 46.0
	b.shade(sx + 6, 12, 36, 54, 0.3)
	ExtEstates.hip(b, sx, 6, 38, 20, Color("4a5a4a"))
	b.r(sx + 3, 25, 32, 42, BPaint.INK)
	b.planks(sx + 4, 25, 30, 41, Color("d8c8a0"), 3)
	b.win(sx + 7, 29, 24, 12, Color("3a5a44"), 1.0, 3)
	b.door(sx + 13, 50, 10, 16, Color("3a5a44"), CREAM)
	for x in [10.0, w - 14.0]:
		b.r(x, h - 14, 1.5, 11, Color("3a3a40"))
		b.both(x - 1, h - 16, 3.5, 3, Color("ff4a3a") if x < 50 else Color("5ae07a"))


static func _junk(b: BPaint, ground: Color, dixon: bool) -> void:
	var w := b.w
	var h := b.h
	yard(b, ground)
	for i in 5:
		b.ell(b.rng.randf_range(16, w - 16), b.rng.randf_range(50, h - 14), 7, 3, ground.darkened(0.22))
	# stacks of crushed cars
	var x := 6.0
	while x < w - 44:
		var n := b.rng.randi_range(2, 4)
		b.shade(x + 3, 14, 23, 38, 0.3)
		for k in n:
			var c: Color = [RED, Color("4a7a8a"), Color("c89a3a"), Color("6a7a4a"), Color("a8a49a"), Color("8a4a2c")][b.rng.randi() % 6]
			var y := 40.0 - k * 9
			var j := float(b.rng.randi_range(-1, 1))
			b.r(x + j, y, 22, 11, BPaint.INK)
			b.r(x + j + 0.5, y + 0.5, 21, 5, c)
			b.r(x + j + 5, y + 1, 11, 3.5, Color("2c2a2c"))
			b.r(x + j + 0.5, y + 5.5, 21, 5, c.darkened(0.4))
			b.speck(x + j + 1, y + 1, 20, 9, Color("8a4a24"), 0.12)
		x += 24
	# crane with a magnet
	var cx := w - 25.0
	b.shade(cx - 6, 20, 26, 40, 0.3)
	b.r(cx - 2, 28, 20, 18, BPaint.INK)
	b.r(cx - 1, 29, 18, 10, Color("e8a828"))
	b.r(cx - 1, 39, 18, 6, Color("a87018"))
	b.r(cx + 9, 30, 6, 7, Color("2c3a48"))
	b.r(cx - 3, 46, 22, 5, Color("2c2c30"))
	b.line(Vector2(cx + 4, 30), Vector2(cx - 14, 7), 3, Color("e8a828"))
	b.line(Vector2(cx - 14, 7), Vector2(cx - 14, 22), 0.7, BPaint.INK)
	b.ell(cx - 14, 24, 6, 3, BPaint.INK)
	b.ell(cx - 14, 23, 5, 2.2, Color("a83a34"))
	# shack
	var y0 := 51.0
	var sw := minf(w - 34, 66)
	b.shade(10, y0 + 4, sw, 34, 0.3)
	b.r(6, y0, sw, 11, BPaint.INK)
	b.ribs(7, y0 + 1, sw - 2, 9, Color("9a6a4a") if dixon else Color("6a8088"), 4)
	b.planks(8, y0 + 10, sw - 4, 25, Color("8a6a48") if dixon else Color("8a8a84"), 3)
	b.wall_finish(8, y0 + 10, sw - 4, 25)
	b.win(13, y0 + 25, 9, 6, CREAM, 1.0, 1)
	b.door(sw - 13, y0 + 23, 9, 12, Color("4a2a1c"), CREAM.darkened(0.2))
	b.board(8, y0 + 3, sw - 4, 18, Color("6a1f18") if dixon else Color("26343c"), Color("e8a828"), CREAM)
	for i in 4: # tyre piles
		b.ell(w - 14, h - 9 - i * 3, 6, 3.4, BPaint.INK)
		b.ell(w - 14, h - 10 - i * 3, 3, 1.4, Color("5a5a5e"))
	if w > 120:
		for i in 9:
			b.r(82 + b.rng.randf() * 34, h - 34 + b.rng.randf() * 22, b.rng.randf_range(4, 11), 2, [Color("a8acb0"), Color("a85a2c"), Color("5a6a74")][i % 3])
	elif dixon:
		b.r(w - 27, h - 13, 10, 8, RED.darkened(0.1)) # the dog house
		b.poly([Vector2(w - 28.5, h - 12), Vector2(w - 22, h - 18), Vector2(w - 15.5, h - 12)] as Array[Vector2], Color("5a3a28"))
		b.ell(w - 22, h - 8, 2.4, 2.8, BPaint.INK)
	# chain-link fence
	b.r(3, h - 5, w - 6, 0.7, Color("c8ccd0"))
	for i in int(w / 8.0):
		b.r(4 + i * 8, h - 8, 1, 5, Color("9a9ea2"))


static func boat(b: BPaint, x: float, y: float, l: float, c: Color, sail: bool) -> void:
	var hw := l * 0.17
	b.poly([Vector2(x + 2, y + 3), Vector2(x + hw + 2, y + l * 0.3), Vector2(x + hw + 1, y + l + 2), Vector2(x - hw + 2, y + l + 2), Vector2(x - hw + 2, y + l * 0.3)] as Array[Vector2], Color(0.02, 0.08, 0.15, 0.35))
	b.poly([Vector2(x, y), Vector2(x + hw + 0.7, y + l * 0.32), Vector2(x + hw, y + l), Vector2(x - hw, y + l), Vector2(x - hw - 0.7, y + l * 0.32)] as Array[Vector2], c)
	b.poly([Vector2(x, y + 3), Vector2(x + hw - 1.2, y + l * 0.34), Vector2(x + hw - 1.5, y + l - 1.5), Vector2(x - hw + 1.5, y + l - 1.5), Vector2(x - hw + 1.2, y + l * 0.34)] as Array[Vector2], Color("d8b07a"))
	b.r(x - hw * 0.6, y + l * 0.42, hw * 1.2, l * 0.3, Color.WHITE)
	b.r(x - hw * 0.6, y + l * 0.42, hw * 1.2, 1.5, Color("2c3a48"))
	b.l(x - hw * 0.4, y + l * 0.5, hw * 0.8, 3, BPaint.WARM)
	if sail:
		b.r(x - 0.5, y + l * 0.2, 1, l * 0.75, Color("e8e2d0"))
		b.r(x - 1.5, y + l * 0.36, 3, l * 0.55, Color("f4f0e4"))


static func water(b: BPaint, x: float, y: float, w: float, h: float) -> void:
	b.vg(x, y, w, h, Color("3a7484"), Color("2f5d6b"))
	for i in int(w * h / 110.0):
		b.r(x + b.rng.randf() * (w - 7), y + b.rng.randf() * (h - 1), 6, 0.6, Color(1, 1, 1, 0.22))


static func _marina(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	water(b, 2, 2, w - 4, h - 4)
	b.planks(2, h - 14, w - 4, 12, Color("a8845a"), 3)
	b.planks(70, 38, w - 74, 7, Color("a8845a"), 2)
	var cols: Array[Color] = [Color.WHITE, RED, Color("2a5a8a"), Color("f4ead5"), Color("2a7a6a"), Color.WHITE]
	for i in 6: # slips
		var x := 78.0 + i * 18
		b.r(x + 9, 45, 2, h - 59, Color("8a6842"))
		boat(b, x, 46, 30, cols[i], i % 2 == 0)
		if i < 5:
			boat(b, x + 4, 5, 30, cols[(i + 3) % 6], i % 2 == 1)
	# harbor office with a little lighthouse
	b.shade(10, 26, 58, h - 40, 0.35)
	b.planks(4, 14, 64, h - 26, Color("b08a5c"), 3)
	ExtShops.gable(b, 6, 18, 58, 25, Color("2f6a8a"))
	b.planks(8, 42, 54, h - 56, Color("f0ece0"), 3)
	b.shopfront(12, h - 34, 22, 13, Color("2f6a8a"), [RED, Color("f0b040"), CREAM])
	b.wall_finish(8, 42, 54, h - 56)
	b.door(42, h - 31, 11, 17, RED, CREAM)
	b.board(9, 40, 52, 19, Color("1f3f5a"), CREAM, Color.WHITE)
	b.r(9, 4, 13, 26, BPaint.INK)
	for i in 4:
		b.r(10, 9 + i * 5, 11, 5, Color.WHITE if i % 2 == 0 else RED)
	b.r(9, 8, 13, 1.5, BPaint.INK)
	b.both(12, 4.5, 7, 4, Color("fff0a8"))
	b.r(11, 3, 9, 1.8, RED)
	b.glows.append({"p": Vector2(15, 6), "r": 44.0, "c": Color("ffe890")})
	b.anim.append({"k": "beams", "p": Vector2(15, 8), "len": 7.0})
	for i in 7:
		b.r(8 + i * (w - 18) / 6.0, h - 6, 2.5, 4, Color("5a4028"))
	b.ell(62, h - 8, 3.6, 3.6, RED)
	b.ell(62, h - 8, 1.8, 1.8, Color("a8845a"))


static func _yacht(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var navy := Color("1f3558")
	water(b, 2, 2, w - 4, h - 4)
	b.planks(2, h - 16, w - 4, 14, Color("c09a6a"), 3)
	b.planks(4, 10, 122, h - 20, Color("c09a6a"), 3)
	b.shade(14, 14, 112, h - 28, 0.3)
	ExtEstates.hip(b, 8, 5, 110, 33, navy)
	b.r(57, 2, 12, 18, BPaint.INK) # widow's walk
	b.r(58, 7, 10, 12, Color.WHITE)
	b.win(60, 9, 6, 6, GOLD, 1.0, 1)
	b.poly([Vector2(55, 8), Vector2(63, 1), Vector2(71, 8)] as Array[Vector2], navy.lightened(0.25))
	var y := 37.0
	var bot := h - 16
	b.planks(10, y, 106, bot - y, Color("fbf8ee"), 3)
	for i in 6:
		if i == 2 or i == 3:
			continue
		b.win(15 + i * 17, bot - 19, 11, 14, navy, 1.0, 1)
	b.wall_finish(10, y, 106, bot - y)
	b.door(55, bot - 17, 16, 17, navy, GOLD)
	b.awning(50, bot - 22, 26, 5, navy, Color.WHITE)
	b.board(16, y - 1, 94, 17, navy, GOLD, Color("fff4d0"))
	b.bulbs(Vector2(10, bot - 1), Vector2(116, bot - 1), 18, Color("ffe0a0"))
	for i in 3: # umbrellas on the deck
		b.ell(20 + i * 11, h - 8, 5, 4, navy if i % 2 == 0 else Color.WHITE)
		b.ell(20 + i * 11, h - 8, 1, 1, GOLD)
	b.r(56, h - 15, 14, 12, Color("2f4a78"))
	# the big yachts
	boat(b, 140, 5, 66, Color.WHITE, false)
	b.r(135, 38, 10, 14, Color("e8e2d0"))
	b.r(136, 40, 8, 3, Color("2c3a48"))
	b.l(136, 40, 8, 3, BPaint.WARM)
	boat(b, 168, 14, 56, navy, true)
	b.anim.append({"k": "flag", "p": Vector2(98, 6), "h": 15.0, "c": RED})
	b.glows.append({"p": Vector2(154, 50), "r": 40.0, "c": Color("8ad0ff")})
