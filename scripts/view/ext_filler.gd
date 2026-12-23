class_name ExtFiller
extends RefCounted
## The ordinary buildings between the ones you can use. Same brush and same care, but calmer: muted colours,
## no name boards and no rooftop emblems, so the places that matter still stand out. Each style has a set of
## variants shared across the map, picked by the building's tint.

const CREAM := BPaint.CREAM
const RED := Color("a8402f")
const VARIANTS := {"tower": 8, "shop": 12, "brick": 8, "rough": 8, "warehouse": 8, "house": 14, "mansion": 3, "trailer": 6}


static func key(b: Dictionary) -> String:
	var style: String = b.style if VARIANTS.has(b.style) else "shop"
	return "fill/%s/%d" % [style, int(float(b.tint) * 9973.0) % int(VARIANTS[style])]


static func paint(id: String, b: BPaint) -> void:
	var p := id.split("/")
	var v := int(p[2])
	match p[1]:
		"tower": _tower(b, v)
		"brick": _walkup(b, v, false)
		"rough":
			if v % 4 == 3:
				_shuttered(b, v)
			else:
				_walkup(b, v, true)
		"warehouse": _warehouse(b, v)
		"house": _house(b, v)
		"mansion": ExtEstates.mansion(b, [Color("ddd6c4"), Color("a05c48"), Color("e0cda4")][v], [Color("5a5f66"), Color("4e4a50"), Color("a0583f")][v], v, false)
		"trailer": _trailer(b, v)
		_: _shop(b, v)


static func _pick(list: Array, v: int) -> Color:
	return Color(list[v % list.size()])


