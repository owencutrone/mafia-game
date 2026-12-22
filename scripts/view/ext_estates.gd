class_name ExtEstates
extends RefCounted
## The mansions and everything out in the suburbs and the countryside.

const GOLD := BPaint.GOLD
const CREAM := BPaint.CREAM
const RED := Color("c0392f")
const WOOD := Color("7a4a2c")
const IDS := ["manor_whitfield", "manor_carrington", "manor_vandermeer", "country_club", "academy", "library", "mall", "gas_go", "chapel",
	"elementary", "farm_hollis", "orchard", "motel", "fruit_stand", "truckstop", "gasstation", "feedstore"]


static func paint(pid: String, b: BPaint) -> void:
	match pid:
		"manor_whitfield": mansion(b, Color("ece2cc"), Color("55606e"), 0)
		"manor_carrington": mansion(b, Color("b05a42"), Color("4a4650"), 1)
		"manor_vandermeer": mansion(b, Color("f0d8a4"), Color("b8573a"), 2)
		"country_club": _country_club(b)
		"academy": _academy(b)
		"library": _library(b)
		"mall": _mall(b)
		"gas_go": _gas(b, Color("d8402f"), Color("f4ead5"), true)
		"gasstation": _gas(b, Color("2f6a8a"), Color("e8c04a"), false)
		"truckstop": _truckstop(b)
		"chapel": _chapel(b)
		"elementary": _elementary(b)
		"farm_hollis": _farm(b)
		"orchard": _orchard(b)
		"motel": _motel(b)
		"fruit_stand": _fruit_stand(b)
		"feedstore": _feedstore(b)


## A hipped roof: four slopes, each catching the light differently.
static func hip(b: BPaint, x: float, y: float, w: float, h: float, c: Color) -> void:
	var i := minf(h * 0.5, w * 0.3)
	b.r(x, y, w, h, BPaint.INK)
	b.shingles(x + 1, y + 1, w - 2, h - 2, c)
	b.poly([Vector2(x + 1, y + 1), Vector2(x + w - 1, y + 1), Vector2(x + w - i, y + h * 0.42), Vector2(x + i, y + h * 0.42)] as Array[Vector2], Color(0.07, 0.03, 0.12, 0.28))
	b.poly([Vector2(x + 1, y + 1), Vector2(x + i, y + h * 0.42), Vector2(x + 1, y + h - 1)] as Array[Vector2], Color(1, 0.95, 0.8, 0.16))
	b.poly([Vector2(x + w - 1, y + 1), Vector2(x + w - 1, y + h - 1), Vector2(x + w - i, y + h * 0.42)] as Array[Vector2], Color(0.07, 0.03, 0.12, 0.2))
	b.r(x + i, y + h * 0.42 - 1, w - i * 2, 2, c.lightened(0.35))
	b.line(Vector2(x + 1, y + h - 1), Vector2(x + i, y + h * 0.42), 1, c.lightened(0.25))
	b.line(Vector2(x + w - 1, y + h - 1), Vector2(x + w - i, y + h * 0.42), 1, c.darkened(0.25))
	b.r(x - 0.5, y + h - 1.5, w + 1, 2, CREAM)


static func chimney(b: BPaint, x: float, y: float) -> void:
	b.shade(x + 2, y + 4, 8, 9, 0.3)
	b.r(x - 0.5, y - 0.5, 8, 11, BPaint.INK)
	b.brick(x, y, 7, 10, Color("9a4a36"), 3, 2)
	b.r(x - 0.5, y - 0.5, 8, 2, Color("c8b89a"))
	b.anim.append({"k": "smoke", "p": Vector2(x + 3.5, y)})


static func pool(b: BPaint, x: float, y: float, w: float, h: float) -> void:
	b.r(x - 3, y - 3, w + 6, h + 6, Color("d8ccb0"))
	b.r(x - 1, y - 1, w + 2, h + 2, CREAM)
	b.vg(x, y, w, h, Color("3fa8c0"), Color("6ad0dc"))
	b.shade(x, y, w, 1.5, 0.25)
	b.l(x, y, w, h, Color(0.4, 0.9, 1.0, 0.75))
	for i in 5:
		b.r(x + 2 + b.rng.randf() * (w - 8), y + 2 + b.rng.randf() * (h - 4), 4, 0.5, Color(1, 1, 1, 0.6))
	b.glows.append({"p": Vector2(x + w / 2, y + h / 2), "r": 22.0, "c": Color("5ad0e8")})


static func tree(b: BPaint, x: float, y: float, rad: float, c := Color("41702f")) -> void:
	b.ell(x + rad * 0.4, y + rad * 0.55, rad, rad * 0.8, Color(0.07, 0.03, 0.12, 0.28))
	b.ell(x, y, rad, rad * 0.95, c.darkened(0.35))
	b.ell(x - rad * 0.1, y - rad * 0.15, rad * 0.86, rad * 0.78, c)
	for i in 5:
		var a := b.rng.randf() * TAU
		b.ell(x - rad * 0.2 + cos(a) * rad * 0.4, y - rad * 0.25 + sin(a) * rad * 0.35, rad * 0.26, rad * 0.22, c.lightened(0.14))


