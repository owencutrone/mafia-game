class_name ExtShops
extends RefCounted
## Restaurants, shops, offices, homes and stations. Most share one skeleton (`_store`) filled in with their own
## walls, awning, window display, roof and a big rooftop emblem you can recognise from across the map.

const GOLD := BPaint.GOLD
const CREAM := BPaint.CREAM
const RED := Color("c0392f")
const WOOD := Color("7a4a2c")

## wall: [material, colour]. roof: ["flat"|"gable", colour]. awn: awning stripes. sign: [board, rim, letters].
## goods: colours in the window. up: upstairs windows. door: 0 left .. 1 right. ground: pavement colour.
const STORES := {
	"lucia": {"wall": ["brick", "b5583c"], "roof": ["gable", "a8482e"], "awn": ["2f7a45", "f4ead5"], "sign": ["7a1f1c", "e2b64c", "ffe9b8"], "goods": ["d8432f", "e8c85a", "5a8a3a", "8a2a2a"], "trim": "f4ead5", "door": 0.5, "door_c": "2f6a40"},
	"pizzeria": {"wall": ["plaster", "ecd9ae"], "roof": ["flat", "8a7a64"], "awn": ["c0392f", "f4ead5"], "sign": ["1f6a3a", "f4ead5", "ffffff"], "goods": ["e8b04a", "d8432f", "e8b04a"], "trim": "8a3a26", "door": 0.8, "door_c": "a8322a"},
	"cleaners": {"wall": ["tile", "cfe6e4"], "roof": ["flat", "8a9a9c"], "awn": ["f2c230", "ffffff"], "sign": ["2a7ab0", "ffffff", "fff2a0"], "goods": ["ffffff", "4a6a9a", "e8a0b0", "ffffff", "6a4a7a"], "trim": "2a7ab0", "door": 0.2, "door_c": "2a7ab0"},
	"dealer": {"wall": ["plaster", "e9e2d0"], "roof": ["flat", "7a7468"], "awn": ["e2682e", "f8d25a"], "sign": ["e2682e", "ffe08a", "ffffff"], "goods": [], "trim": "d8dde0", "door": 0.86, "door_c": "3a5a6a", "lot": true},
	"showcase": {"wall": ["plaster", "2c2c36"], "roof": ["flat", "3c3c46"], "awn": ["b8923a", "1c1c24"], "sign": ["14141a", "e2b64c", "f8dc90"], "goods": [], "trim": "e2b64c", "door": 0.86, "door_c": "5a4a2a", "lot": true},
	"diner": {"wall": ["steel", "c3ccd2"], "roof": ["flat", "a0a8ac"], "awn": ["d8403a", "f4ead5"], "sign": ["c8322e", "e6eef2", "ffffff"], "goods": ["d8403a", "f4ead5", "e8b04a"], "trim": "d8403a", "door": 0.5, "door_c": "b8302c"},
	"sub_diner": {"wall": ["planks", "a8c8c0"], "roof": ["gable", "5a6a74"], "awn": ["d87a3a", "f4ead5"], "sign": ["a8482a", "f4ead5", "fff0c8"], "goods": ["d87a3a", "f4ead5", "8a5a34"], "trim": "ffffff", "door": 0.5, "door_c": "a8482a"},
	"produce": {"wall": ["brick", "c98a4a"], "roof": ["flat", "8c7c62"], "awn": ["3a8a4a", "f8d25a"], "sign": ["2a6a3a", "f8d25a", "fff2c0"], "goods": ["d8432f", "f08a2a", "6aa83a", "f2cf3a"], "trim": "5a3a24", "door": 0.82, "door_c": "2a6a3a", "crates": true},
	"grocery": {"wall": ["plaster", "f0c86a"], "roof": ["flat", "8c8068"], "awn": ["2a6ab0", "f2cf3a"], "sign": ["c8322e", "f2cf3a", "ffffff"], "goods": ["d8432f", "2a6ab0", "f2cf3a", "6aa83a", "e87ab0"], "trim": "2a6ab0", "door": 0.2, "door_c": "2a6ab0", "crates": true},
	"deli": {"wall": ["brick", "8a4a34"], "roof": ["flat", "7a6e60"], "awn": ["f4ead5", "3a5a3a"], "sign": ["2c4a34", "e2b64c", "ffe9b8"], "goods": ["c86a5a", "e8c85a", "a8482e", "f4ead5"], "trim": "e8d9b0", "door": 0.8, "door_c": "2c4a34", "up": 4},
	"taqueria": {"wall": ["plaster", "f08a4a"], "roof": ["flat", "a07a54"], "awn": ["2a9a8a", "f8d25a"], "sign": ["b8307a", "f8d25a", "ffffff"], "goods": ["f2cf3a", "d8432f", "6aa83a"], "trim": "2a9a8a", "door": 0.5, "door_c": "b8307a", "papel": true},
	"barbershop": {"wall": ["brick", "96503a"], "roof": ["flat", "766a60"], "awn": ["c0392f", "f4ead5"], "sign": ["1f3a6a", "f4ead5", "ffffff"], "goods": ["8a2a2a", "c8ccd0", "8a2a2a"], "trim": "f4ead5", "door": 0.78, "door_c": "1f3a6a", "up": 4, "poles": true},
	"tailor": {"wall": ["stone", "cbbfa6"], "roof": ["flat", "827a6c"], "awn": ["2a3a5a", "2a3a5a"], "sign": ["1c2438", "e2b64c", "f4dfa8"], "goods": ["3a3a44", "6a4a34", "2a3a5a", "a8a49a"], "trim": "e2b64c", "door": 0.5, "door_c": "3a2a20", "up": 5},
	"haberdasher": {"wall": ["stone", "e2d8c4"], "roof": ["flat", "8a8274"], "awn": ["5a1f34", "5a1f34"], "sign": ["3a1424", "e2b64c", "f8e4b0"], "goods": ["2a2a30", "7a5a3a", "5a1f34", "d8d0c0"], "trim": "e2b64c", "door": 0.5, "door_c": "2a1a1c", "up": 5},
	"tattoo": {"wall": ["brick", "4a4450"], "roof": ["flat", "5c5660"], "awn": ["1c1a22", "b8302c"], "sign": ["17151c", "b8302c", "ffd8c8"], "goods": ["b8302c", "2a8a9a", "e2b64c"], "trim": "b8302c", "door": 0.2, "door_c": "8a1f1f", "neon": "ff4a4a"},
	"arms": {"wall": ["planks", "5f6a4a"], "roof": ["flat", "6a6a58"], "awn": ["3a4428", "c8b07a"], "sign": ["2a3220", "c8b07a", "f4e6b8"], "goods": ["3a3a3e", "7a5230", "3a3a3e", "c8a040"], "trim": "2f2f33", "door": 0.8, "door_c": "3a3a3e", "bars": true},
	"furnishings": {"wall": ["plaster", "d88a3a"], "roof": ["flat", "8a7050"], "awn": ["7a3a1c", "f0c060"], "sign": ["5a2a18", "f0a040", "ffe0a0"], "goods": ["7a4a2c", "3a7a7a", "c8552e", "e8c04a"], "trim": "5a2a18", "door": 0.82, "door_c": "5a2a18"},
	"funeral": {"wall": ["planks", "e4e0d6"], "roof": ["gable", "3f4450"], "awn": ["2a2a34", "2a2a34"], "sign": ["23232c", "c8c4b8", "f4f0e4"], "goods": ["f4f0e4", "a87ab0", "f4f0e4"], "trim": "ffffff", "door": 0.5, "door_c": "23232c", "garden": "d8c8ea"},
	"gallery": {"wall": ["plaster", "f2f0ea"], "roof": ["flat", "b8b6b0"], "awn": [], "sign": ["1c1c20", "f2f0ea", "ffffff"], "goods": ["d8432f", "2a6ab0", "f2c230", "1c1c20"], "trim": "2a2a30", "door": 0.86, "door_c": "2a2a30", "sky": true},
	"alfredos": {"wall": ["stone", "d8c49a"], "roof": ["gable", "b0563a"], "awn": ["7a1f2a", "7a1f2a"], "sign": ["5a1420", "e2b64c", "f8e0a0"], "goods": ["f4ead5", "8a1f2a", "f4ead5", "e2b64c"], "trim": "6a4a2c", "door": 0.5, "door_c": "5a2a1c", "tables": true},
	"bodyguards": {"wall": ["stone", "6e7480"], "roof": ["flat", "565b66"], "awn": ["20242c", "20242c"], "sign": ["20242c", "b8c0cc", "ffffff"], "goods": ["20242c", "b8c0cc"], "trim": "20242c", "door": 0.5, "door_c": "20242c", "up": 4, "bars": true},
	"events_office": {"wall": ["plaster", "e8b8a8"], "roof": ["flat", "9a8478"], "awn": ["ffffff", "d86a7a"], "sign": ["a83a52", "ffe4d0", "ffffff"], "goods": ["ffffff", "e2b64c", "e87a9a", "ffffff"], "trim": "ffffff", "door": 0.2, "door_c": "a83a52", "up": 3},
	"travel_agency": {"wall": ["plaster", "6ab4c4"], "roof": ["flat", "7c8c90"], "awn": ["f8d25a", "ffffff"], "sign": ["1f5a7a", "f8d25a", "ffffff"], "goods": ["f08a4a", "3a9ad0", "6aa83a", "f8d25a"], "trim": "ffffff", "door": 0.8, "door_c": "e2682e", "up": 4},
	"charity_office": {"wall": ["brick", "a8674a"], "roof": ["gable", "5c6470"], "awn": ["3a5a8a", "f4ead5"], "sign": ["2a4468", "f4ead5", "ffffff"], "goods": ["f4ead5", "c88a4a", "6a8ab0"], "trim": "f4ead5", "door": 0.5, "door_c": "2a4468", "garden": "f0d060"},
	"realty": {"wall": ["planks", "f0e4c8"], "roof": ["gable", "c86a3a"], "awn": ["e2682e", "ffffff"], "sign": ["b8401f", "ffffff", "ffffff"], "goods": ["f4ead5", "6aa83a", "f4ead5", "3a9ad0"], "trim": "ffffff", "door": 0.5, "door_c": "b8401f", "garden": "f08a4a"},
}