static func _tower(b: BPaint, v: int) -> void:
	var w := b.w
	var h := b.h
	var c := _pick(["a8a49c", "b4a07a", "7e8c94", "a8755a", "8fa08c", "c8b48c", "6f7a96", "9a7a68"], v)
	b.pavers(2, 2, w - 4, h - 4, Color("958c78"), 6)
	b.shade(8, 10, w - 10, h - 18, 0.3)
	var rd := h * (0.24 + 0.03 * (v % 3))
	b.roof(4, 4, w - 8, rd, Color("6f6c68"), c.lightened(0.12))
	if v % 2 == 0: # a set-back penthouse floor
		b.roof(w * 0.24, 7, w * 0.52, rd - 8, Color("7f7b74"), c.lightened(0.22))
	else:
		b.stair_hut(10, 9, c)
		b.hvac(28, 10)
	if v % 3 == 0:
		b.tank(w - 18, 14, 6)
	elif v % 3 == 1:
		b.hvac(w - 24, 11)
	else:
		b.r(w - 16, 6, 0.7, 14, BPaint.INK)
		b.r(w - 19, 9, 6.5, 0.5, BPaint.INK)
		b.r(w - 18, 12, 4.5, 0.5, BPaint.INK)
	var y := 3 + rd
	var bot := h - 8
	var body := bot - y
	match v % 4:
		0: # ribbon windows
			b.vg(4, y, w - 8, body, c.lightened(0.06), c.darkened(0.08))
			var n := int((body - 18) / 9.0)
			for j in n:
				var wy := y + 5 + j * 9
				b.vg(8, wy, w - 16, 5, Color("5a7484"), Color("35495a"))
				b.r(8, wy, w - 16, 0.5, c.darkened(0.45))
				b.r(8, wy + 5, w - 16, 0.7, c.lightened(0.3))
				var x := 8.0
				while x < w - 12:
					b.r(x + 6, wy, 0.7, 5, c.darkened(0.2))
					if b.rng.randf() < 0.5:
						b.l(x, wy, 5.8, 5, BPaint.WARM.lerp(Color("bfe0ff"), 0.6 if b.rng.randf() < 0.25 else 0.0).darkened(0.1))
					x += 6.7
		1: # punched windows
			b.brick(4, y, w - 8, body, c, 9, 4.5)
			b.win_grid(6, y + 3, w - 12, body - 20, int((w - 12) / 11.0), int((body - 20) / 11.0), Vector2(5, 6), c.lightened(0.18), 0.5, 1)
		2: # curtain wall of glass
			b.vg(4, y, w - 8, body, Color("86a4ac").lerp(c, 0.25), Color("3f5a68").lerp(c, 0.2))
			b.poly([Vector2(w * 0.5, y), Vector2(w * 0.72, y), Vector2(w * 0.4, bot), Vector2(w * 0.18, bot)] as Array[Vector2], Color(1, 1, 1, 0.12))
			for j in int(body / 7.0):
				b.r(4, y + j * 7, w - 8, 0.7, c.darkened(0.35))
				for i in int((w - 10) / 7.0):
					if j > 0 and b.rng.randf() < 0.38 and y + j * 7 + 7 < bot - 12:
						b.l(5 + i * 7, y + j * 7 + 1, 6, 5.5, BPaint.WARM.darkened(0.12))
			for i in int((w - 8) / 7.0):
				b.r(4 + i * 7, y, 0.7, body, c.darkened(0.3))
		3: # tall piers
			b.vg(4, y, w - 8, body, c, c.darkened(0.12))
			var m := int((w - 12) / 10.0)
			for i in m:
				var x := 7.0 + i * (w - 14) / float(m)
				for j in int((body - 20) / 8.0):
					b.win(x + 2.5, y + 5 + j * 8, 5, 5, c.darkened(0.3), 0.5, 0)
				b.r(x - 0.5, y, 1.8, body - 14, c.lightened(0.24))
				b.r(x + 1.3, y, 0.7, body - 14, c.darkened(0.3))
	b.wall_finish(4, y, w - 8, body)
	b.cornice(3, y - 2, w - 6, c.lightened(0.2), v % 2 == 1)
	if v % 4 == 0: # helipad on the roof
		b.ell(w * 0.5, 7 + rd * 0.5, 9, 6, Color("4a4a50"))
		b.r(w * 0.5 - 3, 6 + rd * 0.5, 0.8, 4, BPaint.CREAM)
		b.r(w * 0.5 + 2, 6 + rd * 0.5, 0.8, 4, BPaint.CREAM)
		b.r(w * 0.5 - 3, 7.5 + rd * 0.5, 6, 0.8, BPaint.CREAM)
	elif v % 4 == 2: # radio mast with a red lamp
		b.r(w * 0.5 - 0.4, 3, 0.8, rd, BPaint.INK)
		b.r(w * 0.5 - 3, 7, 6, 0.5, BPaint.INK)
		b.r(w * 0.5 - 1, 2, 2, 2, Color("e0402a"))
	# lobby
	b.r(5, bot - 13, w - 10, 12, c.darkened(0.42))
	b.dark(5, bot - 13, w - 10, 12)
	for s: float in [10.0, w - 32.0]:
		b.vg(s, bot - 11, 22, 9, Color("8a7a58"), Color("6a5a40"))
		b.l(s, bot - 11, 22, 9, Color(1, 0.82, 0.5, 0.8))
		for i in 3:
			b.r(s + 5 + i * 5.5, bot - 11, 0.7, 9, c.darkened(0.42))
	b.door(w / 2 - 6, bot - 11, 12, 11, Color("3a3632"), c.lightened(0.1))
	b.r(w / 2 - 10, bot - 14, 20, 2, c.lightened(0.3))
	b.planter(8, bot + 2, 12, Color("c88a6a"))
	b.planter(w - 20, bot + 2, 12, Color("c88a6a"))


