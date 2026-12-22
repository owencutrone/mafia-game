class_name ExtNight
extends RefCounted
## The casino, the clubs and the bars: dark by day, all neon after sunset.

const IDS := ["casino", "club", "club_brighton", "velvet_room", "karaoke", "starbar", "bathhouse", "pub"]
const GOLD := BPaint.GOLD
const CREAM := BPaint.CREAM


static func paint(pid: String, b: BPaint) -> void:
	match pid:
		"casino": _casino(b)
		"club": _santos(b)
		"club_brighton": _ballroom(b)
		"velvet_room": _velvet(b)
		"karaoke": _karaoke(b)
		"starbar": _starbar(b)
		"bathhouse": _bathhouse(b)
		"pub": _pub(b)


## A velvet rope on brass posts beside a carpet.
static func _ropes(b: BPaint, x0: float, x1: float, y: float, c := Color("a8283a")) -> void:
	for x in [x0, x1]:
		b.r(x - 0.5, y, 1, 5, GOLD.darkened(0.15))
		b.r(x - 1, y - 1, 2, 1.5, GOLD.lightened(0.25))
	b.line(Vector2(x0, y + 1), Vector2((x0 + x1) / 2, y + 3), 1, c)
	b.line(Vector2((x0 + x1) / 2, y + 3), Vector2(x1, y + 1), 1, c)