static func paint(pid: String, b: BPaint) -> void:
	if pid == "home":
		_home(b)
	elif pid == "dragon":
		_dragon(b)
	elif pid.begins_with("sub_") and pid != "sub_diner":
		_subway(b, pid)
	elif pid.begins_with("bus_"):
		_bus(b)
	else:
		_store(b, pid, STORES[pid] if STORES.has(pid) else _made_up(b))


## A place nobody has designed yet still gets a proper shop, in colours of its own.
static func _made_up(b: BPaint) -> Dictionary:
	var keys: Array = STORES.keys()
	var s: Dictionary = STORES[keys[b.rng.randi() % keys.size()]].duplicate()
	var hue := b.rng.randf()
	s.awn = [Color.from_hsv(hue, 0.6, 0.65).to_html(false), "f4ead5"]
	s.sign = [Color.from_hsv(hue, 0.6, 0.35).to_html(false), "e2b64c", "ffffff"]
	s.erase("lot")
	return s


static func wall(b: BPaint, x: float, y: float, w: float, h: float, kind: String, c: Color) -> void:
	match kind:
		"brick": b.brick(x, y, w, h, c, 5, 2.5)
		"stone": b.brick(x, y, w, h, c, 10, 5)
		"planks": b.planks(x, y, w, h, c, 3)
		"tile": b.pavers(x, y, w, h, c, 3)
		"steel": b.planks(x, y, w, h, c, 4)
		_:
			b.vg(x, y, w, h, c.lightened(0.06), c.darkened(0.06))
			b.speck(x, y, w, h, c.darkened(0.12), 0.03)


## A pitched roof running left to right: sunny front slope, darker back slope, ridge and gutter.
static func gable(b: BPaint, x: float, y: float, w: float, h: float, c: Color) -> void:
	b.r(x, y, w, h, BPaint.INK)
	b.shingles(x + 1, y + 1, w - 2, h * 0.4, c.darkened(0.22))
	b.shingles(x + 1, y + h * 0.4, w - 2, h * 0.6 - 2, c)
	b.r(x + 1, y + h * 0.4 - 1, w - 2, 2, c.lightened(0.3))
	b.r(x, y + h - 2, w, 2, CREAM.darkened(0.1))
	b.r(x, y + h - 0.5, w, 0.5, BPaint.INK)