static func _shop(b: BPaint, v: int) -> void:
	var w := b.w
	var h := b.h
	var c := _pick(["b88468", "a89a80", "7f9a92", "c0a878", "9a6a58", "b0a898", "8a9a7c", "b89478", "a07888", "8c98a4", "c4b08c", "94705a"], v)
	var aw := _pick(["6a7f5a", "9a4a3c", "4a6a80", "8a6a3a", "5a5a6a", "a0703a", "3f6a62"], v * 3 + 1)
	b.pavers(2, 2, w - 4, h - 4, Color("988d76"), 6)
	b.shade(8, 10, w - 10, h - 20, 0.28)
	var y := 34.0
	var bot := h - 10
	if v % 4 == 3:
		ExtShops.gable(b, 2, 5, w - 4, y - 4, _pick(["6a5a52", "7a5444", "5c636c"], v))
		b.vent(w - 20, 9)
	else:
		b.roof(4, 5, w - 8, y - 4, Color("7d766a"), c.lightened(0.16))
		match v % 3:
			0:
				b.hvac(11, 12)
				b.vent(w - 18, 13)
			1:
				b.stair_hut(w - 24, 10, c)
				b.vent(14, 14)
			2:
				b.skylight(14, 12, 22, 10)
				b.hvac(w - 26, 12)
	ExtShops.wall(b, 4, y, w - 8, bot - y, ["brick", "plaster", "planks", "stone"][(v / 2) % 4], c)
	b.cornice(3, y - 1, w - 6, c.lightened(0.25), v % 2 == 0)
	var n := 4 + v % 2
	for i in n: # the flat upstairs
		b.win(roundf(10 + (i + 0.5) * (w - 20) / n - 3.5), y + 9, 7, 10, CREAM.darkened(0.12), 0.45, 1)
	b.wall_finish(4, y, w - 8, bot - y)
	var goods: Array = [aw, Color("c8a868"), CREAM.darkened(0.1), Color("7a5a48")]
	var dx: float = [14.0, w / 2 - 6, w - 27.0][v % 3]
	for span: Vector2 in [Vector2(9, dx - 4), Vector2(dx + 16, w - 9)]:
		if span.y - span.x > 9:
			b.shopfront(span.x, bot - 17, span.y - span.x, 13, CREAM.darkened(0.2), goods, Color("e8b868"))
	b.door(dx, bot - 15, 12, 15, aw.darkened(0.25), CREAM.darkened(0.15))
	b.awning(6, bot - 25, w - 12, 5, aw, aw.lightened(0.12) if v % 2 == 0 else CREAM.darkened(0.1))
	if v % 5 == 1: # a small OPEN sign
		b.neon(w - 26, bot - 15, 9, 3, Color("e86a5a"))
	if v % 2 == 0:
		b.planter(8, bot + 2, 10, Color("c8806a"))
	else:
		b.r(w - 17, bot + 1, 8, 5, Color("6a6a66"))
		b.r(w - 17.5, bot, 9, 1.5, Color("8a8a84"))