## The Golden Horseshoe: burgundy and gold, a giant neon horseshoe, chasing bulbs, fountains, red carpet.
static func _casino(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("7a1f30")
	var cx := w / 2
	b.pavers(2, 2, w - 4, h - 4, Color("b39a72"), 6)
	b.shade(8, 10, w - 10, h - 26, 0.3)
	b.roof(4, 4, w - 8, 34, Color("54303a"), GOLD.darkened(0.08))
	b.skylight(9, 11, 14, 9)
	b.skylight(w - 23, 11, 14, 9)
	# rooftop horseshoe
	b.ell(cx + 2, 23, 15, 15, Color(0.07, 0.03, 0.12, 0.35))
	b.ell(cx, 19, 16, 15, BPaint.INK)
	b.ell(cx, 19, 15, 14, GOLD)
	b.ell(cx - 1, 18, 13.5, 12.5, GOLD.lightened(0.22))
	b.ell(cx, 19, 9, 9, BPaint.INK)
	b.ell(cx, 19, 8, 8, Color("8c2436"))
	b.r(cx - 5, 26, 10, 8, Color("54303a"))
	b.r(cx - 8, 30, 4.5, 3, GOLD.darkened(0.1))
	b.r(cx + 3.5, 30, 4.5, 3, GOLD.darkened(0.1))
	b.ell(cx, 19, 16.5, 15.5, Color("f0a830"), true)
	b.ell(cx, 19, 8, 8, Color("9a1c38"), true)
	b.dark(cx - 5, 26, 10, 9)
	for i in 7:
		var a := deg_to_rad(150 + i * 40.0)
		b.ell(cx + cos(a) * 11.6, 19 + sin(a) * 11, 1.2, 1.2, Color("5a2a10"))
	for k in 2: # a red diamond and a black spade in the middle
		b.poly([Vector2(cx, 14), Vector2(cx + 4, 19), Vector2(cx, 24), Vector2(cx - 4, 19)] as Array[Vector2], Color("fff1c4"), k == 1)
	b.glows.append({"p": Vector2(cx, 19), "r": 26.0, "c": Color("c87a20")})
	# front
	var y := 37.0
	var bot := h - 16
	b.r(4, y, w - 8, bot - y, c)
	for i in 9:
		b.r(5 + i * (w - 10) / 9.0, y, 1, bot - y, c.lightened(0.12))
	for sx in [8.0, 20.0, w - 27.0, w - 15.0]:
		b.win(sx, y + 24, 7, 13, GOLD, 1.0, 1, Color("5a2a3a"))
	b.wall_finish(4, y, w - 8, bot - y)
	b.r(cx - 16, bot - 19, 32, 19, Color("3a121c"))
	b.l(cx - 14, bot - 14, 28, 14, Color(1, 0.75, 0.35, 0.75))
	b.door(cx - 9, bot - 13, 18, 13, GOLD.darkened(0.2), GOLD.lightened(0.2))
	b.column(cx - 16, bot - 19, 5, 19, GOLD)
	b.column(cx + 11, bot - 19, 5, 19, GOLD)
	b.board(6, y - 2, w - 12, 20, Color("5a1220"), GOLD, Color("ffe07a"))
	b.bulbs(Vector2(7, y - 2), Vector2(w - 7, y - 2), 17)
	b.bulbs(Vector2(w - 7, y + 18), Vector2(7, y + 18), 17)
	b.glows.append({"p": Vector2(cx, y + 10), "r": 50.0, "c": Color("ffb03a")})
	# carpet, ropes, palms, a limo
	b.r(cx - 6, bot, 12, h - bot - 2, Color("b02434"))
	b.r(cx - 6, bot, 1, h - bot - 2, GOLD)
	b.r(cx + 5, bot, 1, h - bot - 2, GOLD)
	_ropes(b, cx - 9, cx - 17, bot + 3)
	_ropes(b, cx + 9, cx + 17, bot + 3)
	for sx in [8.0, w - 8.0]:
		b.ell(sx, bot + 7, 5, 4, Color("d9c9a4"))
		b.ell(sx, bot + 7, 3.8, 2.8, Color("3f8aa0"))
		b.ell(sx, bot + 6, 1.3, 2, Color("d8f0f4"))
		b.ell(sx, bot + 7, 3.8, 2.8, Color("6ad8ff"), true)
	b.r(cx + 20, bot + 5, 10, 0.5, GOLD)
	b.anim.append({"k": "beams", "p": Vector2(10, 8), "len": 7.0})


## Club Santos, Uptown: magenta stucco, curling neon and a palm either side of the door.
static func _santos(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("5b2a6e")
	var nz := Color("ff4fd0")
	var cx := w / 2
	b.pavers(2, 2, w - 4, h - 4, Color("7d6c74"), 6)
	b.shade(8, 10, w - 10, h - 24, 0.3)
	b.roof(4, 4, w - 8, 30, Color("3a2c48"), c.lightened(0.18))
	b.hvac(10, 10)
	b.hvac(23, 10)
	b.stair_hut(w - 24, 9, c)
	for i in 5: # string lights over the roof terrace
		b.both(38 + i * 6, 12 + absf(i - 2.0) * -1.5 + 4, 1.5, 1.5, [Color("ffd27a"), Color("ff6aa8"), Color("6ae0ff")][i % 3])
	b.r(38, 18, 26, 10, Color("8a5a3a"))
	for i in 3:
		b.ell(43 + i * 8, 23, 2.6, 2.4, [Color("e8b83c"), Color("e05a7a"), Color("e8b83c")][i])
	var y := 33.0
	var bot := h - 14
	b.vg(4, y, w - 8, bot - y, c.lightened(0.1), c.darkened(0.22))
	b.speck(4, y, w - 8, bot - y, c.lightened(0.2), 0.04)
	b.wall_finish(4, y, w - 8, bot - y)
	for sx in [9.0, w - 25.0]: # glass-block windows glowing pink
		b.r(sx - 1, bot - 21, 18, 15, Color("2a1634"))
		b.dark(sx - 1, bot - 21, 18, 15)
		for i in 4:
			for j in 3:
				var g := Color("c86ad8").lerp(Color("6a8ae8"), b.rng.randf())
				b.r(sx + i * 4, bot - 20 + j * 4.5, 3.5, 4, g.darkened(0.15))
				b.r(sx + i * 4, bot - 20 + j * 4.5, 3.5, 1, g.lightened(0.3))
				b.l(sx + i * 4, bot - 20 + j * 4.5, 3.5, 4, g.lightened(0.25))
	b.r(cx - 13, bot - 22, 26, 22, Color("1c0f26"))
	b.neon(cx - 13, bot - 22, 26, 1.2, nz)
	b.neon(cx - 13, bot - 22, 1.2, 22, nz)
	b.neon(cx + 11.8, bot - 22, 1.2, 22, nz)
	b.door(cx - 7, bot - 14, 14, 14, Color("2c1a3a"), Color("c8a0e0"))
	b.board(7, y - 3, w - 14, 18, Color("2a1236"), nz.darkened(0.15), Color("ffc0f0"))
	b.l(6, y - 4, w - 12, 1.5, nz.lightened(0.3))
	b.l(6, y + 15, w - 12, 1.5, nz.lightened(0.3))
	b.bulbs(Vector2(cx - 10, bot - 18), Vector2(cx + 10, bot - 18), 6, Color("ffd0f4"))
	for sx in [cx - 20, cx + 20]: # neon palms
		b.neon_line(Vector2(sx, bot + 6), Vector2(sx + 1, bot - 5), 1.4, Color("ffb04a"))
		for a in [-2.7, -2.1, -1.0, -0.4]:
			b.neon_line(Vector2(sx + 1, bot - 5), Vector2(sx + 1, bot - 5) + Vector2(cos(a), sin(a) * 0.8) * 6, 1.3, Color("4ae08a"))
	b.r(cx - 5, bot, 10, h - bot - 2, Color("6a2a7a"))
	_ropes(b, cx - 8, cx - 14, bot + 5, nz.darkened(0.3))
	_ropes(b, cx + 8, cx + 14, bot + 5, nz.darkened(0.3))
	b.glows.append({"p": Vector2(cx, y + 6), "r": 48.0, "c": nz})
	b.glows.append({"p": Vector2(cx, h - 10), "r": 34.0, "c": Color("a04ae0")})
	b.anim.append({"k": "beams", "p": Vector2(w - 12, 8), "len": 7.0})


## Brighton Ballroom: a big old cream dance palace with a theatre marquee and a vertical sign.
static func _ballroom(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("dccaa4")
	var red := Color("b8322e")
	var cx := w / 2
	b.pavers(2, 2, w - 4, h - 4, Color("8d8470"), 6)
	b.shade(8, 10, w - 10, h - 22, 0.3)
	b.r(4, 3, w - 8, 32, BPaint.INK)
	for i in 14: # barrel-vaulted roof
		var k := i / 13.0
		b.r(5, 4 + i * 2.1, w - 10, 2.1, Color("7a4a44").lightened(0.28 * (1.0 - absf(k - 0.3) * 1.4)).darkened(0.25 * maxf(0.0, k - 0.5)))
	for i in 7:
		b.r(9 + i * (w - 20) / 6.0, 4, 1, 30, Color("5a322e"))
	b.vent(16, 10)
	b.vent(w - 24, 10)
	var y := 32.0
	var bot := h - 12
	b.r(4, y, w - 8, bot - y, c)
	for i in 3: # stepped deco parapet
		b.r(cx - 32 + i * 9, y - 3 - i * 3, 64 - i * 18, 4, BPaint.INK)
		b.r(cx - 31 + i * 9, y - 2 - i * 3, 62 - i * 18, 5, c.lightened(0.12 + i * 0.05))
	for i in 4:
		b.win(9 + i * 5.5, y + 18, 3.5, 11, red.darkened(0.2), 0.8, 0)
		b.win(w - 29 + i * 5.5, y + 18, 3.5, 11, red.darkened(0.2), 0.8, 0)
	b.wall_finish(4, y, w - 8, bot - y, 2)
	b.board(8, y - 1, w - 16, 16, red, GOLD, Color("fff0c0"))
	b.r(cx - 16, bot - 20, 32, 20, Color("4a1a1a"))
	for i in 3:
		b.door(cx - 14 + i * 10, bot - 11, 8, 11, Color("7a2420"), GOLD)
	# marquee canopy
	b.shade(cx - 21, bot - 12, 42, 5, 0.35)
	b.dark(cx - 22, bot - 23, 44, 11)
	b.r(cx - 22, bot - 23, 44, 11, BPaint.INK)
	b.r(cx - 21, bot - 22, 42, 9, CREAM)
	b.l(cx - 21, bot - 22, 42, 9, Color("fff0c8"))
	for ln in 2: # movable black letters
		var x := cx - 17.0
		while x < cx + 16:
			var lw := float(b.rng.randi_range(1, 2))
			if b.rng.randf() < 0.82:
				b.r(x, bot - 20.5 + ln * 3.8, lw, 2.5, Color("2a1a18"))
				b.dark(x, bot - 20.5 + ln * 3.8, lw, 2.5)
			x += lw + 1
	b.bulbs(Vector2(cx - 21, bot - 23), Vector2(cx + 21, bot - 23), 13)
	b.bulbs(Vector2(cx + 21, bot - 12), Vector2(cx - 21, bot - 12), 13)
	b.glows.append({"p": Vector2(cx, bot - 8), "r": 46.0, "c": Color("ffd07a")})
	b.r(cx - 5, bot, 10, h - bot - 2, Color("9a2a2c"))
	_ropes(b, cx - 8, cx - 16, bot + 4)
	_ropes(b, cx + 8, cx + 16, bot + 4)
	for sx in [10.0, w - 18.0]: # poster cases
		b.r(sx, bot - 9, 8, 8, GOLD.darkened(0.2))
		b.r(sx + 1, bot - 8, 6, 6, [Color("2f7a8a"), Color("d8843a")][0 if sx < cx else 1])
		b.ell(sx + 4, bot - 5.5, 1.5, 1.5, CREAM)
		b.l(sx + 1, bot - 8, 6, 6, Color(1, 0.85, 0.55, 0.8))


## The Velvet Room: small, expensive and quiet. Oxblood brick, black awning, gas lamps, topiary.
static func _velvet(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("5c2230")
	var cx := w / 2
	b.pavers(2, 2, w - 4, h - 4, Color("8a8078"), 6)
	b.shade(8, 10, w - 10, h - 22, 0.3)
	# mansard roof with dormers
	b.r(4, 4, w - 8, 34, BPaint.INK)
	b.r(9, 5, w - 18, 14, Color("5a5660"))
	b.speck(9, 5, w - 18, 14, Color("6a6670"), 0.05)
	b.hvac(14, 7, 9, 5)
	b.vent(w - 24, 8)
	b.shingles(5, 18, w - 10, 20, Color("4a4854"))
	b.r(5, 17.5, w - 10, 1.5, GOLD)
	b.r(5, 18, 2, 20, Color("6a6876"))
	for i in 3:
		var dx := 15.0 + i * 27
		b.r(dx - 1, 20, 13, 14, BPaint.INK)
		b.r(dx, 21, 11, 13, c.lightened(0.15))
		b.poly([Vector2(dx - 2, 23), Vector2(dx + 5.5, 17), Vector2(dx + 13, 23)] as Array[Vector2], Color("6a6876"))
		b.win(dx + 3, 25, 5, 7, GOLD.darkened(0.1), 1.0, 1)
	var y := 38.0
	var bot := h - 11
	b.brick(4, y, w - 8, bot - y, c, 5, 2.5)
	b.cornice(3, y - 1, w - 6, GOLD.darkened(0.25))
	for sx in [10.0, w - 26.0]: # curtained windows
		b.win(sx, bot - 20, 16, 15, GOLD.darkened(0.25), 1.0, 1, Color("5a2030"))
		b.poly([Vector2(sx, bot - 20), Vector2(sx + 6, bot - 20), Vector2(sx, bot - 7)] as Array[Vector2], Color("a02a40"))
		b.poly([Vector2(sx + 16, bot - 20), Vector2(sx + 10, bot - 20), Vector2(sx + 16, bot - 7)] as Array[Vector2], Color("a02a40"))
		b.poly([Vector2(sx, bot - 20), Vector2(sx + 6, bot - 20), Vector2(sx, bot - 7)] as Array[Vector2], Color("d84a5a"), true)
		b.poly([Vector2(sx + 16, bot - 20), Vector2(sx + 10, bot - 20), Vector2(sx + 16, bot - 7)] as Array[Vector2], Color("d84a5a"), true)
	b.wall_finish(4, y, w - 8, bot - y)
	b.door(cx - 6, bot - 16, 12, 16, Color("1c1418"), GOLD, false)
	b.sconce(cx - 12, bot - 12, Color("ffb45a"))
	b.sconce(cx + 12, bot - 12, Color("ffb45a"))
	b.board(12, y + 3, w - 24, 13, Color("1a1216"), GOLD, Color("f0d490"))
	b.awning(cx - 11, bot - 19, 22, 5, Color("1c1418"), Color("2c2026"))
	b.r(cx - 5, bot, 10, h - bot - 2, Color("7a1a2c"))
	_ropes(b, cx - 8, cx - 15, bot + 3, Color("7a1a2c"))
	_ropes(b, cx + 8, cx + 15, bot + 3, Color("7a1a2c"))
	for sx in [cx - 22, cx + 22]:
		b.r(sx - 2, bot + 3, 4, 4, Color("2a2024"))
		b.ell(sx, bot + 1, 3.4, 3.4, Color("3f6a34"))
		b.ell(sx, bot - 3, 2.4, 2.4, Color("4f7f40"))


## Seoul Garden Karaoke: three glass floors of private rooms, each a different colour, and a big mic.
static func _karaoke(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("2f3550")
	var pk := Color("ff5aa8")
	var cy := Color("4adcf0")
	b.pavers(2, 2, w - 4, h - 4, Color("827a6c"), 6)
	b.shade(8, 10, w - 10, h - 20, 0.3)
	b.roof(4, 4, w - 8, 24, Color("454a5c"), c.lightened(0.3))
	b.hvac(9, 9)
	b.hvac(22, 9)
	b.tank(w - 18, 15, 6)
	var y := 27.0
	var bot := h - 9
	b.r(4, y, w - 8, bot - y, c)
	var tones: Array[Color] = [Color("ff6ab0"), Color("5ad8ff"), Color("ffd25a"), Color("a47aff"), Color("5aeaa0")]
	for j in 2: # party rooms with silhouettes inside
		for i in 5:
			var x := 8.0 + i * 12.6
			var wy := y + 19 + j * 12
			var t := tones[(i * 2 + j * 3) % 5]
			b.r(x - 1, wy - 1, 12.5, 10.5, Color("181c2c"))
			b.dark(x - 1, wy - 1, 12.5, 10.5)
			b.vg(x, wy, 10.5, 8.5, t.darkened(0.25), t.darkened(0.5))
			b.l(x, wy, 10.5, 8.5, t)
			var px := x + 2 + b.rng.randi_range(0, 4)
			for lay in 2:
				b._put(b.img if lay == 0 else b.lit, px, wy + 4, 3, 4.5, Color("241a30"))
				b._put(b.img if lay == 0 else b.lit, px + 0.5, wy + 2, 2, 2, Color("241a30"))
			b.r(x, wy, 10.5, 1, Color(1, 1, 1, 0.3))
	b.wall_finish(4, y, w - 8, bot - y)
	# vertical neon mic sign down the right side
	var mx := w - 20.0
	b.r(mx - 1, y + 16, 15, 28, BPaint.INK)
	b.r(mx, y + 17, 13, 26, Color("3a1430"))
	b.dark(mx - 1, y + 16, 15, 28)
	b.neon(mx, y + 17, 13, 1, pk)
	b.neon(mx, y + 42, 13, 1, pk)
	b.ell(mx + 6.5, y + 24, 4, 4, pk)
	b.ell(mx + 6.5, y + 24, 4, 4, pk.lightened(0.5), true)
	b.neon(mx + 5.5, y + 28, 2, 10, cy)
	b.neon(mx + 3.5, y + 38, 6, 1.2, cy)
	b.glows.append({"p": Vector2(mx + 6, y + 30), "r": 34.0, "c": pk})
	b.door(26, bot - 13, 14, 13, Color("1c2238"), pk.darkened(0.1))
	b.r(6, bot - 12, 17, 9, Color("20263a")) # menu lightbox
	b.both(7, bot - 11, 15, 7, Color("fff0c8"))
	for i in 5:
		b.r(8.5 + i * 2.6, bot - 9.5, 1.6, 4, tones[i])
	b.board(7, y - 3, w - 14, 18, Color("1c1430"), pk, Color("ffd0e8"))
	b.neon(7, y + 15.5, w - 14, 1, cy)
	b.glows.append({"p": Vector2(w / 2, y + 6), "r": 44.0, "c": pk})
	b.r(26, bot, 14, h - bot - 2, Color("5a2a4c"))


## Lucky Star Bar: a teal corner dive with a huge spinning star on the roof.
static func _starbar(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("1f6a68")
	var st := Color("5ad8ff")
	var cx := w / 2
	b.pavers(2, 2, w - 4, h - 4, Color("857c68"), 6)
	b.shade(8, 10, w - 10, h - 20, 0.3)
	b.roof(4, 6, w - 8, 34, Color("4c5a58"), c.lightened(0.25))
	b.hvac(10, 13)
	b.vent(w - 18, 14)
	for k in 3:
		var pts: Array[Vector2] = []
		for i in 10:
			var a := -PI / 2 + i * TAU / 10.0
			pts.append(Vector2(cx + (2 if k == 0 else 0), 21 + (3 if k == 0 else 0)) + Vector2(cos(a), sin(a)) * ([17.0, 17.0, 14.0][k] if i % 2 == 0 else [7.5, 7.5, 6.0][k]))
		b.poly(pts, [Color(0.07, 0.03, 0.12, 0.35), Color("f0f4e8"), st][k])
		if k > 0:
			b.poly(pts, [Color.WHITE, Color("c8f4ff"), Color("38b8f0")][k], true)
	b.glows.append({"p": Vector2(cx, 21), "r": 44.0, "c": st})
	var y := 39.0
	var bot := h - 9
	b.planks(4, y, w - 8, bot - y, c, 3)
	b.shopfront(9, bot - 20, 28, 14, Color("e8d9b0"), [Color("4a8a3a"), Color("8a4a2a"), Color("c8a040"), Color("6a2a2a")], Color("ffb860"))
	b.r(9, bot - 14, 28, 0.5, Color("4a2a1a"))
	b.wall_finish(4, y, w - 8, bot - y)
	b.door(cx + 4, bot - 16, 11, 16, Color("7a3a24"), Color("e8d9b0"))
	b.r(w - 27, bot - 19, 18, 12, BPaint.INK) # beer neon in the side window
	b.dark(w - 27, bot - 19, 18, 12)
	b.r(w - 26, bot - 18, 16, 10, Color("26343a"))
	b.neon(w - 23, bot - 15, 5, 5, Color("ffc04a"))
	b.neon(w - 23, bot - 16.5, 5, 1.5, Color("fff4e0"))
	b.neon(w - 17.5, bot - 14, 1.2, 3, Color("ffc04a"))
	b.anim.append({"k": "blink", "r": Rect2(w - 14.5, bot - 16, 2, 6), "c": Color("ff5a5a"), "rate": 0.7})
	b.awning(8, bot - 25, 30, 5, Color("e8d9b0"), c.darkened(0.2))
	b.board(8, y - 3, w - 16, 15, Color("123c40"), st.darkened(0.1), Color("d8f8ff"))
	b.l(7, y - 4, w - 14, 1, st)
	b.l(7, y + 12, w - 14, 1, st)
	b.planter(9, bot + 1, 14, Color("f0a0c0"))


## Brighton Bathhouse: blue and white tile, onion domes and steam from the vents.
static func _bathhouse(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("d8e2dc")
	var bl := Color("2f6f9c")
	var cx := w / 2
	b.pavers(2, 2, w - 4, h - 4, Color("9a917c"), 6)
	b.shade(8, 16, w - 10, h - 26, 0.3)
	b.roof(4, 12, w - 8, 30, Color("8a9490"), c)
	b.skylight(9, 19, 13, 9)
	b.skylight(w - 22, 19, 13, 9)
	for d in [Vector3(cx, 24, 13), Vector3(19, 34, 7), Vector3(w - 19, 34, 7)]: # onion domes
		b.r(d.x - d.z * 0.75, d.y + 1, d.z * 1.5, d.z * 0.7, c.darkened(0.1))
		b.r(d.x + d.z * 0.35, d.y + 1, d.z * 0.4, d.z * 0.7, c.darkened(0.28))
		b.ell(d.x, d.y - d.z * 0.25, d.z + 0.8, d.z * 0.85 + 0.8, BPaint.INK)
		b.ell(d.x, d.y - d.z * 0.25, d.z, d.z * 0.85, bl)
		b.poly([Vector2(d.x - d.z * 0.7, d.y - d.z * 0.75), Vector2(d.x, d.y - d.z * 1.6), Vector2(d.x + d.z * 0.7, d.y - d.z * 0.75)] as Array[Vector2], bl)
		b.ell(d.x - d.z * 0.35, d.y - d.z * 0.4, d.z * 0.3, d.z * 0.42, bl.lightened(0.35))
		b.line(Vector2(d.x, d.y - d.z * 1.3), Vector2(d.x + d.z * 0.3, d.y + d.z * 0.5), 1, GOLD)
		b.r(d.x - 0.75, d.y - d.z * 1.6 - 3, 1.5, 4, GOLD.lightened(0.2))
	var y := 41.0
	var bot := h - 10
	b.r(4, y, w - 8, bot - y, c)
	for i in int((w - 10) / 4.0): # tile bands
		for j in 2:
			b.r(5 + i * 4, bot - 5 + j * 2, 2, 2, bl if (i + j) % 2 == 0 else Color("e0b04a"))
	for sx in [10.0, 23.0, w - 32.0, w - 19.0]: # round-topped steamed-up windows
		b.ell(sx + 4, bot - 17, 5.2, 5, bl)
		b.r(sx - 1, bot - 17, 10.4, 11, bl)
		b.dark(sx - 1, bot - 22, 11, 16)
		b.ell(sx + 4, bot - 17, 4, 4, Color("a8ccd4"))
		b.r(sx, bot - 17, 8, 9, Color("8ab8c4"))
		b.ell(sx + 4, bot - 17, 4, 4, Color("ffe0a8"), true)
		b.l(sx, bot - 17, 8, 9, Color("ffd898"))
		b.r(sx + 3.75, bot - 21, 0.5, 13, bl)
	b.wall_finish(4, y, w - 8, bot - y)
	b.door(cx - 6, bot - 16, 12, 16, bl.darkened(0.25), GOLD)
	b.board(12, y - 1, w - 24, 15, bl.darkened(0.2), GOLD, Color.WHITE)
	b.steps(cx - 9, bot, 18, 2, c)
	b.anim.append({"k": "smoke", "p": Vector2(15, 20)})
	b.anim.append({"k": "smoke", "p": Vector2(w - 15, 20)})
	b.planter(8, bot + 2, 16, Color("e86a5a"))
	b.planter(w - 24, bot + 2, 16, Color("e86a5a"))


## The Anchor Pub: half-timbered walls, slate roof, chimneys, barrels and a hanging anchor.
static func _pub(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var tim := Color("4a2f20")
	var pl := Color("e6d6b2")
	var gr := Color("23503a")
	var cx := w / 2
	b.pavers(2, 2, w - 4, h - 4, Color("8a7e68"), 5)
	b.shade(8, 10, w - 10, h - 20, 0.3)
	b.r(4, 6, w - 8, 36, BPaint.INK)
	b.shingles(5, 7, w - 10, 15, Color("6a4a3c"))
	b.shingles(5, 22, w - 10, 20, Color("84594a"))
	b.r(5, 21, w - 10, 2, Color("a87860"))
	for sx in [13.0, w - 22.0]:
		b.shade(sx + 3, 11, 9, 9, 0.3)
		b.brick(sx, 5, 9, 11, Color("a0523a"), 4, 2.5)
		b.r(sx - 0.5, 4.5, 10, 2, Color("6a5a50"))
		b.r(sx + 2, 5, 2, 1.5, BPaint.INK)
		b.r(sx + 5, 5, 2, 1.5, BPaint.INK)
	b.anim.append({"k": "smoke", "p": Vector2(17, 7)})
	var y := 41.0
	var bot := h - 9
	b.r(4, y, w - 8, bot - y, pl)
	for i in 8:
		b.r(5 + i * (w - 13) / 7.0, y, 2, bot - y - 18, tim)
	for i in 3:
		b.line(Vector2(8 + i * 32, y + 13), Vector2(17 + i * 32, y), 1.5, tim)
	b.r(4, y + 13, w - 8, 3, tim)
	b.r(4, bot - 21, w - 8, 21, gr)
	b.r(4, bot - 21, w - 8, 1, gr.lightened(0.35))
	for sx in [9.0, w - 33.0]: # leaded glass bay windows
		b.win(sx, bot - 16, 24, 11, GOLD.darkened(0.2), 1.0, 5, Color("6a5a34"))
		b.r(sx, bot - 11, 24, 0.5, GOLD.darkened(0.2))
	b.wall_finish(4, y, w - 8, bot - y)
	b.door(cx - 5, bot - 15, 10, 15, Color("7a2a20"), GOLD.darkened(0.1))
	b.board(13, y - 2, w - 26, 15, gr.darkened(0.25), GOLD, Color("f8e4a8"))
	b.sconce(cx - 9, bot - 13)
	b.sconce(cx + 9, bot - 13)
	for sx in [9.0, 16.0]: # barrels
		b.shade(sx + 1, h - 7, 6, 4, 0.3)
		b.r(sx, h - 11, 6, 7, Color("8a5a34"))
		b.r(sx, h - 11, 6, 0.5, Color("c08a54"))
		b.r(sx, h - 9.5, 6, 1, Color("4a4a50"))
		b.r(sx, h - 6, 6, 1, Color("4a4a50"))
	b.planter(w - 26, bot + 1, 18, Color("e0503a"))