static func _store(b: BPaint, pid: String, s: Dictionary) -> void:
	var w := b.w
	var h := b.h
	var c := Color(s.wall[1])
	var trim := Color(s.trim)
	b.pavers(2, 2, w - 4, h - 4, Color("a0947a"), 6)
	b.shade(8, 10, w - 10, h - 20, 0.3)
	var y := 36.0
	var bot := h - 10
	var x := 4.0
	var bw := w - 8
	if s.roof[0] == "gable":
		gable(b, 2, 4, w - 4, y - 3, Color(s.roof[1]))
		b.r(w - 22, 5, 8, 10, BPaint.INK)
		b.brick(w - 21, 6, 6, 9, Color("9a4a34"), 3, 2)
		b.anim.append({"k": "smoke", "p": Vector2(w - 18, 6)})
	else:
		b.roof(x, 4, bw, y - 3, Color(s.roof[1]), c.lightened(0.2) if s.wall[0] != "brick" else Color("cbb894"))
		b.hvac(9, 10)
		b.vent(w - 15, 11)
		b.vent(w - 15, 22)
		if s.has("sky"):
			b.skylight(23, 9, w - 46, 18)
	wall(b, x, y, bw, bot - y, s.wall[0], c)
	b.wall_finish(x, y, bw, bot - y)
	# window display, door, kick plate
	var dx := clampf(x + 5 + (bw - 22) * float(s.door), 9.0, w - 21.0)
	var sy := y + 25
	var sh := bot - sy - 4
	var goods: Array = []
	for g: String in s.goods:
		goods.append(Color(g))
	for span in [Vector2(x + 5, dx - 4), Vector2(dx + 16, w - 9)]:
		var ww: float = span.y - span.x
		if ww < 9:
			continue
		b.shopfront(span.x, sy, ww, sh, trim, goods)
		if s.has("bars"):
			for i in int(ww / 3.0):
				b.r(span.x + 1.5 + i * 3, sy, 0.5, sh, Color("26262a"))
				b.dark(span.x + 1.5 + i * 3, sy, 0.5, sh)
		b.r(span.x - 1, sy + sh + 1, ww + 2, 2.5, trim.darkened(0.3))
	b.door(dx, bot - 17, 12, 17, Color(s.door_c), trim)
	if s.awn.size() > 0:
		b.awning(x + 2, y + 17, bw - 4, 6, Color(s.awn[0]), Color(s.awn[1]))
	b.board(8, y - 1, w - 16, 16, Color(s.sign[0]), Color(s.sign[1]), Color(s.sign[2]))
	b.sconce(13, y + 16)
	b.sconce(w - 13, y + 16)
	if s.has("neon"):
		b.neon(8, y + 15.5, w - 16, 1, Color(s.neon))
		b.glows.append({"p": Vector2(w / 2, y + 10), "r": 36.0, "c": Color(s.neon)})
	_emblem(b, pid, w / 2, 19.0)
	# the pavement
	if s.has("poles"):
		for px in [dx - 4.5, dx + 14.0]:
			b.r(px, bot - 16, 3, 12, CREAM)
			for i in 4:
				b.r(px, bot - 16 + i * 3, 3, 1, RED if i % 2 == 0 else Color("2a5fb0"))
			b.l(px, bot - 16, 3, 12, Color(1, 0.95, 0.9, 0.7))
			b.r(px - 0.5, bot - 17.5, 4, 1.5, GOLD)
			b.r(px - 0.5, bot - 4, 4, 1.5, GOLD)
	if s.has("crates"):
		var fruit: Array[Color] = [Color("d8432f"), Color("f08a2a"), Color("6aa83a"), Color("f2cf3a"), Color("8a4a9a")]
		for i in 5:
			var fx := (10.0 if float(s.door) > 0.5 else 32.0) + i * 11
			if fx + 9 > w - 6:
				break
			b.shade(fx + 1, bot + 2, 10, 6, 0.3)
			b.r(fx, bot - 1, 10, 7, WOOD)
			b.r(fx, bot + 4, 10, 1, WOOD.lightened(0.3))
			for k in 8:
				b.ell(fx + 1.6 + (k % 4) * 2.2, bot + 0.6 + (k / 4) * 2, 1.2, 1.1, fruit[i].lightened(b.rng.randf() * 0.2))
	if s.has("papel"): # strings of cut-paper flags
		for i in 9:
			b.r(8 + i * (w - 20) / 8.0, y + 23.5 + absf(i - 4.0) * -0.4 + 1.6, 4, 3, [Color("e84a8a"), Color("4ac8d8"), Color("f8d25a"), Color("6ac85a")][i % 4])
	if s.has("tables"):
		for tx in [14.0, 26.0, w - 27.0, w - 15.0]:
			b.ell(tx + 1, bot + 5, 4.5, 3, Color(0.07, 0.03, 0.12, 0.3))
			b.ell(tx, bot + 3.5, 4, 3, Color.WHITE)
			b.ell(tx, bot + 3.5, 1, 1, Color("d8432f"))
			b.l(tx - 0.5, bot + 2.5, 1, 1.5, BPaint.WARM)
	if s.has("lot"): # cars on show, in the window and out front
		var cols: Array = [Color("c0392f"), Color("2a8a9a"), Color("e8b83c")] if pid == "dealer" else [Color("8a1f2a"), Color("e8e2d0"), Color("1f3a5a")]
		b.car(12, sy + 3, cols[0], true)
		b.car(40, sy + 3, cols[1], true)
		for i in 12:
			b.r(8 + i * (w - 18) / 11.0, y + 24.5, 3, 2.5, [RED, Color("f8d25a"), Color("2a8a9a")][i % 3] if pid == "dealer" else GOLD)
	if s.has("garden"):
		b.lawn(4, bot + 1, w - 8, h - bot - 4)
		b.pavers(dx - 1, bot, 14, h - bot - 2, Color("c4b594"), 4)
		b.planter(6, bot + 1, dx - 12, Color(s.garden))
		b.planter(dx + 18, bot + 1, w - dx - 25, Color(s.garden))
	elif not s.has("crates") and not s.has("tables"):
		b.planter(7, bot + 2, 10, Color("e86a5a"))
		b.planter(w - 17, bot + 2, 10, Color("e86a5a"))
	_flair(b, pid, s, dx, y, sy, bot)


## What makes this shop its own: a different rooftop, a welcome mat with light spilling out of the door, and a
## neon OPEN sign (or its own hanging board) in the window. Picked by the shop's id so it never changes.
static func _flair(b: BPaint, pid: String, s: Dictionary, dx: float, y: float, sy: float, bot: float) -> void:
	var w := b.w
	var h := hash(pid)
	# welcome mat and the warm pool of light on the pavement (only at night)
	b.r(dx - 0.5, bot + 0.5, 13, 3, Color("5a2a24"))
	b.r(dx + 0.5, bot + 1.2, 11, 1.6, Color("7a3a2e"))
	b.r(dx - 0.5, bot + 0.5, 13, 0.5, GOLD.darkened(0.2))
	b.l(dx - 3, bot, 19, 6, Color(1.0, 0.82, 0.48, 0.3))
	b.l(dx, bot + 0.5, 12, 3, Color(1.0, 0.9, 0.6, 0.6))
	# OPEN sign in the window beside the door, and a lit hours plate on the door frame
	var ox := 12.0 if dx > w * 0.4 else w - 26.0
	if not s.has("garden") and not s.has("sky") and s.goods.size() > 0:
		b.r(ox - 1, sy + 2, 14, 5, BPaint.INK)
		b.r(ox, sy + 3, 12, 3, Color("3a1414"))
		for i in 4:
			b.r(ox + 1.2 + i * 2.7, sy + 3.8, 1.6, 1.4, Color("7a2a2a"))
		b.anim.append({"k": "blink", "r": Rect2(ox, sy + 3, 12, 3), "c": Color(1.0, 0.3, 0.25, 0.85), "rate": 0.4, "off": float(h % 10) / 10.0})
		b.glows.append({"p": Vector2(ox + 6, sy + 4.5), "r": 12.0, "c": Color("ff4a3a")})
	b.r(dx + 13.5, bot - 11, 2.5, 4, Color("c8b88a"))
	b.both(dx + 13.8, bot - 10.4, 1.9, 2.8, BPaint.WARM)
	# rooftop: flat roofs get something of their own in the gap beside the emblem
	if s.roof[0] == "flat":
		match absi(h) % 6:
			0: # water tower
				b.tank(27, 15, 4.5)
			1: # radio mast with a red lamp
				b.r(27, 12, 0.5, 15, BPaint.INK)
				b.r(23, 16, 9, 0.5, BPaint.INK)
				b.r(24.5, 20, 6, 0.5, BPaint.INK)
				b.both(26.6, 11, 1.5, 1.5, Color("ff3a2a"))
			2: # satellite dish
				b.ell(28, 20, 5, 5, BPaint.INK)
				b.ell(28, 19.7, 4.3, 4.3, Color("d8dde0"))
				b.ell(28, 19.7, 1.2, 1.2, Color("7a8088"))
				b.line(Vector2(28, 19.7), Vector2(31, 14), 0.6, BPaint.INK)
			3: # stair hut
				b.stair_hut(21, 12, Color(s.wall[1]))
			4: # skylight
				b.skylight(21, 14, 12, 8)
			_: # a row of pigeons and a pipe
				b.r(21, 21, 12, 1.5, Color("6a6a70"))
				for i in 3:
					b.r(23 + i * 3.5, 18.6, 2.2, 2.4, Color("a8a8b0") if i != 1 else Color("c8c0b8"))
		# the far side: a vent stack and a stack of crates
		if absi(h / 7) % 3 == 0:
			b.r(70, 22, 8, 6, WOOD)
			b.r(70, 24.5, 8, 0.5, WOOD.darkened(0.4))
			b.r(70, 22, 8, 0.5, WOOD.lightened(0.3))