static func _walkup(b: BPaint, v: int, rough: bool) -> void:
	var w := b.w
	var h := b.h
	var c := _pick(["94543f", "7f4a3a", "a0664c", "8a5a4a", "9c7458", "76463c", "a87a60", "86604c"], v)
	if rough:
		c = _pick(["7a4a3c", "6e6a60", "8a7450", "5f5a66", "84604a", "667064", "6a4440", "7c7870"], v)
	b.pavers(2, 2, w - 4, h - 4, Color("81786a") if rough else Color("968b76"), 6)
	b.shade(8, 10, w - 10, h - 18, 0.3)
	var rd := h * 0.27
	b.roof(4, 4, w - 8, rd, Color("5f5a56"), c.lightened(0.14))
	if v % 2 == 0:
		b.tank(w - 18, 14, 7)
		b.stair_hut(10, 9, c)
	else:
		b.stair_hut(w - 24, 9, c)
		for i in 3: # washing
			b.r(12 + i * 6, 12, 4, 5 + i % 2, _pick(["c8c4b8", "7a94a8", "b88a78"], i + v))
		b.r(10, 11.5, 22, 0.5, CREAM.darkened(0.2))
	if rough:
		b.poly([Vector2(36, 12), Vector2(50, 10), Vector2(53, 20), Vector2(39, 22)] as Array[Vector2], Color("4a4644"))
	else:
		b.vent(44, 12)
		if v % 3 == 1: # satellite dish
			b.ell(w - 34, 13, 4, 3, Color("d8d6cc"))
			b.r(w - 34.5, 13, 1, 4, BPaint.INK)
	var y := 3 + rd
	var bot := h - 8
	b.brick(4, y, w - 8, bot - y, c, 5, 2.5)
	var cols := maxi(4, int((w - 14) / 17.0))
	var rows := maxi(2, int((bot - y - 6) / 17.0))
	var mid := cols / 2
	for j in rows:
		for i in cols:
			var x := roundf(6 + (i + 0.5) * (w - 12) / cols - 4)
			var wy := roundf(y + 7 + j * (bot - y - 6) / rows)
			if j == rows - 1 and i == mid:
				b.door(x - 1, bot - 14, 10, 14, _pick(["4a5a4a", "5a3a2c", "3a4a5a"], v), CREAM.darkened(0.25), not rough)
				b.steps(x - 2, bot, 12, 2, Color("a89c84"))
				continue
			if rough and b.rng.randf() < 0.4: # boarded up
				b.r(x - 1, wy - 1, 10, 11, c.darkened(0.4))
				b.dark(x - 1, wy - 1, 10, 11)
				b.line(Vector2(x - 1, wy + 1), Vector2(x + 9, wy + 7), 2.4, Color("9a7a54"))
				b.line(Vector2(x + 9, wy + 1), Vector2(x - 1, wy + 7), 2.4, Color("84663f"))
			else:
				b.win(x, wy, 8, 9, CREAM.darkened(0.35 if rough else 0.12), 0.3 if rough else 0.5, 1)
	b.wall_finish(4, y, w - 8, bot - y)
	b.cornice(3, y - 1, w - 6, c.lightened(0.28))
	if not rough: # a striped canopy over the stoop
		var ax := roundf(6 + (mid + 0.5) * (w - 12) / cols - 4) - 4
		b.awning(ax, bot - 19, 18, 4, _pick(["a8402f", "3a6a5a", "2f4a7a", "8a6a2a"], v), CREAM, 4.5)
	if v % 3 != 2: # fire escape
		var fx := 8.0 if v % 2 == 0 else w - 27.0
		for j in rows - 1:
			var fy := y + 18 + j * (bot - y - 6) / rows
			b.r(fx, fy, 18, 1, Color("2a2628"))
			b.r(fx, fy - 4.5, 18, 0.5, Color("2a2628"))
			for k in 7:
				b.r(fx + k * 2.9, fy - 4.5, 0.5, 4.5, Color("2a2628"))
			b.line(Vector2(fx + 2, fy + 1), Vector2(fx + 14, fy + 13), 1, Color("2a2628"))
	if rough:
		var g := _pick(["5a8a8a", "a8607a", "a88a4a"], v) # faded graffiti
		for i in 5:
			b.line(Vector2(10 + i * 4, bot - 4), Vector2(12 + i * 4, bot - 9), 1.2, Color(g, 0.75))
		b.r(w - 20, bot + 1, 10, 5, Color("4f5f52"))
		b.r(w - 20.5, bot, 11, 1.5, Color("6a7a6c"))
		b.speck(4, bot + 1, w - 8, 6, Color("5f584e"), 0.08)
	else:
		b.bush(12, h - 6, 3.4, Color("56733c"))