## A grand house behind gates. kind 0 = white classical, 1 = brick Tudor-Georgian, 2 = Spanish villa.
static func mansion(b: BPaint, c: Color, roof_c: Color, kind: int, named := true) -> void:
	var w := b.w
	var h := b.h
	var cx := w / 2
	var stone := Color("d6cbb2")
	b.lawn(2, 2, w - 4, h - 4, Color("66923f"))
	for i in int(w / 12.0): # mown stripes
		if i % 2 == 0:
			b.r(2 + i * 12, 2, 12, h - 4, Color(1, 1, 0.8, 0.06))
	# gravel drive with a turning circle and fountain
	b.r(cx - 9, h - 24, 18, 22, stone)
	b.ell(cx, h - 32, 34, 17, stone.darkened(0.12))
	b.ell(cx, h - 32, 33, 16, stone)
	b.speck(cx - 26, h - 42, 52, 20, stone.darkened(0.15), 0.06)
	b.ell(cx, h - 31, 13, 7.5, Color("6f9a44"))
	b.ell(cx, h - 32, 9, 6, BPaint.INK)
	b.ell(cx, h - 32, 8.4, 5.4, CREAM)
	b.ell(cx, h - 32, 6.8, 4, Color("4fa8c0"))
	b.ell(cx, h - 32, 6.8, 4, Color(0.45, 0.85, 1.0, 0.8), true)
	b.ell(cx, h - 34, 2.4, 1.8, CREAM)
	b.r(cx - 0.5, h - 39, 1, 5, Color("d8f0f8"))
	b.glows.append({"p": Vector2(cx, h - 32), "r": 26.0, "c": Color("8ad8f0")})
	# wings, then the main block standing forward of them
	var top := 8.0
	var bot := h - 50.0
	var ww := w - 34
	var wx := cx - ww / 2
	b.shade(wx + 6, top + 10, ww, bot - top - 2, 0.3)
	hip(b, wx, top + 6, ww, 34, roof_c.darkened(0.06))
	var wy := top + 39
	_wall(b, wx + 2, wy, ww - 4, bot - wy, c, kind)
	for s in [0, 1]:
		for i in 3:
			b.win(wx + 9 + i * 13 + s * (ww - 52), wy + 7, 7, minf(13.0, bot - wy - 11), CREAM, 0.75, 1)
			b.planter(wx + 8.5 + i * 13 + s * (ww - 52), bot - 3, 8, [Color("e87a9a"), RED, Color("f0b040")][kind])
	b.wall_finish(wx + 2, wy, ww - 4, bot - wy)
	var mw := 66.0
	var mx := cx - mw / 2
	b.shade(mx + mw, top + 12, 5, bot - top - 8, 0.3)
	hip(b, mx - 3, top - 4, mw + 6, 34, roof_c)
	chimney(b, mx + 3, top - 3)
	chimney(b, mx + mw - 10, top - 3)
	var my := top + 29
	var mb := bot + 4
	_wall(b, mx, my, mw, mb - my, c.lightened(0.05), kind)
	for i in 5:
		b.win(mx + 6 + i * 12.0, my + 5, 6, 8, CREAM, 0.8, 1)
		if i != 2:
			b.win(mx + 6 + i * 12.0, my + 20, 6, 11, CREAM, 0.8, 1)
	b.wall_finish(mx, my, mw, mb - my)
	match kind:
		0:
			for i in 4:
				b.column(cx - 21 + i * 12.6, my + 3, 4, mb - my - 3, Color("fbf6ea"))
			b.pediment(cx, my - 9, 52, 13, Color("fbf6ea"))
			b.ell(cx, my - 1, 2.4, 2.4, GOLD)
		1:
			for s in [-1.0, 1.0]: # ivy and gables
				for i in 16:
					b.ell(cx + s * (mw / 2 - 3) + b.rng.randf_range(-3, 3), mb - i * 2.2, 2.4, 2, Color("44702f").lightened(b.rng.randf() * 0.2))
				b.poly([Vector2(cx + s * 21 - 10, my + 2), Vector2(cx + s * 21, my - 12), Vector2(cx + s * 21 + 10, my + 2)] as Array[Vector2], CREAM)
				b.poly([Vector2(cx + s * 21 - 7.5, my + 1), Vector2(cx + s * 21, my - 9), Vector2(cx + s * 21 + 7.5, my + 1)] as Array[Vector2], c)
				b.win(cx + s * 21 - 2, my - 5, 4, 5, CREAM, 1.0, 0)
		2:
			b.r(cx - 7, top - 5, 14, 24, BPaint.INK) # bell tower
			_wall(b, cx - 6, top + 1, 12, 17, c.lightened(0.1), 2)
			b.ell(cx, top + 9, 3, 3, Color("4a2f24"))
			b.r(cx - 3, top + 9, 6, 7, Color("4a2f24"))
			b.l(cx - 3, top + 7, 6, 9, Color(1, 0.8, 0.45, 0.7))
			b.poly([Vector2(cx - 8, top + 2), Vector2(cx, top - 6), Vector2(cx + 8, top + 2)] as Array[Vector2], roof_c.lightened(0.15))
			for i in 5: # arcade
				b.ell(cx - 24 + i * 12, my + 20, 4.6, 4, CREAM)
	b.door(cx - 5, mb - 15, 10, 15, [Color("2a3a4a"), Color("5a1f1c"), Color("6a3a20")][kind], CREAM, false)
	b.ell(cx, mb - 15.5, 5, 3.4, BPaint.WARM.darkened(0.2))
	b.ell(cx, mb - 15.5, 5, 3.4, BPaint.WARM, true)
	b.sconce(cx - 9, mb - 9)
	b.sconce(cx + 9, mb - 9)
	b.steps(cx - 9, mb, 18, 3, stone.lightened(0.1))
	# grounds: pool one side, tennis or garden the other
	pool(b, 12, h - 42, 28, 17)
	for i in 3:
		b.r(12 + i * 10, h - 20, 6, 3, [CREAM, RED, CREAM][i])
	if kind == 1:
		b.r(w - 46, h - 48, 34, 30, Color("4a8a5a"))
		b.frame(w - 43, h - 45, 28, 24, Color(1, 1, 1, 0.85), 0.7)
		b.r(w - 29.5, h - 45, 0.7, 24, Color(1, 1, 1, 0.85))
		b.r(w - 46, h - 33.5, 34, 1, Color("e8e8e0"))
	else:
		for i in 2: # knot garden
			for j in 2:
				b.hedge(w - 46 + i * 18, h - 46 + j * 14, 15, 11, Color("3f6b2f"))
				b.r(w - 43 + i * 18, h - 44 + j * 14, 9, 5, [Color("e87a9a"), Color("f4d25a"), Color("f4f0f8"), RED][i * 2 + j])
	# hedge, gateposts and the name on the gate
	b.hedge(3, h - 10, cx - 34, 6)
	b.hedge(cx + 31, h - 10, w - cx - 34, 6)
	b.hedge(3, 3, 5, h - 12)
	b.hedge(w - 8, 3, 5, h - 12)
	for s in [-1.0, 1.0]:
		tree(b, cx + s * (w / 2 - 13), 14, 7)
		b.r(cx + s * 31 - 3, h - 15, 6, 12, BPaint.INK)
		b.r(cx + s * 31 - 2.5, h - 14.5, 5, 11, stone)
		b.both(cx + s * 31 - 1.5, h - 17, 3, 3, BPaint.WARM)
		b.glows.append({"p": Vector2(cx + s * 31, h - 15), "r": 14.0, "c": BPaint.WARM})
	if named:
		b.board(cx - 27, h - 17, 54, 13, Color("23232a"), GOLD, Color("f8e4b0"))