## The big thing on the roof. Centre x, y; about 28 pixels across.
static func _emblem(b: BPaint, pid: String, x: float, y: float) -> void:
	var sh := Color(0.07, 0.03, 0.12, 0.32)
	var I := BPaint.INK
	match pid:
		"lucia": # a steaming pot of sauce
			b.ell(x + 2, y + 6, 15, 7, sh)
			b.r(x - 16, y - 2, 32, 3, I)
			b.r(x - 12, y - 4, 24, 13, I)
			b.r(x - 11, y - 3, 22, 11, Color("c8ccd0"))
			b.r(x - 11, y - 3, 4, 11, Color("eef2f4"))
			b.r(x + 6, y - 3, 5, 11, Color("8a9098"))
			b.ell(x, y - 4, 12, 4, I)
			b.ell(x, y - 4, 11, 3.2, Color("d8432f"))
			b.ell(x - 3, y - 4.6, 4, 1.2, Color("f07a5a"))
			b.line(Vector2(x + 4, y - 4), Vector2(x + 13, y - 13), 2, Color("c89a5a"))
			b.anim.append({"k": "smoke", "p": Vector2(x - 2, y - 4)})
		"pizzeria":
			b.ell(x + 2, y + 3, 14, 13, sh)
			b.ell(x, y, 14, 13, I)
			b.ell(x, y, 13, 12, Color("d89a44"))
			b.ell(x, y, 10.5, 9.6, Color("d8432f"))
			b.ell(x, y, 9.6, 8.8, Color("f2cc62"))
			for p in [Vector2(-4, -4), Vector2(4, -3), Vector2(-1, 3), Vector2(5, 4), Vector2(-6, 2)]:
				b.ell(x + p.x, y + p.y, 1.9, 1.8, Color("b8322a"))
			for p in [Vector2(0, -6), Vector2(-3, 0), Vector2(2, 6)]:
				b.r(x + p.x, y + p.y, 2, 1, Color("4a8a3a"))
			for i in 4:
				var a := i * PI / 4.0
				b.line(Vector2(x, y) - Vector2(cos(a), sin(a)) * 12, Vector2(x, y) + Vector2(cos(a), sin(a)) * 12, 0.5, Color("b8803a"))
		"cleaners": # a shirt on a hanger
			b.poly([Vector2(x - 14, y), Vector2(x - 5, y - 8), Vector2(x + 5, y - 8), Vector2(x + 14, y), Vector2(x + 10, y + 5), Vector2(x + 7, y + 2), Vector2(x + 7, y + 13), Vector2(x - 7, y + 13), Vector2(x - 7, y + 2), Vector2(x - 10, y + 5)] as Array[Vector2], I)
			b.poly([Vector2(x - 12, y), Vector2(x - 4, y - 7), Vector2(x + 4, y - 7), Vector2(x + 12, y), Vector2(x + 10, y + 3), Vector2(x + 6, y), Vector2(x + 6, y + 12), Vector2(x - 6, y + 12), Vector2(x - 6, y), Vector2(x - 10, y + 3)] as Array[Vector2], Color.WHITE)
			b.poly([Vector2(x - 4, y - 7), Vector2(x + 4, y - 7), Vector2(x, y - 2)] as Array[Vector2], Color("2a7ab0"))
			for i in 3:
				b.r(x - 0.5, y + i * 4, 1, 1, Color("2a7ab0"))
			b.line(Vector2(x, y - 8), Vector2(x, y - 13), 1.2, GOLD)
			b.line(Vector2(x, y - 13), Vector2(x + 3, y - 12), 1.2, GOLD)
		"dealer", "showcase":
			b.shade(x - 15, y - 2, 34, 14, 0.3)
			b.r(x - 18, y - 7, 36, 15, I)
			b.ell(x, y, 17, 6.5, Color("f8d25a") if pid == "dealer" else Color("e2b64c"))
			b.car(x - 11, y - 6, Color("c0392f") if pid == "dealer" else Color("e8e2d0"), true)
			b.bulbs(Vector2(x - 17, y - 8), Vector2(x + 17, y - 8), 9)
			b.bulbs(Vector2(x + 17, y + 8), Vector2(x - 17, y + 8), 9)
		"diner", "sub_diner": # coffee cup
			b.ell(x + 2, y + 9, 14, 4, sh)
			b.ell(x, y + 8, 14, 3.6, I)
			b.ell(x, y + 7.5, 13, 2.8, CREAM)
			b.ell(x + 10, y, 5, 5, I)
			b.ell(x + 10, y, 3, 3, Color("8a9294"))
			b.poly([Vector2(x - 11, y - 7), Vector2(x + 10, y - 7), Vector2(x + 7, y + 7), Vector2(x - 8, y + 7)] as Array[Vector2], I)
			b.poly([Vector2(x - 10, y - 6), Vector2(x + 9, y - 6), Vector2(x + 6, y + 6), Vector2(x - 7, y + 6)] as Array[Vector2], Color("e6f0f0"))
			b.r(x - 8, y - 1, 15, 3, RED)
			b.ell(x - 0.5, y - 6.5, 10, 2.4, Color("5a3420"))
			b.anim.append({"k": "smoke", "p": Vector2(x - 1, y - 7)})
			b.neon(x - 8, y - 0.5, 15, 1.5, Color("ff5a4a"))
		"produce", "grocery": # crate of fruit / a bright fish and pineapple
			b.shade(x - 13, y, 30, 13, 0.3)
			b.r(x - 15, y - 1, 30, 12, I)
			for i in 9:
				b.ell(x - 11 + (i % 5) * 5.5 + (i / 5) * 2.7, y - 1 - (i / 5) * 4.0, 3.2, 3.1, [Color("d8432f"), Color("f08a2a"), Color("6aa83a"), Color("f2cf3a")][(i * 3) % 4])
				b.ell(x - 12 + (i % 5) * 5.5 + (i / 5) * 2.7, y - 2 - (i / 5) * 4.0, 1, 1, Color(1, 1, 1, 0.5))
			b.planks(x - 14, y + 1, 28, 9, Color("b8824a") if pid == "produce" else Color("2a6ab0"), 3)
			b.r(x - 14, y + 1, 2, 9, Color("8a5a30") if pid == "produce" else Color("f2cf3a"))
			b.r(x + 12, y + 1, 2, 9, Color("8a5a30") if pid == "produce" else Color("f2cf3a"))
		"deli": # a long sandwich
			b.shade(x - 15, y + 4, 34, 6, 0.3)
			b.r(x - 17, y - 7, 34, 14, I)
			b.r(x - 16, y - 6, 32, 5, Color("d8a050"))
			b.r(x - 15, y - 6, 30, 1.5, Color("f0c880"))
			b.r(x - 16, y - 1, 32, 2, Color("6aa83a"))
			b.r(x - 16, y + 0.5, 32, 1.5, Color("e87a6a"))
			b.r(x - 16, y + 2, 32, 1, Color("f8dc6a"))
			b.r(x - 16, y + 3, 32, 3, Color("c08a40"))
			for i in 7:
				b.r(x - 13 + i * 4.3, y - 4.5, 1, 1, CREAM)
			b.r(x - 0.5, y - 13, 1, 8, CREAM)
			b.ell(x, y - 13, 2, 2, Color("6a8a2a"))
		"taqueria": # sun and taco
			for i in 12:
				var a := i * TAU / 12.0
				b.line(Vector2(x, y), Vector2(x, y) + Vector2(cos(a) * 16, sin(a) * 13), 2.4, Color("f8d25a") if i % 2 == 0 else Color("e8503a"))
			b.ell(x, y + 3, 12, 9, I)
			b.ell(x, y + 3, 11, 8, Color("f0b848"))
			b.r(x - 13, y + 5, 26, 8, Color("a07a54"))
			b.r(x - 11.5, y + 4, 23, 1.5, I)
			for i in 8:
				b.ell(x - 9 + i * 2.6, y - 3.5 - sin(i * PI / 7.0) * 2.0, 1.8, 1.8, [Color("6aa83a"), Color("d8432f"), Color("f4ead5")][i % 3])
		"barbershop":
			b.shade(x - 1, y - 8, 10, 24, 0.3)
			b.r(x - 5, y - 14, 10, 28, I)
			b.r(x - 4, y - 10, 8, 20, CREAM)
			for i in 4:
				b.poly([Vector2(x - 4, y - 6 + i * 5), Vector2(x + 4, y - 9.5 + i * 5), Vector2(x + 4, y - 7.5 + i * 5), Vector2(x - 4, y - 4 + i * 5)] as Array[Vector2], RED if i % 2 == 0 else Color("2a5fb0"))
			b.l(x - 4, y - 10, 8, 20, Color(1, 0.95, 0.9, 0.75))
			b.r(x - 4, y - 13, 8, 3, GOLD)
			b.r(x - 4, y + 10, 8, 3, GOLD)
			for s in [-1.0, 1.0]: # crossed scissors
				b.line(Vector2(x + s * 24, y - 8), Vector2(x + s * 14, y + 8), 1.6, Color("dfe4e8"))
				b.line(Vector2(x + s * 14, y - 8), Vector2(x + s * 24, y + 8), 1.6, Color("dfe4e8"))
				b.ell(x + s * 14, y + 9, 2.4, 2.4, RED)
				b.ell(x + s * 24, y + 9, 2.4, 2.4, RED)
		"tailor": # spool and needle
			b.shade(x - 7, y - 6, 18, 20, 0.3)
			b.r(x - 9, y - 12, 18, 24, I)
			b.r(x - 8, y - 11, 16, 4, Color("c89a5a"))
			b.r(x - 8, y + 7, 16, 4, Color("c89a5a"))
			b.planks(x - 6, y - 7, 12, 14, Color("2a4a8a"), 2)
			b.line(Vector2(x + 12, y + 12), Vector2(x + 18, y - 12), 1.5, Color("eef2f4"))
			b.line(Vector2(x + 6, y + 3), Vector2(x + 17, y - 9), 0.7, Color("5a7ac0"))
		"haberdasher": # top hat
			b.ell(x + 2, y + 9, 17, 5, sh)
			b.ell(x, y + 7, 16, 4.5, I)
			b.ell(x, y + 6.3, 15, 3.6, Color("34343e"))
			b.r(x - 9, y - 11, 18, 17, I)
			b.r(x - 8, y - 10, 16, 16, Color("2a2a33"))
			b.r(x - 7, y - 10, 2, 16, Color("5a5a68"))
			b.r(x - 9, y + 1, 18, 4, Color("8a1f3a"))
			b.ell(x, y - 11, 9, 2.6, Color("4a4a56"))
		"tattoo": # heart with an anchor
			b.ell(x - 5, y - 4, 7, 7, I)
			b.ell(x + 5, y - 4, 7, 7, I)
			b.poly([Vector2(x - 12, y - 2), Vector2(x + 12, y - 2), Vector2(x, y + 14)] as Array[Vector2], I)
			for lay: bool in [false, true]:
				var hc := Color("d8302e") if not lay else Color("ff5a4a")
				b.ell(x - 5, y - 4, 5.8, 5.8, hc, lay)
				b.ell(x + 5, y - 4, 5.8, 5.8, hc, lay)
				b.poly([Vector2(x - 10.5, y - 1.5), Vector2(x + 10.5, y - 1.5), Vector2(x, y + 11.5)] as Array[Vector2], hc, lay)
				b.r(x - 0.75, y - 8, 1.5, 15, CREAM) if not lay else b.l(x - 0.75, y - 8, 1.5, 15, CREAM)
			b.r(x - 4, y - 5, 8, 1.3, CREAM)
			b.line(Vector2(x - 6, y + 2), Vector2(x, y + 7), 1.4, CREAM)
			b.line(Vector2(x + 6, y + 2), Vector2(x, y + 7), 1.4, CREAM)
		"arms": # crossed rifles on a target
			b.ell(x + 2, y + 3, 14, 13, sh)
			for i in 5:
				b.ell(x, y, 13.5 - i * 2.7, 12.5 - i * 2.5, [I, CREAM, RED, CREAM, RED][i])
			for s in [-1.0, 1.0]:
				b.line(Vector2(x - s * 19, y + 11), Vector2(x - s * 8, y + 4), 4, Color("8a5a34"))
				b.line(Vector2(x - s * 9, y + 5), Vector2(x + s * 18, y - 12), 2, Color("2c2c32"))
		"furnishings": # a record and a speaker
			b.ell(x - 5, y + 2, 13, 13, sh)
			b.ell(x - 7, y, 12.5, 12.5, I)
			b.ell(x - 7, y, 11, 11, Color("2f2f38"))
			b.ell(x - 7, y, 8, 8, I)
			b.ell(x - 7, y, 7.4, 7.4, Color("2f2f38"))
			b.ell(x - 7, y, 4.5, 4.5, Color("e2682e"))
			b.ell(x - 7, y, 1, 1, CREAM)
			b.r(x + 8, y - 11, 14, 23, I)
			b.r(x + 9, y - 10, 12, 21, WOOD)
			b.ell(x + 15, y - 5, 3.4, 3.4, I)
			b.ell(x + 15, y - 5, 1.5, 1.5, Color("8a8a90"))
			b.ell(x + 15, y + 4, 5, 5, I)
			b.ell(x + 15, y + 4, 2.4, 2.4, Color("8a8a90"))
		"funeral", "charity_office": # a wreath / a dove
			if pid == "funeral":
				b.ell(x, y, 11, 10, Color("2f4a2c"))
				b.ell(x, y, 6, 5.4, Color("4a4f5c"))
				for i in 9:
					var a := i * TAU / 9.0
					b.ell(x + cos(a) * 8.5, y + sin(a) * 7.7, 2, 2, Color("f4f0f8") if i % 2 == 0 else Color("b89ad0"))
			else:
				b.poly([Vector2(x - 13, y + 2), Vector2(x - 2, y - 2), Vector2(x - 6, y - 12), Vector2(x + 6, y - 3), Vector2(x + 13, y - 5), Vector2(x + 7, y + 4), Vector2(x - 3, y + 7)] as Array[Vector2], Color.WHITE)
				b.poly([Vector2(x - 3, y - 1), Vector2(x - 6, y - 12), Vector2(x + 5, y - 2)] as Array[Vector2], Color("d4dee8"))
				b.line(Vector2(x + 12, y - 4), Vector2(x + 17, y - 1), 1.2, Color("5a8a3a"))
		"alfredos": # wine glass and bottle
			b.r(x - 13, y - 5, 8, 16, I)
			b.r(x - 12, y - 4, 6, 14, Color("2f5a34"))
			b.r(x - 11, y - 13, 4, 9, Color("2f5a34"))
			b.r(x - 11, y - 13, 4, 3, Color("8a1f2a"))
			b.r(x - 12, y + 1, 6, 5, CREAM)
			b.ell(x + 7, y - 6, 7, 8, Color("e8eef0"))
			b.ell(x + 7, y - 4, 5.6, 5.8, Color("8a1f2a"))
			b.r(x + 6.2, y + 1, 1.6, 9, Color("e8eef0"))
			b.ell(x + 7, y + 10, 5, 1.6, Color("e8eef0"))
		"bodyguards": # shield
			b.poly([Vector2(x - 12, y - 11), Vector2(x, y - 14), Vector2(x + 12, y - 11), Vector2(x + 11, y + 4), Vector2(x, y + 14), Vector2(x - 11, y + 4)] as Array[Vector2], I)
			b.poly([Vector2(x - 10.5, y - 9.5), Vector2(x, y - 12), Vector2(x, y + 12), Vector2(x - 9.5, y + 3)] as Array[Vector2], Color("d4dce6"))
			b.poly([Vector2(x, y - 12), Vector2(x + 10.5, y - 9.5), Vector2(x + 9.5, y + 3), Vector2(x, y + 12)] as Array[Vector2], Color("98a4b4"))
			b.r(x - 8, y - 5, 16, 3, Color("20242c"))
			b.r(x - 2, y - 2, 4, 6, Color("20242c"))
			b.r(x - 5, y + 4, 10, 2.5, Color("20242c"))
		"events_office": # wedding cake
			b.ell(x + 2, y + 10, 15, 4, sh)
			for i in 3:
				var hw := 13.0 - i * 4
				b.r(x - hw - 0.5, y + 4 - i * 7, hw * 2 + 1, 7.5, I)
				b.r(x - hw, y + 4 - i * 7, hw * 2, 7, Color("fff6ec"))
				b.r(x - hw, y + 4 - i * 7, hw * 2, 1.5, Color("e87a9a"))
				b.r(x + hw - 2, y + 5.5 - i * 7, 2, 5.5, Color("d8c8bc"))
			b.r(x - 2, y - 14, 1.6, 4, Color("20242c"))
			b.r(x + 0.5, y - 14, 1.8, 4, Color.WHITE)
		"travel_agency": # airliner over a globe
			b.ell(x, y + 1, 12.5, 12, I)
			b.ell(x, y + 1, 11.5, 11, Color("3a8ac8"))
			b.ell(x - 4, y - 2, 4, 4.4, Color("6ab05a"))
			b.ell(x + 5, y + 5, 3.4, 3, Color("6ab05a"))
			b.line(Vector2(x - 17, y + 8), Vector2(x + 16, y - 9), 4, Color.WHITE)
			b.poly([Vector2(x - 2, y), Vector2(x + 3, y - 2.5), Vector2(x + 7, y + 11), Vector2(x + 4, y + 11)] as Array[Vector2], Color("dce4ea"))
			b.poly([Vector2(x - 3, y + 1), Vector2(x + 2, y - 2), Vector2(x - 9, y - 12), Vector2(x - 11, y - 10)] as Array[Vector2], Color("dce4ea"))
			b.poly([Vector2(x - 17, y + 8), Vector2(x - 13, y + 6), Vector2(x - 19, y - 1), Vector2(x - 21, y)] as Array[Vector2], RED)
		"realty": # house and SOLD post
			b.poly([Vector2(x - 13, y), Vector2(x, y - 13), Vector2(x + 13, y)] as Array[Vector2], Color.WHITE)
			b.poly([Vector2(x - 10, y - 1), Vector2(x, y - 10.5), Vector2(x + 10, y - 1)] as Array[Vector2], Color("e2682e"))
			b.r(x - 9, y - 1, 18, 11, Color.WHITE)
			b.r(x - 2.5, y + 3, 5, 7, Color("b8401f"))
			b.r(x - 7, y + 2, 3, 3, Color("3a9ad0"))
			b.r(x + 4, y + 2, 3, 3, Color("3a9ad0"))
		"gallery":
			for i in 3: # sculptures on the roof edge
				b.ell(x - 26 + i * 26, y + 13, 2.2, 2.2, [RED, Color("2a6ab0"), Color("f2c230")][i])
		_:
			b.tank(x + 14, y, 7)


