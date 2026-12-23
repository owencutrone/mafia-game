class_name ExtCivic
extends RefCounted
## Banks, the exchange, City Hall, the precinct and churches.

const IDS := ["bank_mercantile", "bank_trust", "bank_savings", "exchange", "cityhall", "courthouse", "police", "church"]
const STONE := Color("d9cdb4")
const GOLD := BPaint.GOLD
const CREAM := BPaint.CREAM


static func paint(pid: String, b: BPaint) -> void:
	match pid:
		"bank_mercantile": _mercantile(b)
		"bank_trust": _trust(b)
		"bank_savings": _savings(b)
		"exchange": _exchange(b)
		"cityhall": _cityhall(b)
		"courthouse": _courthouse(b)
		"police": _police(b)
		"church": _church(b)


## The biggest bank in town: a limestone skyscraper stepping up behind a columned banking hall.
static func _mercantile(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	b.pavers(2, 2, w - 4, h - 4, Color("a99c82"))
	var cx := w / 2
	var tw := w * 0.6
	var tx := cx - tw / 2
	# wings either side of the tower
	b.shade(12, h * 0.36, w - 18, h * 0.5, 0.25)
	b.roof(8, h * 0.3, w - 16, h * 0.24, Color("8d8474"), STONE)
	b.hvac(16, h * 0.36)
	b.hvac(w - 28, h * 0.36)
	b.vent(16, h * 0.45)
	b.vent(w - 20, h * 0.45)
	# the tower: copper roof, then three stepped tiers of windows
	b.shade(tx + 5, 12, tw, h * 0.5, 0.3)
	b.roof(tx, 5, tw, 30, Color("8d8474"), STONE)
	var cu := Color("4f9c86")
	b.poly([Vector2(cx - 34, 31), Vector2(cx - 22, 9), Vector2(cx + 22, 9), Vector2(cx + 34, 31)] as Array[Vector2], cu)
	b.poly([Vector2(cx - 34, 31), Vector2(cx - 22, 9), Vector2(cx - 14, 9), Vector2(cx - 18, 31)] as Array[Vector2], cu.lightened(0.24))
	b.poly([Vector2(cx + 34, 31), Vector2(cx + 22, 9), Vector2(cx + 14, 9), Vector2(cx + 18, 31)] as Array[Vector2], cu.darkened(0.26))
	for i in 9:
		b.line(Vector2(cx - 30 + i * 7.5, 31), Vector2(cx - 20 + i * 5, 9), 0.5, cu.darkened(0.3))
	b.r(cx - 22, 8, 44, 1.5, cu.lightened(0.4))
	var y0 := 33.0
	var base := h * 0.56
	b.vg(tx, y0, tw, base - y0, STONE.lightened(0.08), STONE.darkened(0.1))
	for i in 9: # piers running the full height
		var px := tx + 3 + i * (tw - 9) / 8.0
		b.r(px, y0, 3, base - y0, STONE.lightened(0.16))
		b.r(px + 3, y0, 1, base - y0, STONE.darkened(0.28))
	for i in 8:
		var wx := tx + 8.5 + i * (tw - 9) / 8.0
		for j in 6:
			b.win(roundf(wx), y0 + 6 + j * 11.5, 6, 7, STONE.darkened(0.2), 0.6, 1)
	b.wall_finish(tx, y0, tw, base - y0, 3)
	b.cornice(tx - 1, y0 - 2, tw + 2, CREAM)
	# banking hall
	var fy := h * 0.54
	var fh := h * 0.34
	b.brick(8, fy, w - 16, fh, STONE, 12, 6)
	b.wall_finish(8, fy, w - 16, fh, 4)
	b.cornice(6, fy - 3, w - 12, CREAM)
	for sx in [16.0, w - 38.0]:
		b.win(sx, fy + 17, 22, 28, CREAM.darkened(0.12), 1.0, 3)
		b.r(sx - 2, fy + 12, 26, 3, CREAM)
	# portico
	var pw := w * 0.5
	var px0 := cx - pw / 2
	b.r(px0, fy + 14, pw, fh - 14, Color("4a3d33"))
	b.l(px0 + 3, fy + 18, pw - 6, fh - 20, Color(1.0, 0.76, 0.4, 0.55))
	b.door(cx - 9, fy + 30, 18, fh - 30, Color("9a6b22"), GOLD)
	for i in 6:
		b.column(px0 + 1 + i * (pw - 9) / 5.0, fy + 16, 7, fh - 16)
	b.board(px0 - 3, fy + 1, pw + 6, 15, Color("3a2d20"), GOLD, Color("ffe6a8"))
	b.pediment(cx, fy - 19, pw + 8, 20)
	b.ell(cx, fy - 7, 5, 5, GOLD.darkened(0.2))
	b.ell(cx, fy - 7, 3.5, 3.5, GOLD.lightened(0.25))
	b.steps(px0 - 2, fy + fh, pw + 4, 4, Color("d6cab0"), 2.5)
	for sx in [px0 - 14, px0 + pw + 6]:
		b.bush(sx + 4, h - 12, 6)
		b.sconce(sx + 4, fy + fh - 14)
	b.anim.append({"k": "flag", "p": Vector2(12, h * 0.31), "h": 16.0, "c": Color("2f7a55")})
	b.anim.append({"k": "flag", "p": Vector2(w - 25, h * 0.31), "h": 16.0, "c": Color("b8392f")})


## Harbor Trust: black granite art deco with gold fins and a lit crown.
static func _trust(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var g := Color("3a3f4a")
	b.pavers(2, 2, w - 4, h - 4, Color("8f8878"))
	b.shade(8, 10, w - 10, h - 18, 0.3)
	b.roof(5, 4, w - 10, 26, Color("4a4d55"), g.lightened(0.2))
	b.roof(16, 7, w - 32, 18, Color("5a5d64"), GOLD.darkened(0.12))
	b.roof(28, 9, w - 56, 11, GOLD.darkened(0.25), GOLD)
	b.hvac(8, 12, 7, 6)
	b.vent(w - 14, 13)
	var y := 28.0
	var bot := h - 7
	b.vg(5, y, w - 10, bot - y, g.lightened(0.1), g.darkened(0.2))
	for i in 7:
		var x := 9.0 + i * (w - 24) / 6.0
		if i < 6:
			for j in 3:
				b.win(x + 5, y + 21 + j * 8, 5, 5, g.darkened(0.35), 0.75, 0, Color("40586a"))
		b.r(x, y + 17, 2.5, bot - y - 17, GOLD.darkened(0.2))
		b.r(x, y + 17, 1, bot - y - 17, GOLD.lightened(0.25))
		b.poly([Vector2(x - 1, y + 18), Vector2(x + 1.2, y + 14), Vector2(x + 3.5, y + 18)] as Array[Vector2], GOLD.lightened(0.2))
	b.wall_finish(5, y, w - 10, bot - y)
	b.r(w / 2 - 15, bot - 16, 30, 16, g.darkened(0.45))
	b.door(w / 2 - 7, bot - 13, 14, 13, Color("7a5218"), GOLD)
	for i in 5: # sunburst over the door
		var a := PI + (i + 0.5) * PI / 5.0
		b.line(Vector2(w / 2, bot - 14), Vector2(w / 2, bot - 14) + Vector2(cos(a) * 13, sin(a) * 9), 1, GOLD.lightened(0.15))
	b.sconce(w / 2 - 13, bot - 9)
	b.sconce(w / 2 + 13, bot - 9)
	b.board(9, y - 3, w - 18, 17, Color("20242c"), GOLD, Color("ffdf94"))
	b.l(9, y + 15, w - 18, 1.5, Color(1, 0.8, 0.4, 0.8))
	b.steps(w / 2 - 12, bot, 24, 2, Color("5a5f6a"))


## Pacific Savings & Loan: a sunny 1970s bank, white concrete arches and turquoise glass.
static func _savings(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("efe6d2")
	var tq := Color("2aa79b")
	b.pavers(2, 2, w - 4, h - 4, Color("b3a488"))
	b.shade(8, 10, w - 10, h - 20, 0.28)
	b.roof(4, 4, w - 8, 34, Color("b9ae98"), c)
	b.skylight(12, 11, 26, 10)
	b.hvac(w - 28, 11)
	b.vent(w - 14, 11)
	var y := 36.0
	var bot := h - 10
	b.r(4, y, w - 8, bot - y, c)
	b.vg(7, y + 17, w - 14, bot - y - 17, Color("5cc4bd"), Color("1d6d70"))
	b.dark(7, y + 17, w - 14, bot - y - 17)
	b.l(7, y + 17, w - 14, bot - y - 17, Color("ffe0a0"))
	for i in 6: # arches: white legs that flare into the wall above
		var x := 5.0 + i * (w - 14) / 5.0
		b.r(x, y + 17, 4, bot - y - 17, c)
		b.dark(x - 1, y + 17, 6, bot - y - 17)
		b.r(x + 3, y + 17, 1, bot - y - 17, c.darkened(0.25))
		for k in 4:
			b.r(x - 4 + k, y + 17 + k, 12 - k * 2, 1, c)
			b.dark(x - 4 + k, y + 17 + k, 12 - k * 2, 1)
	b.wall_finish(4, y, w - 8, bot - y, 2)
	b.door(w / 2 - 6, bot - 13, 12, 13, Color("1f5a5c"), c)
	b.board(9, y - 2, w - 18, 17, tq, c, Color.WHITE)
	b.hedge(5, h - 9, 28, 5)
	b.hedge(w - 33, h - 9, 28, 5)
	b.steps(w / 2 - 10, bot, 20, 2, c)


## The stock exchange: a Greek temple with a ticker running across its forehead.
static func _exchange(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("cfc8ba")
	b.pavers(2, 2, w - 4, h - 4, Color("9a917f"))
	b.shade(8, 9, w - 10, h - 18, 0.28)
	b.roof(4, 3, w - 8, 26, Color("7f7a70"), c)
	b.skylight(w / 2 - 17, 8, 34, 11)
	b.vent(10, 10)
	b.vent(w - 15, 10)
	var y := 27.0
	var bot := h - 13
	b.brick(4, y, w - 8, bot - y, c.darkened(0.12), 10, 5)
	b.wall_finish(4, y, w - 8, bot - y)
	b.r(11, y + 27, w - 22, bot - y - 27, Color("43382f"))
	b.l(12, y + 29, w - 24, bot - y - 29, Color(1, 0.78, 0.42, 0.6))
	b.door(w / 2 - 7, bot - 17, 14, 17, Color("7a5218"), GOLD)
	for i in 6:
		if i == 2 or i == 3:
			continue
		b.win(14 + i * (w - 34) / 5.0, bot - 15, 4, 9, GOLD.darkened(0.3), 1.0, 0)
	for i in 6:
		b.column(9 + i * (w - 24) / 5.0, y + 27, 6, bot - y - 27, c.lightened(0.25))
	b.pediment(w / 2, y - 11, w - 14, 15, c.lightened(0.2))
	b.poly([Vector2(w / 2 - 6, y + 1), Vector2(w / 2 - 2, y - 4), Vector2(w / 2 + 1, y - 1), Vector2(w / 2 + 6, y - 6), Vector2(w / 2 + 6, y + 1)] as Array[Vector2], GOLD)
	b.board(6, y + 4, w - 12, 15, Color("2c2a2c"), GOLD.darkened(0.1), Color("ffe6a8"))
	b.r(6, y + 20, w - 12, 7, BPaint.INK)
	b.dark(6, y + 20, w - 12, 7)
	b.anim.append({"k": "ticker", "r": Rect2(7, y + 21, w - 14, 5)})
	b.steps(7, bot, w - 14, 4, c.lightened(0.12), 2.2)


## City Hall: white marble, a green copper dome with a clock, flags and a wide stair.
static func _cityhall(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("ece4d2")
	var cu := Color("4aa58c")
	var cx := w / 2
	b.lawn(2, 2, w - 4, h - 4)
	b.pavers(cx - 14, h - 14, 28, 12, Color("cdbf9f"))
	b.shade(8, 24, w - 10, h - 38, 0.28)
	b.roof(4, 17, w - 8, 25, Color("a79d88"), c)
	b.hvac(9, 24, 8, 6)
	b.hvac(w - 18, 24, 8, 6)
	# drum and dome
	b.ell(cx + 4, 32, 21, 10, Color(0.07, 0.03, 0.12, 0.3))
	b.r(cx - 18, 24, 36, 12, c.darkened(0.08))
	b.ell(cx, 36, 18, 4, c.darkened(0.08))
	for i in 7:
		b.win(cx - 15.5 + i * 4.6, 28, 2.5, 6, c.darkened(0.2), 1.0, 0)
	b.r(cx - 19, 23, 38, 2.5, CREAM)
	b.ell(cx, 23, 17.5, 16, BPaint.INK)
	b.ell(cx, 23, 16.5, 15, cu)
	b.r(cx - 18, 23.5, 36, 14, c.darkened(0.06))
	for i in 7:
		b.win(cx - 15.5 + i * 4.6, 28, 2.5, 6, c.darkened(0.2), 1.0, 0)
	b.r(cx - 19, 23, 38, 2.5, CREAM)
	b.ell(cx - 5, 17, 6, 6, cu.lightened(0.3))
	for k in [-9.0, -3.0, 4.0, 10.0]:
		b.line(Vector2(cx + k * 0.25, 9), Vector2(cx + k * 1.4, 23), 0.5, cu.darkened(0.3))
	b.r(cx - 3, 4, 6, 6, CREAM)
	b.l(cx - 2, 5, 4, 4, BPaint.WARM)
	b.r(cx - 0.5, 1, 1, 3, GOLD)
	# front
	var y := 40.0
	var bot := h - 13
	b.brick(4, y, w - 8, bot - y, c, 10, 5)
	for sx in [9.0, 17.0, w - 22.0, w - 14.0]:
		b.win(sx, y + 21, 5, 9, CREAM.darkened(0.16), 0.7, 1)
	b.wall_finish(4, y, w - 8, bot - y)
	b.r(cx - 21, y + 17, 42, bot - y - 17, Color("5a4a3c"))
	b.l(cx - 20, y + 19, 40, bot - y - 19, Color(1, 0.8, 0.45, 0.6))
	b.door(cx - 5, bot - 13, 10, 13, Color("6a4526"), GOLD)
	for i in 6:
		b.column(cx - 21 + (i if i < 3 else i - 5) * 6.2 + (0.0 if i < 3 else 38.0), y + 17, 4, bot - y - 17)
	b.board(12, y - 1, w - 24, 16, Color("6e5b3e"), CREAM, Color("fff4d6"))
	b.steps(cx - 22, bot, 44, 4, c, 2.2)
	for sx in [9.0, 20.0, w - 20.0, w - 9.0]:
		b.bush(sx, h - 8, 4.5)
	b.anim.append({"k": "flag", "p": Vector2(9, 9), "h": 15.0, "c": Color("2a5fb0")})
	b.anim.append({"k": "flag", "p": Vector2(w - 22, 9), "h": 15.0, "c": Color("c4473a")})


## The precinct: dark red brick, barred windows, blue lamps and a cruiser out front.
## County courthouse: pale stone, a pediment over four columns and a wide flight of steps.
static func _courthouse(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var navy := Color("24407c")
	b.pavers(2, 2, w - 4, h - 4, Color("a99c82"))
	b.shade(8, 10, w - 10, h - 28, 0.28)
	b.roof(4, 4, w - 8, 26, Color("8d8474"), STONE)
	b.r(w / 2 - 14, 8, 28, 12, STONE)
	b.r(w / 2 - 14, 8, 28, 1, CREAM)
	b.r(w / 2 - 3, 10, 6, 8, GOLD) # the scales of justice, in gold
	var y := 31.0
	var bot := h - 18
	b.brick(4, y, w - 8, bot - y, STONE.darkened(0.08))
	b.r(4, bot - 6, w - 8, 6, Color("b9ad96"))
	for i in 4:
		var cx := w / 2 - 22 + i * 14.0
		b.r(cx, y + 16, 4, bot - y - 22, CREAM)
		b.r(cx, y + 16, 1, bot - y - 22, Color.WHITE)
	for i in 2:
		var wx := 9.0 + i * (w - 28)
		b.win(wx, y + 18, 7, 10, Color("cdbb98"), 0.7, 2)
	b.wall_finish(4, y, w - 8, bot - y)
	b.door(w / 2 - 7, bot - 15, 14, 15, navy, Color("d6c9ae"))
	b.sconce(w / 2 - 11, bot - 10, Color("ffd98a"))
	b.sconce(w / 2 + 11, bot - 10, Color("ffd98a"))
	b.board(8, y - 1, w - 16, 14, navy, Color("c9d2de"), Color.WHITE)
	b.steps(w / 2 - 18, bot, 36, 3, Color("c9bda4"))


static func _police(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("8c4030")
	var navy := Color("24407c")
	b.pavers(2, 2, w - 4, h - 4, Color("8f8878"))
	b.shade(8, 10, w - 10, h - 28, 0.28)
	b.roof(4, 4, w - 8, 28, Color("6d6a6c"), Color("b9a58c"))
	b.stair_hut(9, 11, Color("9a5a48"))
	b.ell(w - 20, 17, 8.5, 7, Color("45454c")) # helipad ring on the roof
	b.ell(w - 20, 17, 7, 5.5, Color("d9d2bc"))
	b.ell(w - 20, 17, 5.8, 4.4, Color("55555c"))
	b.r(w - 23, 14, 1.5, 6, Color("d9d2bc"))
	b.r(w - 18.5, 14, 1.5, 6, Color("d9d2bc"))
	b.r(w - 23, 16.5, 6, 1.2, Color("d9d2bc"))
	b.r(w / 2 - 6, 9, 12, 5, Color("2a2a34"))
	b.anim.append({"k": "beacon", "p": Vector2(w / 2 - 4.5, 8)})
	b.r(w / 2 + 9, 6, 0.5, 14, BPaint.INK)
	b.r(w / 2 + 6.5, 8, 5.5, 0.5, BPaint.INK)
	b.r(w / 2 + 7.5, 11, 3.5, 0.5, BPaint.INK)
	var y := 31.0
	var bot := h - 18
	b.brick(4, y, w - 8, bot - y, c)
	b.r(4, bot - 6, w - 8, 6, Color("a89a84"))
	b.r(4, bot - 6, w - 8, 0.5, Color("d6c9ae"))
	for i in 6:
		if i == 2 or i == 3:
			continue
		var wx := 10.0 + i * (w - 27) / 5.0
		b.win(wx, y + 20, 7, 10, Color("cdbb98"), 0.7, 2)
	b.wall_finish(4, y, w - 8, bot - y)
	b.r(w / 2 - 14, y + 16, 28, bot - y - 16, Color("b9a98e"))
	b.r(w / 2 - 14, y + 16, 28, 1, Color("e6dac0"))
	b.door(w / 2 - 7, bot - 15, 14, 15, navy, Color("d6c9ae"))
	b.sconce(w / 2 - 11, bot - 10, Color("5aa8ff"))
	b.sconce(w / 2 + 11, bot - 10, Color("5aa8ff"))
	b.board(8, y - 1, w - 16, 16, navy, Color("c9d2de"), Color.WHITE)
	b.steps(w / 2 - 10, bot, 20, 2, Color("b9ad96"))
	# cruiser in the bay
	b.r(8, h - 15, 28, 0.5, Color("e6dac0"))
	b.car(10, h - 14, Color("20242c"), true)
	b.r(16, h - 13, 10, 9, Color("e8e6de"))
	b.r(20, h - 11.5, 1.5, 3, Color("ff3a3a"))
	b.r(20, h - 8.5, 1.5, 3, Color("3a6aff"))
	b.car(w - 34, h - 14, Color("20242c"), true)
	b.r(w - 28, h - 13, 10, 9, Color("e8e6de"))
	b.r(w - 24, h - 11.5, 1.5, 3, Color("ff3a3a"))
	b.r(w - 24, h - 8.5, 1.5, 3, Color("3a6aff"))


## St. Dom's: a stone nave seen from the front, twin-pitched slate roof, bell tower and a rose window.
static func _church(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var st := Color("b7a88e")
	var sl := Color("55606e")
	var cx := w / 2
	b.lawn(2, 2, w - 4, h - 4)
	b.pavers(cx - 7, h - 13, 14, 11, Color("b8aa8c"), 5)
	# gravestones down the side
	for i in 4:
		for sx in [7.0, w - 11.0]:
			var gy := 42.0 + i * 11
			b.shade(sx + 1, gy + 3, 5, 4, 0.25)
			b.r(sx, gy, 4, 5, Color("a9a9a4"))
			b.r(sx, gy, 4, 0.5, Color("dcdcd4"))
			b.r(sx + 1.5, gy + 1, 1, 3, Color("7a7a78"))
	# nave roof
	b.shade(20, 12, w - 32, h - 22, 0.3)
	b.r(15, 6, w - 30, 48, BPaint.INK)
	b.shingles(16, 7, (w - 32) / 2, 46, sl.lightened(0.15))
	b.shingles(cx, 7, (w - 32) / 2, 46, sl.darkened(0.12))
	b.r(cx - 1, 7, 2, 46, sl.lightened(0.4))
	# gable front
	var y := 44.0
	var bot := h - 12
	b.poly([Vector2(14, y + 17), Vector2(cx, y - 18), Vector2(w - 14, y + 17)] as Array[Vector2], BPaint.INK)
	b.r(16, y + 15, w - 32, bot - y - 15, st)
	b.brick(16, y + 15, w - 32, bot - y - 15, st, 8, 4)
	b.poly([Vector2(17, y + 16), Vector2(cx, y - 15), Vector2(w - 17, y + 16)] as Array[Vector2], st)
	b.line(Vector2(15, y + 16), Vector2(cx, y - 17), 2, CREAM)
	b.line(Vector2(w - 15, y + 16), Vector2(cx, y - 17), 2, CREAM.darkened(0.2))
	# bell tower
	b.r(cx - 8, 4, 16, 28, BPaint.INK)
	b.brick(cx - 7, 13, 14, 19, st.lightened(0.12), 5, 3)
	b.r(cx - 4, 17, 8, 10, Color("3a2d28"))
	b.ell(cx, 17, 4, 3, Color("3a2d28"))
	b.ell(cx, 22.5, 2.8, 2.5, GOLD)
	b.r(cx - 2.8, 22.5, 5.6, 2, GOLD.darkened(0.15))
	b.l(cx - 4, 17, 8, 10, Color(1, 0.8, 0.45, 0.6))
	b.poly([Vector2(cx - 9, 14), Vector2(cx, 1), Vector2(cx + 9, 14)] as Array[Vector2], sl.darkened(0.1))
	b.poly([Vector2(cx - 9, 14), Vector2(cx, 1), Vector2(cx - 1, 14)] as Array[Vector2], sl.lightened(0.22))
	b.r(cx - 0.75, 0, 1.5, 8, GOLD.lightened(0.2))
	b.r(cx - 3, 2, 6, 1.5, GOLD.lightened(0.2))
	# rose window
	var cols: Array[Color] = [Color("d8483a"), Color("3f78c8"), Color("e8b83c"), Color("3f9a62")]
	b.ell(cx, y + 3, 9, 9, CREAM)
	b.dark(cx - 9, y - 6, 18, 18)
	b.ell(cx, y + 3, 7.8, 7.8, Color("2a2230"))
	for i in 8:
		var a := i * TAU / 8.0
		var p := Vector2(cx, y + 3) + Vector2(cos(a), sin(a)) * 4.8
		b.ell(p.x, p.y, 1.9, 1.9, cols[i % 4])
		b.ell(p.x, p.y, 1.9, 1.9, cols[i % 4].lightened(0.35), true)
	b.ell(cx, y + 3, 2, 2, GOLD)
	b.ell(cx, y + 3, 2, 2, Color("fff0b0"), true)
	# stained glass lancets and door
	for sx in [22.0, w - 28.0]:
		b.r(sx - 1, bot - 18, 8, 13, CREAM)
		for k in 4:
			b.r(sx, bot - 17 + k * 2.8, 3, 2.6, cols[k])
			b.r(sx + 3, bot - 17 + k * 2.8, 3, 2.6, cols[(k + 2) % 4])
			b.l(sx, bot - 17 + k * 2.8, 3, 2.6, cols[k].lightened(0.35))
			b.l(sx + 3, bot - 17 + k * 2.8, 3, 2.6, cols[(k + 2) % 4].lightened(0.35))
	b.wall_finish(16, y + 16, w - 32, bot - y - 16, 0.5)
	b.ell(cx, bot - 11, 8, 6, CREAM)
	b.r(cx - 8, bot - 11, 16, 11, CREAM)
	b.ell(cx, bot - 10, 6, 5, Color("6a3a22"))
	b.door(cx - 6, bot - 10, 12, 10, Color("6a3a22"), CREAM, false)
	b.sconce(cx - 11, bot - 7)
	b.sconce(cx + 11, bot - 7)
	b.steps(cx - 9, bot, 18, 2, Color("c9bda2"))
	b.board(4, h - 19, 36, 17, Color("4a3322"), Color("a8794e"), Color("fff0d0"))
	b.bush(w - 14, h - 8, 5)
	b.bush(w - 25, h - 7, 4)