## A closed-down shop in the bad part of town: shutters, tags, a burnt corner, weeds.
static func _shuttered(b: BPaint, v: int) -> void:
	var w := b.w
	var h := b.h
	var c := _pick(["8a7a68", "6f7a78"], v / 4)
	b.pavers(2, 2, w - 4, h - 4, Color("7a7266"), 6)
	b.shade(8, 12, w - 10, h - 20, 0.3)
	b.roof(4, 8, w - 8, 38, Color("5c5852"), c.lightened(0.1))
	b.poly([Vector2(14, 18), Vector2(34, 15), Vector2(38, 32), Vector2(18, 36)] as Array[Vector2], Color("46423f"))
	b.hvac(w - 28, 18)
	b.vent(w - 40, 26)
	var y := 45.0
	var bot := h - 9
	b.brick(4, y, w - 8, bot - y, c, 5, 2.5)
	b.r(8, y + 5, w - 16, 9, c.darkened(0.35)) # where a sign used to hang
	b.r(9, y + 6, w - 18, 7, c.darkened(0.2))
	b.wall_finish(4, y, w - 8, bot - y)
	for x: float in [9.0, w - 39.0]:
		ExtIndustry.roller(b, x, bot - 19, 30, 19, Color("7c8084"), 0)
		var g := _pick(["4aa09a", "c05a80", "d09a3a", "7a6ac0"], v + int(x))
		for i in 4:
			b.line(Vector2(x + 4 + i * 6, bot - 5), Vector2(x + 7 + i * 6, bot - 14), 1.8, g)
			b.line(Vector2(x + 7 + i * 6, bot - 14), Vector2(x + 10 + i * 6, bot - 6), 1.8, g.lightened(0.2))
	b.door(w / 2 - 4, bot - 15, 8, 15, Color("4a443e"), c.darkened(0.2), false)
	b.sconce(w / 2, bot - 19, Color("ffb86a"))
	b.speck(4, bot + 1, w - 8, 6, Color("5f7a3c"), 0.1)
	b.r(12, bot + 1, 7, 5, Color("4a4a4c"))
	b.r(21, bot + 2, 5, 4, Color("3a3a3e"))


static func _warehouse(b: BPaint, v: int) -> void:
	var w := b.w
	var h := b.h
	var c := _pick(["7c868a", "927058", "80887a", "8a7f70", "6e7c86", "9a8468", "87796e", "748078"], v)
	ExtIndustry.yard(b, Color("726b5e"))
	b.shade(10, 10, w - 14, h - 20, 0.3)
	var big := h > 150
	var rd := h * (0.5 if big else 0.42)
	match v % 3:
		0: ExtIndustry.sawtooth(b, 4, 4, w - 8, rd, 4 if big else 2, c.darkened(0.08))
		1:
			b.r(4, 4, w - 8, rd, BPaint.INK)
			b.ribs(5, 5, w - 10, rd - 2, c.lightened(0.04), 6)
			b.r(5, 4 + rd * 0.45, w - 10, 2, c.lightened(0.3))
			b.shade(5, 5, w - 10, rd * 0.45 - 1, 0.18)
			for i in int(w / 48.0):
				b.vent(18 + i * 46, 4 + rd * 0.6)
		2:
			b.roof(4, 4, w - 8, rd, Color("77716a"), c.lightened(0.15))
			for i in int(w / 48.0):
				b.skylight(12 + i * 46, 12, 22, 9)
				b.hvac(14 + i * 46, 4 + rd * 0.62)
	var y := 3 + rd
	var bot := h - (30.0 if big else 9.0)
	if v % 2 == 0:
		b.ribs(4, y, w - 8, bot - y, c, 4)
	else:
		b.brick(4, y, w - 8, bot - y, c, 6, 3)
	var n := maxi(1, int((w - 26) / 40.0))
	var rh := minf(26, bot - y - 9)
	for i in n:
		ExtIndustry.roller(b, 11 + i * 40, bot - rh, 30, rh, _pick(["8c9498", "a07a50", "6f8a84"], v), 0)
		b.sconce(26 + i * 40, bot - rh - 4)
	b.wall_finish(4, y, w - 8, bot - y)
	b.door(w - 24, bot - 15, 10, 15, Color("3a4448"), CREAM.darkened(0.2))
	b.win(w - 24, y + 7, 11, 6, CREAM.darkened(0.25), 0.5, 2)
	if big:
		var tins: Array[Color] = [Color("5f7f78"), Color("94604c"), Color("a08a58"), Color("5a6f84")]
		for i in 3:
			ExtIndustry.tin(b, 8 + i * 36, h - 25 + (i % 2) * 5, 32, tins[(i + v) % 4])
		b.car(w - 50, h - 20, Color("8a8f92"), true)
	else:
		b.r(8, h - 8, 9, 5, Color("9a7a50"))
		b.r(18, h - 7, 7, 4, Color("8a6a44"))