## Your apartment: a brick walk-up with a fire escape, washing on the line and tomatoes on the roof.
static func _home(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var c := Color("a85c40")
	b.pavers(2, 2, w - 4, h - 4, Color("a0947a"), 6)
	b.shade(8, 10, w - 10, h - 20, 0.3)
	b.roof(4, 4, w - 8, 25, Color("77706a"), Color("cbb48e"))
	b.stair_hut(9, 9, c)
	b.tank(w - 17, 15, 7)
	for i in 3: # planter boxes
		b.r(26, 9 + i * 5, 14, 4, WOOD)
		b.r(26.5, 9.5 + i * 5, 13, 2.5, Color("4c7a35"))
		for k in 4:
			b.r(28 + k * 3, 10 + i * 5, 1, 1, RED)
	b.r(45, 9, 0.7, 13, BPaint.INK) # washing line
	b.r(67, 9, 0.7, 13, BPaint.INK)
	b.r(45, 10, 22, 0.5, CREAM)
	for i in 4:
		b.r(47 + i * 5, 10.5, 3.6, [6.0, 4.5, 7.0, 5.0][i], [Color.WHITE, Color("6a9ac0"), Color("e8c05a"), Color("d87a6a")][i])
	var y := 27.0
	var bot := h - 9
	b.brick(4, y, w - 8, bot - y, c, 5, 2.5)
	b.cornice(3, y - 1, w - 6, Color("d8c49a"))
	for j in 3:
		for i in 5:
			if j == 2 and i == 2:
				continue
			b.win(9 + i * 17.0, y + 9 + j * 17, 9, 10, Color("e4d4ae"), 0.65, 1)
			if (i + j) % 3 == 0:
				b.planter(8.5 + i * 17, y + 18 + j * 17, 10, [RED, Color("f0b040"), Color("e88ab0")][j])
	b.wall_finish(4, y, w - 8, bot - y)
	# fire escape over the second and fourth columns
	for j in 2:
		var fy := y + 20.5 + j * 17
		b.r(23, fy, 15, 1, BPaint.INK)
		b.r(23, fy - 5, 15, 0.5, BPaint.INK)
		for k in 6:
			b.r(23 + k * 2.9, fy - 5, 0.5, 5, BPaint.INK)
		b.line(Vector2(24, fy + 1), Vector2(36, fy + 13), 1, BPaint.INK)
	b.door(42, bot - 16, 12, 16, Color("2a5a4a"), Color("e4d4ae"))
	b.sconce(39, bot - 12)
	b.sconce(57, bot - 12)
	b.steps(40, bot, 16, 3, Color("b8a88a"))
	b.board(16, y + 26 - 7, w - 32, 11, Color("2a4a40"), GOLD, Color("fff0c8"))
	b.bush(10, h - 7, 4)
	b.bush(w - 10, h - 7, 4)
	b.r(70, bot - 1, 7, 6, Color("5a6268")) # bin
	b.r(69.5, bot - 2, 8, 1.5, Color("8a9298"))


## The Golden Dragon: two sweeping tiled roofs, red lacquer columns, lanterns and a gold dragon.
static func _dragon(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	var red := Color("b82a24")
	var jade := Color("2f8a6a")
	var cx := w / 2
	b.pavers(2, 2, w - 4, h - 4, Color("a08a74"), 6)
	b.shade(8, 10, w - 10, h - 20, 0.3)
	for tier in 2: # upper then lower roof
		var ry := 4.0 + tier * 26
		var hw := 32.0 + tier * 13
		var top := 18.0 + tier * 8
		if tier == 1:
			b.r(cx - 27, ry - 7, 54, 9, red.darkened(0.15))
			for i in 6:
				b.win(cx - 24 + i * 8.6, ry - 6, 5, 6, GOLD.darkened(0.2), 1.0, 1)
		b.poly([Vector2(cx - top, ry), Vector2(cx + top, ry), Vector2(cx + hw * 0.8, ry + 12), Vector2(cx + hw + 1, ry + 14), Vector2(cx + hw + 1, ry + 18), Vector2(cx - hw - 1, ry + 18), Vector2(cx - hw - 1, ry + 14), Vector2(cx - hw * 0.8, ry + 12)] as Array[Vector2], BPaint.INK)
		b.poly([Vector2(cx - top + 1, ry + 1), Vector2(cx + top - 1, ry + 1), Vector2(cx + hw * 0.78, ry + 13), Vector2(cx + hw, ry + 15), Vector2(cx + hw, ry + 16), Vector2(cx - hw, ry + 16), Vector2(cx - hw, ry + 15), Vector2(cx - hw * 0.78, ry + 13)] as Array[Vector2], jade)
		for i in 13:
			var k := (i - 6) / 6.0
			b.line(Vector2(cx + k * (top - 1), ry + 1), Vector2(cx + k * hw * 0.9, ry + 15), 0.8, jade.darkened(0.3))
			b.line(Vector2(cx + k * (top - 1) - 1, ry + 1), Vector2(cx + k * hw * 0.9 - 1.5, ry + 15), 0.6, jade.lightened(0.25))
		b.r(cx - top, ry, top * 2, 2, GOLD)
		b.r(cx - hw, ry + 16, hw * 2, 1.5, GOLD)
		for s in [-1.0, 1.0]:
			b.line(Vector2(cx + s * hw * 0.92, ry + 14.5), Vector2(cx + s * (hw - 0.5), ry + 9), 2, GOLD)
	# gold dragon curling along the ridge
	for i in 16:
		b.ell(cx - 15 + i * 2, 4.5 + sin(i * 0.9) * 1.8, 1.7, 1.6, GOLD.lightened(0.15 if i % 2 == 0 else 0.0))
	b.ell(cx + 17, 4, 3, 2.6, GOLD.lightened(0.25))
	b.r(cx + 17.5, 3, 1, 1, RED)
	var y := 47.0
	var bot := h - 9
	b.r(5, y, w - 10, bot - y, red)
	b.wall_finish(5, y, w - 10, bot - y)
	for sx in [11.0, w - 31.0]: # lattice windows
		b.win(sx, bot - 19, 20, 13, GOLD.darkened(0.15), 1.0, 4, Color("6a3a24"))
		b.r(sx, bot - 13, 20, 0.5, GOLD.darkened(0.15))
		b.r(sx, bot - 16, 20, 0.5, GOLD.darkened(0.15))
	b.ell(cx, bot - 9, 9.5, 9.5, GOLD) # moon gate
	b.ell(cx, bot - 9, 8, 8, Color("4a1a18"))
	b.r(cx - 9, bot - 1, 18, 1, GOLD)
	b.l(cx - 6, bot - 12, 12, 11, Color(1, 0.75, 0.4, 0.75))
	b.r(cx - 5, bot - 12, 10, 12, Color("7a2018"))
	b.r(cx - 0.25, bot - 12, 0.5, 12, GOLD)
	for px in [6.0, 34.0, w - 38.0, w - 10.0]:
		b.r(px, y, 4, bot - y, Color("8a1a18"))
		b.r(px, y, 1, bot - y, Color("e05a48"))
		b.r(px - 0.5, bot - 2, 5, 2, GOLD)
	b.board(13, y + 1, w - 26, 13, Color("2a1210"), GOLD, Color("ffdc78"))
	for lx in [9.0, 36.0, w - 36.0, w - 9.0]: # paper lanterns
		b.r(lx - 0.25, y + 3, 0.5, 12, BPaint.INK)
		b.ell(lx, y + 17, 3.4, 3.8, Color("e8402c"))
		b.ell(lx, y + 17, 3.4, 3.8, Color("ff7a4a"), true)
		b.r(lx - 1.5, y + 13, 3, 1, GOLD)
		b.r(lx - 1.5, y + 20.5, 3, 1, GOLD)
		b.glows.append({"p": Vector2(lx, y + 17), "r": 15.0, "c": Color("ff6a3a")})
	for s in [-1.0, 1.0]: # guardian lions
		b.r(cx + s * 16 - 3, bot + 3, 6, 3, Color("8a8478"))
		b.ell(cx + s * 16, bot + 1, 2.8, 3, Color("cfc6b0"))
		b.ell(cx + s * 16, bot - 2, 2.2, 2, Color("e2dac6"))


## Subway stations: a glass and iron pavilion over the stairs, with each line's own colour.
static func _subway(b: BPaint, pid: String) -> void:
	var w := b.w
	var h := b.h
	var line_c: Color = Color.from_hsv(fposmod(absi(hash(pid)) % 100 / 100.0, 1.0), 0.65, 0.62)
	var iron := Color("24503f")
	var cx := w / 2
	b.pavers(2, 2, w - 4, h - 4, Color("b0a48a"), 6)
	b.shade(10, 12, w - 14, h - 34, 0.28)
	b.r(6, 6, w - 12, 40, BPaint.INK) # arched glass roof
	for i in 13:
		var k := i / 12.0
		b.r(7, 7 + i * 2.9, w - 14, 3, Color("7fb0b0").lightened(0.35 * maxf(0.0, 1.0 - absf(k - 0.3) * 2.2)).darkened(0.35 * maxf(0.0, k - 0.45)))
	b.l(7, 7, w - 14, 38, Color(1, 0.88, 0.6, 0.24))
	for i in 8:
		b.r(7 + i * (w - 16) / 7.0, 7, 1.5, 38, iron)
	for i in 3:
		b.r(7, 7 + i * 18, w - 14, 1.5, iron)
	# roundel
	b.ell(cx, 25, 13.5, 13.5, BPaint.INK)
	b.ell(cx, 25, 12.5, 12.5, CREAM)
	b.ell(cx, 25, 10.5, 10.5, line_c)
	b.ell(cx, 25, 12.5, 12.5, CREAM, true)
	b.ell(cx, 25, 10.5, 10.5, line_c.lightened(0.25), true)
	for lay: bool in [false, true]:
		for s in [-1.0, 1.0]:
			b.line(Vector2(cx + s * 5, 31), Vector2(cx + s * 5, 19), 2.4, Color.WHITE, lay)
			b.line(Vector2(cx + s * 5, 19.5), Vector2(cx, 26.5), 2.2, Color.WHITE, lay)
	b.glows.append({"p": Vector2(cx, 25), "r": 30.0, "c": line_c.lightened(0.3)})
	var y := 45.0
	var bot := h - 12
	b.r(6, y, w - 12, bot - y, Color("e4dcc4")) # white tiled front
	b.pavers(6, y + 16, w - 12, bot - y - 16, Color("e8e2d0"), 3)
	b.r(6, y + 17, w - 12, 2, line_c)
	b.wall_finish(6, y, w - 12, bot - y)
	b.r(cx - 19, y + 20, 38, bot - y - 20, Color("2a2622")) # stairs going down
	for i in 5:
		b.r(cx - 17, y + 21 + i * 2.6, 34, 2.4, Color("8a8070").darkened(0.6 - i * 0.12))
	b.l(cx - 17, y + 21, 34, 13, Color(1, 0.84, 0.5, 0.7))
	b.r(cx - 0.5, y + 20, 1, bot - y - 20, GOLD)
	for sx in [cx - 20, cx + 18]:
		b.r(sx, y + 18, 2, bot - y - 16, iron)
		b.both(sx - 1, y + 15.5, 4, 4, Color("d8f0c8"))
	for sx in [10.0, w - 22.0]: # map and advert
		b.r(sx, y + 21, 12, 11, iron)
		b.both(sx + 1, y + 22, 10, 9, Color("f4f0dc"))
		b.r(sx + 2, y + 25, 8, 0.7, line_c)
		b.r(sx + 5, y + 23, 0.7, 7, RED)
	b.board(9, y - 1, w - 18, 15, line_c.darkened(0.35), CREAM, Color.WHITE)
	b.r(9, h - 9, 8, 5, RED) # newspaper box
	b.r(9, h - 9, 8, 1, RED.lightened(0.3))
	b.r(10.5, h - 7.5, 5, 2.5, Color("e8e2d0"))
	b.planter(w - 24, h - 9, 14, Color("f0c050"))


## Cedar Flats bus stop: a shelter, benches, a bus pulled in.
static func _bus(b: BPaint) -> void:
	var w := b.w
	var h := b.h
	b.r(2, 2, w - 4, h - 4, Color("a08a5c"))
	b.speck(2, 2, w - 4, h - 4, Color("8a744a"), 0.05)
	b.r(6, 58, w - 12, 30, Color("5a5148")) # bus bay
	b.speck(6, 58, w - 12, 30, Color("6a6158"), 0.03)
	b.r(6, 57, w - 12, 1.5, GOLD)
	b.shade(13, 14, w - 22, 36, 0.3)
	b.r(9, 8, w - 18, 27, BPaint.INK)
	b.ribs(10, 9, w - 20, 25, Color("3f8a5c"), 5)
	b.r(10, 9, w - 20, 1, Color("8ac8a0"))
	b.r(11, 35, w - 22, 17, Color("6a5a44"))
	b.r(13, 36, w - 26, 13, Color("9fc4c4"))
	b.l(13, 36, w - 26, 13, Color(1, 0.86, 0.55, 0.7))
	for i in 5:
		b.r(11 + i * (w - 24) / 4.0, 35, 2, 17, Color("2f5a44"))
	b.r(18, 45, w - 36, 2, WOOD.lightened(0.2))
	b.r(18, 47, w - 36, 1, WOOD.darkened(0.3))
	b.board(13, 13, w - 26, 16, Color("22503a"), CREAM, Color.WHITE)
	b.shade(16, 66, 66, 20, 0.35)
	b.r(13, 63, 68, 19, BPaint.INK) # the bus
	b.r(14, 64, 66, 17, Color("e8dcc0"))
	b.r(14, 71, 66, 3, Color("3f8a5c"))
	b.r(17, 66, 60, 4, Color("2c3a48"))
	b.l(17, 66, 60, 4, Color(1, 0.86, 0.55, 0.8))
	b.r(77, 65, 3, 14, Color("2c3a48"))
	for i in 6:
		b.r(24 + i * 9, 66, 1, 4, Color("e8dcc0"))
	b.both(79, 65, 1, 2, BPaint.WARM)
	b.both(79, 78, 1, 2, BPaint.WARM)
	b.bush(8, 52, 4, Color("6a7a34"))