static func _wall(b: BPaint, x: float, y: float, w: float, h: float, c: Color, kind: int) -> void:
	ExtShops.wall(b, x, y, w, h, ["stone", "brick", "plaster"][kind], c)


static func _country_club(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("f2eee2")
	var gr := Color("2f5f48")
	b.meadow()
	# golf: fairway, green, bunkers, flags
	b.ell(w - 46, h - 40, 40, 30, Color("7aa84a"))
	b.ell(w - 40, h - 44, 22, 15, Color("94c25c"))
	b.ell(w - 70, h - 24, 11, 6, Color("d8c288"))
	b.ell(w - 70, h - 23, 9, 4.6, Color("eadca8"))
	b.ell(w - 16, h - 22, 8, 7, Color("d8c288"))
	b.ell(w - 16, h - 21, 6.6, 5.6, Color("eadca8"))
	b.r(w - 38, h - 46, 2, 1, BPaint.INK)
	b.anim.append({"k": "flag", "p": Vector2(w - 37, h - 62), "h": 16.0, "c": RED})
	b.ell(w - 28, 26, 19, 13, Color("3f7f94"))
	b.ell(w - 30, 24, 15, 9, Color("5aa0b0"))
	# clubhouse
	var cw := w * 0.58
	b.shade(18, 14, cw, 74, 0.3)
	hip(b, 10, 6, cw, 44, gr)
	for i in 4:
		var dx := 24.0 + i * (cw - 40) / 3.0
		b.poly([Vector2(dx - 7, 34), Vector2(dx, 24), Vector2(dx + 7, 34)] as Array[Vector2], CREAM)
		b.r(dx - 5, 33, 10, 9, c)
		b.win(dx - 2.5, 33, 5, 7, CREAM, 0.8, 1)
	var cx := 10 + cw / 2
	b.r(cx - 6, 3, 12, 16, BPaint.INK) # clock cupola
	b.r(cx - 5, 8, 10, 10, c)
	b.poly([Vector2(cx - 7, 9), Vector2(cx, 1), Vector2(cx + 7, 9)] as Array[Vector2], gr.lightened(0.2))
	b.ell(cx, 13, 3.4, 3.4, GOLD)
	b.ell(cx, 13, 2.6, 2.6, Color.WHITE)
	b.ell(cx, 13, 2.6, 2.6, BPaint.WARM, true)
	b.r(cx - 0.3, 11, 0.6, 2, BPaint.INK)
	var y := 49.0
	var bot := 92.0
	b.planks(12, y, cw - 4, bot - y, c, 3)
	for i in 7:
		if i != 3:
			b.win(18 + i * (cw - 24) / 7.0, y + 21, 10, 14, gr, 0.9, 2)
	b.wall_finish(12, y, cw - 4, bot - y)
	b.door(cx - 7, bot - 17, 14, 17, gr, CREAM)
	b.r(8, bot - 3, cw + 4, 9, Color("b88a5a")) # veranda
	b.planks(8, bot - 3, cw + 4, 9, Color("b88a5a"), 2)
	for i in 9:
		b.r(9 + i * (cw + 0) / 8.0, y + 16, 2, bot - y - 11, Color.WHITE)
	b.board(cx - 48, y - 1, 96, 16, gr.darkened(0.25), GOLD, Color("f8ecc0"))
	b.pavers(cx - 9, bot + 6, 18, h - bot - 8, Color("d6cbb2"), 5)
	for i in 3: # parasols
		var px := 22.0 + i * 20
		b.ell(px + 2, h - 26, 8, 5, Color(0.07, 0.03, 0.12, 0.3))
		b.ell(px, h - 30, 8, 6.5, gr)
		b.poly([Vector2(px, h - 30), Vector2(px - 8, h - 30), Vector2(px - 4, h - 35.5)] as Array[Vector2], CREAM)
		b.poly([Vector2(px, h - 30), Vector2(px + 8, h - 30), Vector2(px + 4, h - 24.5)] as Array[Vector2], CREAM)
	for i in 2: # golf carts
		b.car(cx + 16 + i * 14, h - 34, [CREAM, gr][i])
	tree(b, 12, h - 12, 7)
	tree(b, w - 12, 50, 8)
	tree(b, w - 94, h - 12, 7)


static func _academy(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("9a4a38")
	var cx := w / 2
	b.meadow()
	b.pavers(cx - 10, h - 48, 20, 46, Color("cbbf9f"), 5)
	b.pavers(20, h - 36, w - 40, 9, Color("cbbf9f"), 5)
	b.shade(16, 16, w - 24, 78, 0.3)
	hip(b, 10, 10, w - 20, 38, Color("4f5866"))
	var y := 47.0
	var bot := 94.0
	b.brick(12, y, w - 24, bot - y, c, 5, 2.5)
	b.r(12, bot - 22, w - 24, 2, CREAM)
	b.win_grid(14, y + 3, 60, 22, 4, 1, Vector2(8, 12), CREAM, 0.5, 1)
	b.win_grid(w - 74, y + 3, 60, 22, 4, 1, Vector2(8, 12), CREAM, 0.5, 1)
	b.win_grid(14, bot - 21, 60, 19, 4, 1, Vector2(8, 12), CREAM, 0.5, 1)
	b.win_grid(w - 74, bot - 21, 60, 19, 4, 1, Vector2(8, 12), CREAM, 0.5, 1)
	b.wall_finish(12, y, w - 24, bot - y)
	b.r(cx - 19, 5, 38, bot - 5, BPaint.INK) # clock tower
	b.brick(cx - 18, 20, 36, bot - 20, c.lightened(0.08), 5, 2.5)
	b.poly([Vector2(cx - 21, 21), Vector2(cx, 1), Vector2(cx + 21, 21)] as Array[Vector2], Color("5f6a7a"))
	b.poly([Vector2(cx, 1), Vector2(cx + 21, 21), Vector2(cx, 21)] as Array[Vector2], Color("434c5a"))
	b.r(cx - 20, 20, 40, 2.5, CREAM)
	b.ell(cx, 33, 8, 8, CREAM)
	b.ell(cx, 33, 6.8, 6.8, Color.WHITE)
	b.ell(cx, 33, 6.8, 6.8, BPaint.WARM, true)
	b.r(cx - 0.5, 28, 1, 5.5, BPaint.INK)
	b.r(cx, 32.5, 4, 1, BPaint.INK)
	b.ell(cx, bot - 14, 9, 8, CREAM)
	b.r(cx - 9, bot - 14, 18, 14, CREAM)
	b.door(cx - 6, bot - 14, 12, 14, Color("2a3a5a"), CREAM)
	b.board(cx - 42, 47, 84, 16, Color("22304e"), GOLD, Color("fff0c8"))
	b.steps(cx - 9, bot, 18, 3, Color("d6cbb2"))
	b.anim.append({"k": "flag", "p": Vector2(28, h - 30), "h": 20.0, "c": Color("2a5fb0")})
	for p in [Vector2(18, h - 14), Vector2(44, h - 12), Vector2(w - 18, h - 14), Vector2(w - 44, h - 12)]:
		tree(b, p.x, p.y, 8, Color("5a7a2f"))
	b.hedge(12, bot + 3, 56, 5)
	b.hedge(w - 68, bot + 3, 56, 5)


static func _library(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("d8caa8")
	var cx := w / 2
	b.meadow()
	b.pavers(cx - 16, h - 12, 32, 10, Color("cbbf9f"), 5)
	b.shade(10, 10, w - 14, h - 24, 0.3)
	b.roof(6, 5, w - 12, 34, Color("8c846e"), c)
	b.skylight(cx - 24, 11, 48, 18)
	b.hvac(14, 13)
	b.hvac(w - 26, 13)
	var y := 38.0
	var bot := h - 12
	b.brick(6, y, w - 12, bot - y, c, 10, 5)
	for s in [0, 1]:
		for i in 3: # tall reading-room windows
			var x: float = 13.0 + i * 13 + s * (w - 60)
			b.ell(x + 4, y + 21, 4.6, 4, CREAM)
			b.win(x, y + 21, 8, 18, CREAM, 1.0, 1)
	b.wall_finish(6, y, w - 12, bot - y)
	b.r(cx - 20, y + 17, 40, bot - y - 17, Color("5a4632"))
	b.l(cx - 18, y + 19, 36, bot - y - 19, Color(1, 0.8, 0.45, 0.5))
	b.door(cx - 6, bot - 17, 12, 17, Color("6a3f24"), GOLD)
	for i in 4:
		b.column(cx - 21 + i * 12.4, y + 17, 5, bot - y - 17)
	b.board(18, y - 1, w - 36, 16, Color("3a4a34"), GOLD, Color("fff0c8"))
	b.steps(cx - 21, bot, 42, 3, Color("ddd2b8"))
	for s in [-1.0, 1.0]: # giant books as bookends
		var bx: float = cx + s * 44
		for i in 3:
			var bc: Color = [RED, Color("2a6a9a"), Color("3a7a4a")][i]
			b.r(bx - 9 + i * 1.5, h - 6 - i * 3.2, 15, 3.2, BPaint.INK)
			b.r(bx - 8.5 + i * 1.5, h - 5.6 - i * 3.2, 14, 2.4, bc)
			b.r(bx + 3 + i * 1.5, h - 5.2 - i * 3.2, 2.5, 1.6, CREAM)
	b.bush(14, h - 8, 5)
	b.bush(w - 14, h - 8, 5)


static func _mall(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("ead8b4")
	var cx := w / 2
	var asph := Color("565050")
	b.r(2, 2, w - 4, h - 4, asph)
	b.speck(2, 2, w - 4, h - 4, asph.lightened(0.1), 0.03)
	b.shade(10, 10, w - 14, 82, 0.3)
	b.roof(5, 4, w - 10, 48, Color("9a8f78"), c)
	b.skylight(cx - 44, 14, 88, 14)
	for i in 3:
		b.hvac(16 + i * 16, 13)
		b.hvac(w - 28 - i * 16, 13)
		b.vent(20 + i * 18, 32)
		b.vent(w - 26 - i * 18, 32)
	var y := 50.0
	var bot := 92.0
	b.brick(5, y, w - 10, bot - y, c, 12, 6)
	for i in 3: # supergraphic stripes
		b.r(5, y + 5 + i * 3, w - 10, 3, [Color("e2682e"), Color("f0b040"), Color("a8432a")][i])
	var shops: Array = [[Color("2a8a7a"), CREAM], [Color("c0392f"), CREAM], [Color("7a4a9a"), Color("f0d8f0")], [Color("2a6ab0"), Color("f8d25a")]]
	for i in 4:
		var x := 11.0 + (i % 2) * 38 + (0.0 if i < 2 else w - 96)
		b.shopfront(x, bot - 16, 32, 13, CREAM, [shops[i][0], Color("f8d25a"), CREAM, RED])
		b.awning(x - 1, bot - 22, 34, 5, shops[i][0], shops[i][1])
	b.wall_finish(5, y, w - 10, bot - y)
	b.poly([Vector2(cx - 34, bot), Vector2(cx - 34, y + 2), Vector2(cx, y - 12), Vector2(cx + 34, y + 2), Vector2(cx + 34, bot)] as Array[Vector2], BPaint.INK)
	b.poly([Vector2(cx - 33, bot), Vector2(cx - 33, y + 3), Vector2(cx, y - 10.5), Vector2(cx + 33, y + 3), Vector2(cx + 33, bot)] as Array[Vector2], Color("e2682e"))
	b.dark(cx - 34, y - 12, 68, bot - y + 12)
	b.r(cx - 26, y + 19, 52, bot - y - 19, Color("3a5a62"))
	b.vg(cx - 25, y + 20, 50, bot - y - 20, Color("8cc4c8"), Color("4a7a80"))
	b.l(cx - 25, y + 20, 50, bot - y - 20, Color("ffd890"))
	for i in 5:
		b.r(cx - 25 + i * 12.2, y + 20, 1, bot - y - 20, Color("3a5a62"))
	b.door(cx - 9, bot - 14, 18, 14, Color("2a4a50"), CREAM)
	b.ell(cx, y - 3, 4.5, 4.5, Color("f8d25a")) # sunny logo
	b.ell(cx, y - 3, 4.5, 4.5, Color("ffe89a"), true)
	b.board(cx - 42, y + 3, 84, 16, Color("7a2a18"), Color("f8d25a"), Color("fff0b8"))
	b.r(5, bot, w - 10, 6, Color("c8bca0"))
	b.r(5, bot + 5.5, w - 10, 1, Color("8a7e68"))
	# car park
	var cols: Array[Color] = [RED, Color("2a6a9a"), CREAM, Color("d8a03a"), Color("4a7a4a"), Color("7a4a34")]
	for i in 15:
		var x := 9.0 + i * (w - 18) / 15.0
		b.r(x, h - 38, 0.7, 26, CREAM.darkened(0.15))
		if i != 7 and b.rng.randf() < 0.7:
			b.car(x + 2, h - 36, cols[b.rng.randi() % 6])
	for x in [6.0, w - 12.0]:
		b.r(x, h - 9, 6, 5, Color("4c7a35"))
		b.both(x + 2, h - 14, 2, 2, BPaint.WARM)
		b.glows.append({"p": Vector2(x + 3, h - 13), "r": 26.0, "c": BPaint.WARM})


static func _gas(b: BPaint, c1: Color, c2: Color, smart: bool) -> void:
	var w := b.w
	var h := b.h
	var ground := Color("8a857a") if smart else Color("9a8a62")
	b.r(2, 2, w - 4, h - 4, ground)
	b.speck(2, 2, w - 4, h - 4, ground.darkened(0.14), 0.05)
	b.ell(w * 0.7, h - 12, 7, 3, ground.darkened(0.25)) # oil stain
	# shop at the back
	b.shade(8, 10, w - 14, 38, 0.28)
	b.roof(5, 4, w - 10, 20, Color("7c766a"), CREAM if smart else Color("b8a888"))
	b.hvac(10, 8, 9, 5)
	ExtShops.wall(b, 5, 23, w - 10, 26, "plaster" if smart else "planks", CREAM if smart else Color("c8b48a"))
	b.r(5, 40, w - 10, 2, c1)
	b.wall_finish(5, 23, w - 10, 26)
	b.shopfront(12, 30, w * 0.4 - 12, 13, c1, [RED, Color("f8d25a"), Color("2a6ab0"), CREAM])
	b.door(w * 0.45, 32, 10, 17, c1, CREAM)
	b.r(w - 36, 30, 25, 19, BPaint.INK) # service bay
	b.ribs(w - 35, 31, 23, 17, Color("c8c4b8"), 24)
	for i in 5:
		b.r(w - 35, 33 + i * 3, 23, 0.5, Color("8a867c"))
	# canopy
	var cy := 53.0
	var ch := 20.0
	b.shade(10, cy + 14, w - 18, 22, 0.32)
	for x in [16.0, w - 20.0]:
		b.r(x, cy + ch, 4, 14, CREAM)
		b.r(x + 2.5, cy + ch, 1.5, 14, CREAM.darkened(0.3))
	for x in [w * 0.33, w * 0.62]: # pumps
		b.r(x - 7, h - 10, 14, 4, Color("b8b2a2"))
		for k in [-5.0, 1.0]:
			b.r(x + k, h - 21, 5, 13, BPaint.INK)
			b.r(x + k + 0.5, h - 20.5, 4, 12, c1)
			b.both(x + k + 1, h - 19.5, 3, 3, CREAM)
			b.r(x + k + 0.5, h - 14, 4, 1, c2)
	b.r(8, cy, w - 16, ch + 6, BPaint.INK)
	b.r(9, cy + 1, w - 18, ch - 1, CREAM.darkened(0.04))
	b.r(9, cy + 1, w - 18, 1, Color.WHITE)
	b.r(9, cy + 1, 3, ch - 1, c2)
	b.r(w - 12, cy + 1, 3, ch - 1, c2)
	b.r(9, cy + ch, w - 18, 5, c1)
	b.r(9, cy + ch, w - 18, 1.5, c2)
	b.l(9, cy + ch + 2, w - 18, 2.5, Color("fff4d0"))
	b.glows.append({"p": Vector2(w * 0.3, h - 14), "r": 36.0, "c": Color("ffeebb")})
	b.glows.append({"p": Vector2(w * 0.7, h - 14), "r": 36.0, "c": Color("ffeebb")})
	b.board(15, cy + 3, w - 30, 14, c1.darkened(0.2), c2, Color.WHITE)
	if not smart:
		b.r(8, h - 12, 7, 8, RED) # soda cooler and tyres
		b.r(8, h - 12, 7, 2, CREAM)
	for i in 3:
		b.ell(w - 10, h - 7 - i * 2.5, 4, 2.4, BPaint.INK)
		b.ell(w - 10, h - 7.6 - i * 2.5, 2, 1, Color("5a5a5e"))


static func _truckstop(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("b8522e")
	b.r(2, 2, w - 4, h - 4, Color("6e665c"))
	b.speck(2, 2, w - 4, h - 4, Color("5c554c"), 0.05)
	b.shade(8, 10, w - 14, 46, 0.3)
	b.roof(5, 4, w - 10, 20, Color("7c7468"), Color("d8c8a4"))
	b.hvac(11, 9, 9, 5)
	b.hvac(w - 24, 9, 9, 5)
	var y := 23.0
	var bot := 58.0
	b.planks(5, y, w - 10, bot - y, Color("8a4a30"), 3)
	b.shopfront(11, y + 18, 44, 12, CREAM, [RED, CREAM, Color("e8b04a")])
	b.wall_finish(5, y, w - 10, bot - y)
	b.door(w - 33, bot - 15, 11, 15, c, CREAM)
	b.board(9, y - 1, w - 18, 16, c, Color("f8d25a"), Color("fff4d0"))
	b.bulbs(Vector2(9, y - 1), Vector2(w - 9, y - 1), 12)
	for r in 2: # two big rigs
		var ty := h - 34.0 + r * 15
		b.shade(12, ty + 3, 74, 12, 0.35)
		b.r(9, ty, 52, 12, BPaint.INK)
		b.r(9.5, ty + 0.5, 51, 11, [Color("e8e2d0"), Color("3a7a9a")][r])
		b.r(9.5, ty + 0.5, 51, 1.5, Color.WHITE)
		b.r(9.5, ty + 5, 51, 2, [c, CREAM][r])
		b.r(63, ty + 0.5, 17, 11, BPaint.INK)
		b.r(63.5, ty + 1, 16, 10, [Color("b8302c"), Color("2a5a3a")][r])
		b.r(70, ty + 1.5, 4, 9, Color("2c3a48"))
		b.r(66, ty, 1.5, 1.5, Color("d8dce0"))
		b.both(79.5, ty + 1.5, 1, 2, BPaint.WARM)
		b.both(79.5, ty + 8.5, 1, 2, BPaint.WARM)


static func _chapel(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("f4f1e6")
	var sl := Color("5a6472")
	b.meadow()
	b.pavers(38, h - 14, 14, 12, Color("cbbf9f"), 5)
	# nave runs off to the right of the steeple
	b.shade(34, 20, w - 42, h - 34, 0.3)
	ExtShops.gable(b, 30, 14, w - 40, 38, sl)
	var y := 51.0
	var bot := h - 13
	b.planks(32, y, w - 44, bot - y, c, 3)
	var cols: Array[Color] = [Color("d8483a"), Color("3f78c8"), Color("e8b83c"), Color("3f9a62")]
	for i in 4:
		var x := 68.0 + i * 15
		b.ell(x + 3.5, y + 11, 4.4, 4, CREAM.darkened(0.15))
		b.r(x - 0.8, y + 11, 8.6, 13, CREAM.darkened(0.15))
		for k in 4:
			for m in 2:
				b.r(x + m * 3.6, y + 10 + k * 3.2, 3.3, 3, cols[(k + m * 2 + i) % 4])
				b.l(x + m * 3.6, y + 10 + k * 3.2, 3.3, 3, cols[(k + m * 2 + i) % 4].lightened(0.35))
	b.wall_finish(32, y, w - 44, bot - y)
	# steeple
	var cx := 45.0
	b.shade(cx + 14, 30, 5, bot - 30, 0.3)
	b.r(cx - 15, 27, 30, bot - 27, BPaint.INK)
	b.planks(cx - 14, 28, 28, bot - 28, c.lightened(0.05), 3)
	b.poly([Vector2(cx - 17, 29), Vector2(cx, 5), Vector2(cx + 17, 29)] as Array[Vector2], sl.lightened(0.18))
	b.poly([Vector2(cx, 5), Vector2(cx + 17, 29), Vector2(cx, 29)] as Array[Vector2], sl.darkened(0.15))
	b.r(cx - 0.8, 1, 1.6, 9, GOLD.lightened(0.2))
	b.r(cx - 3.2, 3.4, 6.4, 1.6, GOLD.lightened(0.2))
	b.ell(cx, 37, 5, 5, CREAM.darkened(0.15))
	b.ell(cx, 37, 4, 4, Color("3f78c8"))
	b.ell(cx, 37, 4, 4, Color("9ac8ff"), true)
	b.r(cx - 0.4, 33, 0.8, 8, CREAM)
	b.r(cx - 4, 36.6, 8, 0.8, CREAM)
	b.door(cx - 5, bot - 17, 10, 17, RED.darkened(0.15), Color.WHITE, false)
	b.sconce(cx - 9, bot - 11)
	b.sconce(cx + 9, bot - 11)
	b.steps(cx - 8, bot, 16, 2, Color("d6cbb2"))
	b.board(w - 72, h - 16, 58, 13, Color("4a3322"), CREAM, Color.WHITE)
	tree(b, 15, 24, 9)
	tree(b, 14, h - 24, 8, Color("5a7a2f"))
	for i in 5:
		b.r(8 + i * 5, h - 7, 1.5, 4, Color.WHITE)
	b.r(6, h - 6, 26, 1, Color.WHITE)


static func _elementary(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("c8743e")
	b.meadow()
	b.shade(10, 10, w * 0.66, 58, 0.3)
	var bw := w * 0.68
	b.roof(5, 4, bw, 28, Color("9a9080"), CREAM)
	b.hvac(12, 10)
	b.skylight(30, 10, 36, 10)
	b.vent(bw - 14, 11)
	var y := 31.0
	var bot := 68.0
	b.brick(5, y, bw, bot - y, c, 5, 2.5)
	for i in 6:
		var x := 11.0 + i * (bw - 14) / 6.0
		if i == 3:
			continue
		b.win(x, bot - 17, 14, 11, [RED, Color("f0b040"), Color("2a8a7a"), RED, Color("2a6ab0"), Color("f0b040")][i], 0.5, 2)
		b.r(x + 2, bot - 9, 3, 2, Color("f8d25a")) # paper crafts taped to the glass
		b.r(x + 8, bot - 10, 2, 3, Color("e87a9a"))
	b.wall_finish(5, y, bw, bot - y)
	var dx := 11.0 + 3 * (bw - 14) / 6.0
	b.door(dx, bot - 16, 14, 16, Color("2a6ab0"), CREAM)
	b.board(12, y - 1, bw - 14, 16, Color("2a4a7a"), CREAM, Color.WHITE)
	b.pavers(dx, bot, 14, h - bot - 2, Color("cbbf9f"), 5)
	# playground
	var px := bw + 11
	b.r(px, 8, w - px - 6, 50, Color("d8b878"))
	b.speck(px, 8, w - px - 6, 50, Color("c4a464"), 0.06)
	b.line(Vector2(px + 6, 32), Vector2(px + 12, 14), 1.5, RED)
	b.line(Vector2(px + 36, 32), Vector2(px + 30, 14), 1.5, RED)
	b.r(px + 12, 13, 19, 1.5, RED)
	for i in 2:
		b.r(px + 16 + i * 8, 14, 0.5, 12, Color("5a5a60"))
		b.r(px + 14 + i * 8, 26, 4.5, 1.5, Color("2a6ab0"))
	b.r(px + 8, 38, 8, 9, Color("2a8a7a"))
	b.poly([Vector2(px + 16, 39), Vector2(px + 34, 50), Vector2(px + 34, 54), Vector2(px + 16, 45)] as Array[Vector2], Color("f0b040"))
	# hopscotch and a school bus
	for i in 5:
		b.frame(px + 2 + i * 6, h - 28 + (i % 2) * 1.5, 6, 6, Color.WHITE, 0.6)
	b.shade(14, h - 19, 56, 16, 0.3)
	b.r(11, h - 21, 56, 16, BPaint.INK)
	b.r(11.5, h - 20.5, 55, 15, Color("f0b428"))
	b.r(11.5, h - 14, 55, 1, BPaint.INK)
	b.r(15, h - 19, 46, 4, Color("2c3a48"))
	for i in 6:
		b.r(21 + i * 7, h - 19, 1, 4, Color("f0b428"))
	b.r(62, h - 19, 3, 12, Color("2c3a48"))
	b.anim.append({"k": "flag", "p": Vector2(w - 22, h - 32), "h": 18.0, "c": RED})
	tree(b, w - 12, h - 10, 6)


static func barn(b: BPaint, x: float, y: float, w: float, h: float, c: Color) -> void:
	b.shade(x + 5, y + 8, w, h, 0.3)
	ExtShops.gable(b, x, y, w, h * 0.5, Color("6a5a54"))
	var fy := y + h * 0.5 - 1
	var fh := h * 0.5
	b.ribs(x + 2, fy, w - 4, fh, c, 3)
	b.wall_finish(x + 2, fy, w - 4, fh)
	var cx := x + w / 2
	b.r(cx - 9, fy + fh - 17, 18, 17, CREAM)
	b.r(cx - 8, fy + fh - 16, 16, 16, c.darkened(0.12))
	b.line(Vector2(cx - 8, fy + fh - 16), Vector2(cx + 8, fy + fh), 1.2, CREAM)
	b.line(Vector2(cx + 8, fy + fh - 16), Vector2(cx - 8, fy + fh), 1.2, CREAM)
	b.r(cx - 0.6, fy + fh - 16, 1.2, 16, CREAM)


static func silo(b: BPaint, x: float, y: float, rad: float, h: float) -> void:
	var c := Color("c4c8c8")
	b.shade(x + rad - 1, y + 5, 6, h, 0.3)
	b.r(x - rad - 0.5, y, rad * 2 + 1, h, BPaint.INK)
	for i in int(rad * 2):
		var k := i / (rad * 2)
		b.r(x - rad + i, y, 1, h, c.lightened(0.25 * (1.0 - absf(k - 0.3) * 2.0)).darkened(0.35 * maxf(0.0, k - 0.45)))
	var yy := y + 4
	while yy < y + h:
		b.r(x - rad, yy, rad * 2, 0.5, c.darkened(0.35))
		yy += 5
	b.ell(x, y, rad + 0.5, rad * 0.75, BPaint.INK)
	b.ell(x, y, rad - 0.2, rad * 0.65, Color("8a4438"))
	b.ell(x - rad * 0.3, y - rad * 0.15, rad * 0.4, rad * 0.3, Color("b8685a"))


static func _farm(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	b.meadow()
	b.r(26, h - 20, 74, 18, Color("a88a58")) # farmyard
	b.speck(26, h - 20, 74, 18, Color("8f7346"), 0.08)
	for i in 5: # crop rows
		b.r(w - 38, 8 + i * 8, 32, 4, Color("6a5230"))
		for k in 8:
			b.ell(w - 36 + k * 4, 9 + i * 8, 1.6, 2, Color("7aaa3a") if i % 2 == 0 else Color("d8b83a"))
	barn(b, 30, 5, 66, 70, Color("a8322a"))
	silo(b, 17, 16, 8, 50)
	b.ell(63, 44, 4, 4, CREAM) # hayloft
	b.ell(63, 44, 3, 3, Color("4a2a20"))
	b.ell(63, 44, 3, 3, Color("ffce7a"), true)
	for p in [Vector2(108, h - 16), Vector2(118, h - 13), Vector2(113, h - 21)]:
		b.ell(p.x + 1, p.y + 2, 5, 4, Color(0.07, 0.03, 0.12, 0.3))
		b.ell(p.x, p.y, 5, 4, Color("d8b04a"))
		b.ell(p.x, p.y, 2.5, 2, Color("b88e34"))
	b.r(72, h - 17, 15, 9, Color("3a7a3a")) # tractor
	b.r(75, h - 16, 6, 7, Color("5aa05a"))
	b.r(70, h - 19, 6, 4, BPaint.INK)
	b.r(70, h - 9, 6, 4, BPaint.INK)
	b.r(84, h - 17, 4, 3, BPaint.INK)
	b.r(84, h - 10, 4, 3, BPaint.INK)
	b.r(4, h - 5, w - 8, 1, CREAM)
	for i in 14:
		b.r(5 + i * (w - 12) / 13.0, h - 7, 1.5, 5, CREAM)
	b.board(33, 24, 60, 14, Color("5a2018"), CREAM, Color.WHITE)
	b.sconce(63, 55)


static func _orchard(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	b.meadow()
	for i in 5:
		for j in 4:
			if i < 2 and j > 0 or i >= 2 and j < 1 or i == 4:
				var p := Vector2(14 + i * 28, 15 + j * 21)
				if i == 4:
					p.x = w - 14
				if i in [2, 3]:
					continue
				tree(b, p.x if i != 1 else 38.0, p.y, 9, Color("4a7a30"))
				for k in 7:
					var a := b.rng.randf() * TAU
					b.r(p.x + (0.0 if i != 1 else 38.0 - p.x) + cos(a) * 5, p.y + sin(a) * 5, 1.5, 1.5, RED if k % 3 != 0 else Color("f0b040"))
	b.r(50, h - 20, 74, 18, Color("a88a58"))
	b.shade(56, 14, 70, 62, 0.3)
	ExtShops.gable(b, 50, 6, 74, 32, Color("6a7a48"))
	var y := 37.0
	var bot := h - 20
	b.planks(52, y, 70, bot - y, Color("b8824a"), 3)
	b.shopfront(57, bot - 18, 30, 12, CREAM, [RED, Color("f0b040"), Color("8a4a1c"), RED])
	b.wall_finish(52, y, 70, bot - y)
	b.door(98, bot - 16, 11, 16, Color("5a2a18"), CREAM)
	b.board(54, y - 3, 66, 16, Color("5a2018"), Color("f0b040"), Color("fff0c8"))
	for i in 3: # cider barrels
		b.shade(57 + i * 10, h - 9, 9, 5, 0.3)
		b.ell(60 + i * 10, h - 11, 4.4, 5, Color("7a4a28"))
		b.r(55.8 + i * 10, h - 13, 8.6, 1, Color("4a4a50"))
		b.r(55.8 + i * 10, h - 9.5, 8.6, 1, Color("4a4a50"))
	for i in 3:
		b.r(92 + i * 10, h - 13, 8, 6, WOOD)
		for k in 6:
			b.ell(93.5 + i * 10 + (k % 3) * 2.5, h - 12.5 + (k / 3) * 2, 1.3, 1.2, RED)
	# a giant apple on the ridge
	b.ell(87, 16, 9, 8.6, BPaint.INK)
	b.ell(87, 16, 8, 7.6, Color("d0342c"))
	b.ell(84, 13, 2.4, 2, Color("f08a7a"))
	b.line(Vector2(87, 9), Vector2(89, 5), 1.4, WOOD)
	b.ell(91, 6.5, 2.6, 1.6, Color("6aa83a"))


static func _motel(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("e8c8a0")
	var tq := Color("2a9a94")
	b.r(2, 2, w - 4, h - 4, Color("5c5650"))
	b.speck(2, 2, w - 4, h - 4, Color("6c665e"), 0.04)
	b.shade(50, 10, w - 58, 46, 0.3)
	ExtShops.gable(b, 46, 4, w - 50, 26, Color("a8542e"))
	b.r(48, 29, w - 54, 27, c)
	b.r(48, 48, w - 54, 8, tq)
	for i in 5:
		var x := 53.0 + i * 27
		b.door(x, 39, 8, 17, [RED, tq.darkened(0.2)][i % 2], CREAM, false)
		b.win(x + 11, 38, 10, 9, CREAM, 0.55, 1)
		b.sconce(x + 9.5, 35, Color("ffb86a"))
	b.wall_finish(48, 29, w - 54, 27)
	b.r(48, 56, w - 54, 5, Color("c8bca0"))
	# office
	b.roof(5, 22, 38, 18, Color("8a7c68"), tq)
	b.r(5, 39, 38, 22, c)
	b.shopfront(9, 45, 17, 11, tq, [CREAM, RED])
	b.wall_finish(5, 39, 38, 22)
	b.door(30, 46, 9, 15, tq, CREAM)
	# the big neon sign: a crescent moon and an arrow of bulbs
	b.ell(24, 14, 10, 10, Color("f8d25a"))
	b.ell(28, 12, 8.6, 8.6, Color("5c5650"))
	b.ell(24, 14, 10, 10, Color("ffe89a"), true)
	b.dark(20.5, 3.4, 17, 17)
	for i in 3:
		b.neon(32 + i * 4, 6 + (i % 2) * 6, 1.5, 1.5, Color("6ad8ff"))
	b.board(50, 9, w - 60, 16, Color("7a1f3a"), Color("ff7ab0"), Color("ffe0ec"))
	b.glows.append({"p": Vector2(w * 0.6, 17), "r": 50.0, "c": Color("ff6aa8")})
	b.bulbs(Vector2(50, 9), Vector2(w - 10, 9), 22, Color("ffd0e4"))
	b.anim.append({"k": "blink", "r": Rect2(8, 41, 16, 2), "c": Color("ff4a4a"), "rate": 0.4})
	for i in 6: # parking
		var x := 50.0 + i * 23
		b.r(x, 64, 0.7, 24, CREAM.darkened(0.1))
		if i in [0, 2, 3]:
			b.car(x + 6, 65, [Color("2a6a9a"), RED, Color("d8a03a"), CREAM][i])
	ExtEstates.pool(b, 9, 69, 28, 16)


static func _fruit_stand(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	b.r(2, 2, w - 4, h - 4, Color("a89058"))
	b.speck(2, 2, w - 4, h - 4, Color("8f7844"), 0.06)
	b.shade(24, 20, w - 40, 56, 0.3)
	for x in [18.0, w - 21.0]:
		b.r(x, 40, 3, 40, WOOD)
	b.r(20, 40, w - 40, 26, Color("5a3a24"))
	b.l(20, 46, w - 40, 20, Color(1, 0.8, 0.45, 0.6))
	b.awning(12, 8, w - 24, 34, Color("d8432f"), CREAM, 10)
	b.board(30, 17, w - 60, 17, Color("2f6a34"), Color("f8d25a"), Color.WHITE)
	var fruit: Array[Color] = [Color("f08a2a"), RED, Color("6aa83a"), Color("f2cf3a"), Color("7a3a8a"), Color("e87a5a")]
	for row in 2:
		for i in 7:
			var x := 21.0 + i * 15
			var y := 55.0 + row * 13
			b.r(x, y, 14, 11, BPaint.INK)
			b.r(x + 0.5, y + 7, 13, 3.5, WOOD.lightened(0.15))
			b.r(x + 0.5, y + 0.5, 13, 6.5, WOOD.darkened(0.2))
			for k in 12:
				b.ell(x + 2 + (k % 6) * 2.1, y + 2.2 + (k / 6) * 2.6, 1.5, 1.4, fruit[(i + row * 3) % 6].lightened(b.rng.randf() * 0.25))
	for i in 4: # pumpkins
		b.ell(14 + i * 9, h - 9, 4.4, 3.6, Color("d8701f"))
		b.r(13.5 + i * 9, h - 10.5, 1, 3, Color("a8501a"))
		b.r(13.5 + i * 9, h - 13, 1, 2, Color("4a7a30"))
	b.car(w - 34, h - 15, Color("3a7a8a"), true)
	b.r(w - 33.5, h - 14, 9, 9, WOOD)


static func _feedstore(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	b.r(2, 2, w - 4, h - 4, Color("a08a5c"))
	b.speck(2, 2, w - 4, h - 4, Color("87724a"), 0.06)
	b.shade(10, 10, w - 14, h - 26, 0.3)
	b.r(4, 4, w - 8, 32, BPaint.INK)
	b.ribs(5, 5, w - 10, 30, Color("a85a3a"), 5) # rusty tin roof
	b.speck(5, 5, w - 10, 30, Color("c87a4a"), 0.05)
	b.r(5, 5, w - 10, 1, Color("d89a6a"))
	silo(b, w - 17, 14, 8, 28)
	# false western front
	var y := 32.0
	var bot := h - 14
	b.r(6, y - 6, w - 30, 8, BPaint.INK)
	b.planks(7, y - 5, w - 32, 8, Color("8a6a44"), 3)
	b.planks(4, y, w - 8, bot - y, Color("8a6a44"), 3)
	b.shopfront(10, bot - 20, 26, 14, CREAM, [Color("4a7a30"), RED, Color("c8ccd0"), Color("d8b04a")])
	b.wall_finish(4, y, w - 8, bot - y)
	b.door(41, bot - 17, 12, 17, Color("3a5a34"), CREAM)
	b.r(59, bot - 19, 28, 19, Color("4a3524")) # loading door, hay inside
	b.l(60, bot - 18, 26, 18, Color(1, 0.8, 0.45, 0.45))
	for i in 5:
		b.r(61 + (i % 3) * 8, bot - 7 - (i / 3) * 6, 7.5, 5.5, Color("d8b04a"))
		b.r(61 + (i % 3) * 8, bot - 5 - (i / 3) * 6, 7.5, 0.7, Color("a88430"))
	b.board(8, y - 3, w - 30, 17, Color("3a5a34"), CREAM, Color("fff4d0"))
	b.planks(4, bot, w - 8, 4, Color("a8845a"), 2)
	for i in 5: # feed sacks
		b.r(9 + i * 7, h - 10 + (i % 2), 6.5, 5, Color("d8c89a"))
		b.r(10 + i * 7, h - 8.5 + (i % 2), 4, 1.5, [RED, Color("2a6ab0")][i % 2])
	b.car(w - 36, h - 14, Color("5a7a8a"), true)