static func _house(b: BPaint, v: int) -> void:
	var w := b.w
	var h := b.h
	var c := _pick(["d8ccb0", "a8b8b4", "c8a08a", "d0bc88", "b4bfa0", "e0d8c8", "a89a90"], v)
	var rc := _pick(["7a5444", "5c646e", "8a5a48", "5a5a54", "6f4f48"], v)
	b.meadow()
	var flip := v % 2 == 1
	var hw := minf(w * 0.6, 88)
	var hh := minf(h * 0.68, 84)
	var x := w - hw - 8 if flip else 8.0
	var top := 9.0
	# drive and car
	var gx := 8.0 if flip else w - 25.0
	b.pavers(gx, top + hh * 0.42, 16, h - top - hh * 0.42 - 2, Color("aaa08c"), 8)
	b.shade(x + 5, top + 8, hw, hh - 4, 0.28)
	# garage beside the house
	var gy := top + hh * 0.24
	var gw := 22.0
	var gx0 := gx - 3
	ExtShops.gable(b, gx0, gy, gw, hh * 0.3, rc.darkened(0.08))
	b.planks(gx0 + 1, gy + hh * 0.3 - 1, gw - 2, 17, c.darkened(0.06), 3)
	b.wall_finish(gx0 + 1, gy + hh * 0.3 - 1, gw - 2, 17)
	b.r(gx0 + 4, gy + hh * 0.3 + 4, gw - 8, 12, CREAM.darkened(0.05))
	for i in 3:
		b.r(gx0 + 4, gy + hh * 0.3 + 7 + i * 3, gw - 8, 0.5, CREAM.darkened(0.3))
	if v % 3 != 0:
		b.car(gx + 2.5, h - 27, _pick(["8a4a40", "4f6a80", "b8a070", "5f7a5a", "8a8c90"], v))
	# the house
	var rh := hh * 0.52
	if v % 3 == 1:
		ExtEstates.hip(b, x, top, hw, rh, rc)
	else:
		ExtShops.gable(b, x, top, hw, rh, rc)
	ExtEstates.chimney(b, x + (hw - 16 if flip else 8.0), top - 2)
	var y := top + rh - 1
	var bot := top + hh
	ExtShops.wall(b, x + 2, y, hw - 4, bot - y, ["planks", "plaster", "brick"][v % 3], c)
	var dx := x + hw / 2 - 5
	for s: float in [x + 7, x + hw - 17]:
		b.win(s, y + 9, 10, 10, Color.WHITE, 0.6, 2)
		b.r(s - 3, y + 8, 2, 12, rc.lightened(0.1)) # shutters
		b.r(s + 11, y + 8, 2, 12, rc.lightened(0.1))
		b.planter(s - 1, bot - 4, 12, _pick(["c87a80", "d0b060", "c8c4d0"], v))
	b.wall_finish(x + 2, y, hw - 4, bot - y)
	b.door(dx, bot - 16, 10, 16, _pick(["8a4438", "44604e", "3f5a78", "7a5a34"], v), Color.WHITE)
	if v % 4 != 2: # porch roof
		b.poly([Vector2(dx - 6, bot - 17), Vector2(dx + 5, bot - 26), Vector2(dx + 16, bot - 17)] as Array[Vector2], BPaint.INK)
		b.poly([Vector2(dx - 4.5, bot - 17.5), Vector2(dx + 5, bot - 25), Vector2(dx + 14.5, bot - 17.5)] as Array[Vector2], rc.lightened(0.12))
		b.r(dx - 5, bot - 17, 1.5, 17, Color.WHITE)
		b.r(dx + 13.5, bot - 17, 1.5, 17, Color.WHITE)
	b.pavers(dx + 1, bot, 8, h - bot - 2, Color("b4aa94"), 4)
	b.hedge(x + 2, bot + 3, maxf(4, dx - x - 5), 4, Color("56773c"))
	# yard
	var tx := 12.0 if flip else w - 12.0
	ExtEstates.tree(b, x + 9, h - 11, 7, Color("4f7535"))
	if w > 130 or h > 130:
		ExtEstates.tree(b, tx, 14, 9, Color("4a6f33"))
		if h > 130:
			ExtEstates.pool(b, x + 54, h - 34, 32, 18)
			ExtEstates.tree(b, x + 14, h - 38, 8, Color("557a38"))
	elif v % 5 == 0:
		b.r(tx - 5, 10, 9, 8, Color("c0a878")) # sandbox
		b.r(tx - 4, 11, 7, 6, Color("d8c690"))
	b.r(gx - 4 if not flip else gx + 18, h - 8, 1, 5, Color("6a5a48")) # mailbox
	b.r(gx - 5 if not flip else gx + 17, h - 10, 3.5, 2.5, Color("a84a3c"))
	# mown stripes, a flower border and a white picket fence round the yard (open at the drive and the front walk)
	for i in int(w / 12.0):
		if i % 2 == 0:
			b.r(2 + i * 12.0, 2, 12, h - 4, Color(1, 1, 0.75, 0.05))
	var fc := Color("ece6d4")
	var fy := h - 4.0
	_picket(b, 3, 3, w - 4, 3, fc)
	_picket(b, 3, 3, 3, fy, fc)
	_picket(b, w - 4, 3, w - 4, fy, fc)
	if flip:
		_picket(b, 28, fy, dx - 3, fy, fc)
		_picket(b, dx + 13, fy, w - 4, fy, fc)
	else:
		_picket(b, 4, fy, dx - 3, fy, fc)
		_picket(b, dx + 13, fy, gx - 3, fy, fc)
	var fl := [Color("e76f51"), Color("f4d35e"), Color("e28ab0"), Color("f2e9f0")]
	for i in 5: # flower border under the front fence
		var fx := (x + 4 + i * 7.0) if (x + 4 + i * 7.0) < dx - 3 or (x + 4 + i * 7.0) > dx + 14 else -50.0
		b.r(fx, h - 8, 2, 2, fl[(v + i) % fl.size()])


## A run of picket fence between two points on one axis: a rail and posts every 5px.
static func _picket(b: BPaint, x0: float, y0: float, x1: float, y1: float, c: Color) -> void:
	if x1 <= x0 and y1 <= y0:
		return
	if y1 == y0:
		b.r(x0, y0 + 1, x1 - x0, 1, c.darkened(0.25))
		var px := x0
		while px < x1:
			b.r(px, y0 - 1, 1.5, 4, c)
			px += 5.0
	else:
		b.r(x0 + 1, y0, 1, y1 - y0, c.darkened(0.25))
		var py := y0
		while py < y1:
			b.r(x0 - 1, py, 4, 1.5, c)
			py += 5.0


static func _trailer(b: BPaint, v: int) -> void:
	var w := b.w
	var h := b.h
	b.speck(2, 2, w - 4, h - 4, Color(0.35, 0.25, 0.1, 0.35), 0.015)
	var cols := maxi(1, int(w / 96.0))
	for j in maxi(1, int(h / 96.0)):
		for i in cols:
			_one_trailer(b, 8 + i * 96.0, 8 + j * 96.0, v + i * 2 + j * 3)


static func _one_trailer(b: BPaint, x: float, y: float, v: int) -> void:
	var c := _pick(["d8d2c0", "a8b4b0", "c8b48c", "b89a88", "c4c8c4", "a4a888"], v)
	var tr := _pick(["a8503c", "4f7484", "6a7f4a", "b08440"], v)
	b.ell(x + 40, y + 56, 40, 17, Color(0.45, 0.35, 0.2, 0.35)) # worn dirt yard
	b.shade(x + 5, y + 10, 76, 34, 0.3)
	b.r(x, y + 4, 76, 18, BPaint.INK) # rounded tin roof
	b.ribs(x + 1, y + 5, 74, 16, c.lightened(0.1), 6)
	b.r(x + 1, y + 5, 74, 2, Color(1, 1, 1, 0.45))
	b.shade(x + 1, y + 16, 74, 5, 0.14)
	b.vent(x + 14, y + 9)
	b.vent(x + 56, y + 8)
	b.planks(x, y + 21, 76, 17, c, 3)
	b.r(x, y + 32, 76, 2.5, tr)
	for i in 4:
		if i != 2:
			b.win(x + 6 + i * 18, y + 24, 10, 6, tr.lightened(0.2), 0.6, 1)
	b.wall_finish(x, y + 21, 76, 17, 1.5)
	b.door(x + 44, y + 24, 7, 14, tr.darkened(0.15), CREAM.darkened(0.1))
	b.r(x + 42, y + 38, 11, 4, Color("8a6a48"))
	b.r(x + 42, y + 38, 11, 0.5, Color("b89468"))
	for i in 3: # cinder blocks
		b.r(x + 4 + i * 28, y + 38, 6, 2.5, Color("7a766e"))
	if v % 2 == 0: # awning and lawn chairs
		b.awning(x + 6, y + 37, 28, 6, tr, CREAM.darkened(0.08))
		b.r(x + 10, y + 50, 4, 4, Color("5f8a8a"))
		b.r(x + 17, y + 50, 4, 4, Color("b0704a"))
	b.car(x + 50, y + 54, _pick(["8a5a40", "5a6f7a", "7a7f5a", "a08a5a"], v), true)
	b.r(x + 51, y + 55, 8, 9, Color("5a4a3a"))
	b.r(x + 4, y + 60, 6, 7, Color("8a8a84")) # propane
	b.r(x + 4, y + 60, 6, 1.5, Color("c0c0b8"))
	var wood := Color("8a6a45")
	b.r(x + 2, y + 90, 90, 1.5, wood.lightened(0.2)) # fence along the front of the yard
	var fx := x + 2
	while fx < x + 92:
		b.r(fx, y + 87, 2, 6, wood)
		fx += 9.0
	b.r(x + 62, y + 68, 28, 16, Color("6b5034")) # vegetable patch
	for k in 4:
		b.r(x + 64, y + 70 + k * 4, 24, 1.2, Color("4f7a35"))
		for m in 5:
			b.r(x + 65 + m * 5, y + 69 + k * 4, 2, 2, Color("7fb04a") if (k + m) % 2 == 0 else Color("c0603a"))
	if v % 2 == 1: # a round hay bale by the fence
		b.ell(x + 20, y + 80, 7, 6, Color(0, 0, 0, 0.18))
		b.ell(x + 19, y + 79, 7, 6, Color("d4b655"))
		b.ell(x + 19, y + 79, 3, 2.5, Color("b8993f"))
	if v % 3 == 0: # tyre planter and flamingo
		b.ell(x + 26, y + 66, 5, 4, BPaint.INK)
		b.ell(x + 26, y + 65.5, 3, 2.2, Color("5f8a3c"))
		b.ell(x + 36, y + 62, 2, 1.6, Color("e88aa8"))
		b.r(x + 37, y + 58, 1, 4, Color("e88aa8"))
		b.r(x + 36, y + 63, 0.5, 5, Color("7a5a5a"))
