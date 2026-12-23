class_name BizArt
extends RefCounted
## Art for shops, businesses and fronts. InteriorStyle.prop / _wall_prop call draw() / wall() first;
## return false for anything not handled here. Counters ("register") and shelves look different in
## every room (STYLE below, keyed by the room id in Game.location); the other kinds are new props.
const TS := 48.0
const SH := Color(0, 0, 0, 0.22)

## room id -> [body, top, glyphs on the counter, front: wood|glass|cage|steel|cloth]
const STYLE := {
	"deli": ["a07858", "e8dcc0", ["cheese", "salami", "scale", "jar"], "glass"],
	"tailor": ["4a3426", "b89a6a", ["spool", "tape", "cloth", "spool"], "wood"],
	"tattoo": ["1c1c24", "3a3a46", ["ink", "ink", "flash", "ink"], "glass"],
	"arms": ["3a3e3a", "6a6e66", ["pistol", "ammo", "pistol", "ammo"], "cage"],
	"armory": ["4a5a3a", "8a8e6a", ["ammo", "ammo", "radio", "ammo"], "steel"],
	"pawn": ["5a4a3a", "9a8a6a", ["watch", "ring", "phone", "watch"], "cage"],
	"blackmarket": ["2a2a2e", "5a5a60", ["cash", "bottle", "cash", "phone"], "wood"],
	"furniture": ["6a4a38", "d8c8a8", ["lamp", "book", "phone"], "wood"],
	"barber": ["3a5a6a", "e8e8ea", ["comb", "bottle", "cash", "comb"], "wood"],
	"cardshop": ["4a2a6a", "d8d0e8", ["card", "card", "dice", "card"], "glass"],
	"showroom": ["8a8e94", "f0f0f4", ["key", "phone", "key"], "steel"],
	"showcase": ["1c1c20", "c8c8d0", ["key", "trophy", "key"], "steel"],
	"realty": ["3a5a3a", "e0d8c0", ["key", "book", "phone", "lamp"], "wood"],
	"yacht_club": ["1d2f5a", "d8cfae", ["glass", "bottle", "globe"], "wood"],
	"gallery": ["e8e4dc", "ffffff", ["book", "glass", "lamp"], "plain"],
	"alfredos": ["5a2a22", "e8dcc0", ["book", "candle", "bottle"], "wood"],
	"velvet_room": ["3a1a3e", "6a2a5a", ["glass", "bottle", "candle", "glass"], "cloth"],
	"travel_agency": ["3a6a7a", "e8e4d8", ["globe", "book", "phone", "plane"], "wood"],
	"bodyguards": ["3a3a44", "8a8a94", ["radio", "phone", "badge"], "steel"],
	"charity_office": ["7a5a3a", "d8c8a0", ["book", "coin", "candle"], "wood"],
	"events_office": ["7a3a2a", "e8d8b8", ["cake", "book", "glass", "candle"], "wood"],
	"haberdasher": ["2a2a30", "9a7a4a", ["hat", "tie", "hat", "tie"], "wood"],
	"ocampo_store": ["5a8a5a", "e8e0c0", ["cash", "fruit", "scale"], "wood"],
	"police_station": ["4a5a6a", "b8b8c0", ["badge", "phone", "book"], "steel"],
	"diner": ["a8322a", "e8e4dc", ["pizza", "cash", "glass", "cake"], "glass"],
	"front_carwash": ["3a5a8a", "c8d8e8", ["cash", "bottle", "key"], "wood"],
	"front_vending": ["4a4a4e", "8a8a90", ["coin", "coin", "key"], "steel"],
	"front_laundromat": ["7a9aa8", "e8f0f4", ["bottle", "cash", "spool"], "plain"],
	"front_pizzeria": ["a8322a", "e8dcc0", ["pizza", "cash", "bottle", "pizza"], "glass"],
	"front_funeral": ["2a1a2a", "6a5a6a", ["candle", "book", "flower"], "wood"],
	"front_freight": ["5a4a3a", "9a8a6a", ["book", "phone", "radio"], "steel"],
}

const WALL_KINDS := ["bottles", "wanted", "ticker", "seal", "pinboard", "tapestry", "guns", "salami", "mirror", "flash", "menu", "map", "painting", "keys", "hats", "guitars", "bolts", "tvs", "pizza_sign", "pegboard", "wine", "brochures", "flag", "cards", "lockers_w"]


## Kinds whose art moves (glints, flames, steam...) are redrawn every frame; the rest are painted once
## into the room's cached layer (see InteriorView.draw_static).
const LIVE := ["stage", "speaker", "jukebox", "shrine", "slots", "fountain", "meat_rack", "flames", "water_tower", "ac_unit", "stove",
	"deli_case", "jewel_case", "gun_case", "card_case", "sewing", "hifi", "showcar", "washer", "dryer", "pizza_oven", "wash_tunnel", "trading_desk", "roulette", "host_stand",
	"dining", "lamp_floor", "fridge_case", "vend_row", "tvs"]


static func is_live(kind: String, room: String) -> bool:
	if kind in LIVE:
		return true
	if kind == "register" or kind == "counter":
		return STYLE.has(room) and (STYLE[room][2].has("candle") or STYLE[room][2].has("coffee"))
	return false


static func _rect(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color) -> void:
	ci.draw_rect(Rect2(x, y, w, h), c)


## Draws a business prop. Returns false when `kind` is not one of ours.
static func draw(ci: CanvasItem, kind: String, r: Rect2i, t: float) -> bool:
	var R := Rect2(Vector2(r.position) * TS, Vector2(r.size) * TS)
	var room := str(Game.location)
	if kind == "register" or kind == "counter":
		if STYLE.has(room):
			_counter(ci, R, STYLE[room], t, kind == "counter")
			return true
		return false
	if kind == "booth" and room == "barber":
		_chair(ci, R, "c8ccd2", "a8322a")
		return true
	if kind == "shelf" and STYLE.has(room):
		_shelf(ci, R, room, t)
		return true
	match kind:
		"deli_case": _case(ci, R, "e8dcc0", ["f0b0a0", "f4e08a", "c8503a", "e8d0a0"], t)
		"jewel_case": _case(ci, R, "2a2a30", ["e9c46a", "c8d8e8", "d85a7a", "e9c46a"], t)
		"gun_case": _case(ci, R, "3a3a3e", ["8a8e94", "6a6e74", "8a8e94", "4a4e54"], t)
		"card_case": _case(ci, R, "4a2a6a", ["e76f51", "f4ead5", "2a9d8f", "e9c46a"], t)
		"mannequin": _mannequin(ci, R)
		"cloth_rail": _rail(ci, R)
		"sewing": _sewing(ci, R, t)
		"cutting_table": _cutting(ci, R)
		"tattoo_chair": _chair(ci, R, "2a2a30", "8a2a2a")
		"barber_chair": _chair(ci, R, "c8ccd2", "a8322a")
		"mirror_stand": _mirror(ci, R)
		"gun_rack": _gunrack(ci, R)
		"ammo_stack": _ammo(ci, R)
		"cage_wall": _cage(ci, R)
		"guitar_rack": _guitars(ci, R)
		"wine_rack": _wine(ci, R)
		"dining": _dining(ci, R, t)
		"host_stand": _host(ci, R, t)
		"pedestal": _pedestal(ci, R)
		"easel": _easel(ci, R)
		"globe": _globe(ci, R)
		"brochures": _brochures(ci, R)
		"sofa_set": _sofa(ci, R)
		"lamp_floor": _lamp(ci, R, t)
		"hifi": _hifi(ci, R, t)
		"showcar": _showcar(ci, R, t)
		"washer": _washer(ci, R, t, true)
		"dryer": _washer(ci, R, t, false)
		"fold_table": _fold(ci, R)
		"pizza_oven": _oven(ci, R, t)
		"dough_table": _dough(ci, R)
		"wash_tunnel": _tunnel(ci, R, t)
		"hose_reel": _hose(ci, R)
		"casket_display": _casket(ci, R)
		"urns": _urns(ci, R)
		"flowers": _flowers(ci, R)
		"pallet": _pallet(ci, R)
		"vend_row": _vend(ci, R, t)
		"produce": _produce(ci, R)
		"fridge_case": _fridgecase(ci, R, t)
		"desk_office": _office(ci, R)
		"model_house": _model(ci, R)
		"gym_mat": _mat(ci, R)
		"cake_table": _cake(ci, R)
		"cash_cage": _cage(ci, R)
		"judge_bench": _bench(ci, R)
		"jury_box": _jury(ci, R)
		"witness_box": _witness(ci, R)
		"trading_desk": _trading(ci, R, t)
		"rope_line": _rope(ci, R)
		"stool_row": _stools(ci, R)
		"roulette": _roulette(ci, R, t)
		"stash_table": _stash(ci, R)
		"bunk": _bunk(ci, R)
		"interrogation": _interrog(ci, R)
		_:
			return false
	return true


# ---------- shared bits ----------
static func _shadow(ci: CanvasItem, R: Rect2, inset := 4.0) -> void:
	ci.draw_rect(Rect2(R.position.x + inset + 4, R.end.y - 10, R.size.x - inset, 9), SH)


## A solid box (top face + front face). Returns the top face rect.
static func _box(ci: CanvasItem, R: Rect2, c: Color, h: float) -> Rect2:
	var top := Rect2(R.position + Vector2(3, 2), R.size - Vector2(6, 2 + h))
	Pal.box(ci, top, c, h)
	return top


static func _glyph(ci: CanvasItem, g: String, p: Vector2, t: float) -> void:
	match g:
		"cheese":
			ci.draw_rect(Rect2(p.x, p.y + 4, 14, 8), Color("f2cf5a"))
			ci.draw_rect(Rect2(p.x + 3, p.y + 7, 3, 3), Color("c8a030"))
		"salami":
			ci.draw_rect(Rect2(p.x, p.y + 6, 18, 6), Color("a8322a"))
			ci.draw_rect(Rect2(p.x + 3, p.y + 7, 2, 2), Color("f0d0c0"))
			ci.draw_rect(Rect2(p.x + 10, p.y + 8, 2, 2), Color("f0d0c0"))
		"scale":
			ci.draw_rect(Rect2(p.x, p.y + 8, 14, 5), Color("8a8e94"))
			ci.draw_rect(Rect2(p.x + 3, p.y + 3, 8, 5), Color("c8ccd2"))
		"jar", "bottle":
			var c := Color("6aa86a") if g == "bottle" else Color("c8e0e8")
			ci.draw_rect(Rect2(p.x + 2, p.y, 8, 13), c)
			ci.draw_rect(Rect2(p.x + 4, p.y - 3, 4, 4), Color("3a3a3a"))
		"spool":
			ci.draw_rect(Rect2(p.x + 2, p.y + 3, 10, 9), [Color("c1432a"), Color("2a6a8a"), Color("e9c46a")][int(p.x) % 3])
			ci.draw_rect(Rect2(p.x + 1, p.y + 2, 12, 2), Color("d8d0b0"))
		"tape":
			ci.draw_rect(Rect2(p.x, p.y + 6, 18, 4), Color("e9c46a"))
			ci.draw_rect(Rect2(p.x + 5, p.y + 6, 1, 4), Color("3a2a1a"))
		"cloth":
			ci.draw_rect(Rect2(p.x, p.y + 2, 16, 11), Color("4a6a8a"))
			ci.draw_rect(Rect2(p.x, p.y + 2, 16, 3), Color("6a8aaa"))
		"ink":
			ci.draw_rect(Rect2(p.x + 2, p.y + 4, 6, 9), [Color("1a1a1a"), Color("c1432a"), Color("2a6aa0")][int(p.x) % 3])
			ci.draw_rect(Rect2(p.x + 3, p.y + 2, 4, 3), Color("f4ead5"))
		"flash":
			ci.draw_rect(Rect2(p.x, p.y + 2, 16, 11), Color("f4ead5"))
			ci.draw_rect(Rect2(p.x + 3, p.y + 5, 4, 5), Color("c1432a"))
			ci.draw_rect(Rect2(p.x + 9, p.y + 5, 4, 5), Color("2a6a8a"))
		"pistol":
			ci.draw_rect(Rect2(p.x, p.y + 5, 14, 4), Color("2a2a2e"))
			ci.draw_rect(Rect2(p.x + 8, p.y + 8, 4, 6), Color("2a2a2e"))
		"ammo":
			ci.draw_rect(Rect2(p.x, p.y + 4, 14, 9), Color("c8a030"))
			ci.draw_rect(Rect2(p.x + 2, p.y + 6, 10, 3), Color("3a3a2a"))
		"radio":
			ci.draw_rect(Rect2(p.x, p.y + 3, 14, 10), Color("3a4a3a"))
			ci.draw_rect(Rect2(p.x + 10, p.y - 4, 2, 8), Color("2a2a2a"))
			ci.draw_circle(p + Vector2(5, 8), 3, Color("c8ccd2"))
		"watch", "ring", "coin":
			ci.draw_circle(p + Vector2(7, 8), 5, Color("e9c46a"))
			ci.draw_circle(p + Vector2(7, 8), 2.5, Color("3a2a10") if g != "coin" else Color("c8a030"))
		"phone":
			ci.draw_rect(Rect2(p.x + 2, p.y + 2, 8, 12), Color("2a2a30"))
			ci.draw_rect(Rect2(p.x + 3, p.y + 4, 6, 7), Color("70a0c0"))
		"cash":
			ci.draw_rect(Rect2(p.x, p.y + 5, 15, 8), Color("5a8a4a"))
			ci.draw_rect(Rect2(p.x + 5, p.y + 6, 5, 6), Color("8ab87a"))
		"lamp":
			ci.draw_rect(Rect2(p.x + 6, p.y + 6, 3, 7), Color("3a2a1a"))
			ci.draw_rect(Rect2(p.x + 1, p.y, 13, 7), Color("ffe0a0"))
		"book":
			ci.draw_rect(Rect2(p.x, p.y + 4, 16, 9), Color("8a2a2a"))
			ci.draw_rect(Rect2(p.x + 1, p.y + 5, 14, 2), Color("f4ead5"))
		"comb":
			ci.draw_rect(Rect2(p.x, p.y + 8, 16, 4), Color("1c1c20"))
			for i in 5:
				ci.draw_rect(Rect2(p.x + i * 3, p.y + 10, 1, 3), Color("1c1c20"))
		"card":
			ci.draw_rect(Rect2(p.x, p.y + 3, 9, 12), Color("f4ead5"))
			ci.draw_rect(Rect2(p.x + 5, p.y + 1, 9, 12), Color("e76f51"))
		"dice":
			ci.draw_rect(Rect2(p.x + 2, p.y + 6, 8, 8), Color("f4ead5"))
			ci.draw_rect(Rect2(p.x + 4, p.y + 8, 2, 2), Color("1c1c20"))
			ci.draw_rect(Rect2(p.x + 8, p.y + 11, 2, 2), Color("1c1c20"))
		"key":
			ci.draw_circle(p + Vector2(4, 9), 3.5, Color("c8ccd2"))
			ci.draw_rect(Rect2(p.x + 6, p.y + 8, 9, 2), Color("c8ccd2"))
		"trophy":
			ci.draw_rect(Rect2(p.x + 3, p.y + 2, 9, 7), Color("e9c46a"))
			ci.draw_rect(Rect2(p.x + 6, p.y + 9, 3, 4), Color("e9c46a"))
		"glass":
			ci.draw_rect(Rect2(p.x + 3, p.y + 2, 8, 6), Color("d8e8f0", 0.8))
			ci.draw_rect(Rect2(p.x + 6, p.y + 8, 2, 5), Color("d8e8f0", 0.8))
		"globe":
			ci.draw_circle(p + Vector2(7, 7), 6, Color("3a7aa8"))
			ci.draw_circle(p + Vector2(5, 6), 2.5, Color("5a9a5a"))
		"plane":
			ci.draw_rect(Rect2(p.x + 2, p.y + 6, 12, 3), Color("e8e8ea"))
			ci.draw_rect(Rect2(p.x + 6, p.y + 2, 3, 11), Color("c8c8ce"))
		"badge":
			ci.draw_rect(Rect2(p.x + 3, p.y + 3, 9, 10), Color("d4a24c"))
			ci.draw_rect(Rect2(p.x + 6, p.y + 6, 3, 4), Color("2a4a8a"))
		"candle":
			ci.draw_rect(Rect2(p.x + 5, p.y + 6, 4, 8), Color("f4ead5"))
			ci.draw_circle(p + Vector2(7, 4 + sin(t * 9.0 + p.x) * 0.6), 2.5, Color("ffd070"))
		"cake":
			ci.draw_rect(Rect2(p.x, p.y + 7, 15, 7), Color("f4ead5"))
			ci.draw_rect(Rect2(p.x, p.y + 4, 15, 4), Color("e86a9a"))
			ci.draw_circle(p + Vector2(7, 3), 2, Color("ffd070"))
		"hat":
			ci.draw_rect(Rect2(p.x - 1, p.y + 9, 17, 3), Color("2a2a30"))
			ci.draw_rect(Rect2(p.x + 3, p.y + 3, 9, 7), Color("3a3a42"))
			ci.draw_rect(Rect2(p.x + 3, p.y + 7, 9, 2), Color("a8322a"))
		"tie":
			ci.draw_rect(Rect2(p.x + 4, p.y + 2, 6, 3), Color("a8322a"))
			ci.draw_rect(Rect2(p.x + 5, p.y + 5, 4, 8), Color("c1432a"))
		"fruit":
			ci.draw_circle(p + Vector2(4, 9), 4, Color("c1432a"))
			ci.draw_circle(p + Vector2(11, 9), 4, Color("e9a030"))
		"pizza":
			ci.draw_circle(p + Vector2(8, 9), 7, Color("e8c070"))
			ci.draw_circle(p + Vector2(8, 9), 5.5, Color("c8503a"))
			ci.draw_rect(Rect2(p.x + 5, p.y + 7, 2, 2), Color("f4ead5"))
		"flower":
			ci.draw_circle(p + Vector2(5, 7), 3.5, Color("e86a9a"))
			ci.draw_circle(p + Vector2(11, 9), 3.5, Color("f4ead5"))


## Counter / reception desk, a different look in every room.
static func _counter(ci: CanvasItem, R: Rect2, st: Array, t: float, plain: bool) -> void:
	var body := Color(st[0])
	var topc := Color(st[1])
	var front: String = st[3]
	var h := 16.0
	_shadow(ci, R)
	var top := Rect2(R.position + Vector2(2, 6), R.size - Vector2(4, 6 + h))
	ci.draw_rect(Rect2(top.position + Vector2(0, h), top.size), Pal.side(body))
	ci.draw_rect(top, body)
	ci.draw_rect(Rect2(top.position + Vector2(3, 3), top.size - Vector2(6, 6)), topc)
	ci.draw_rect(Rect2(top.position + Vector2(3, 3), Vector2(top.size.x - 6, 2)), Color(1, 1, 1, 0.25))
	var gl: Array = st[2]
	var gx := top.position.x + 10.0
	var i := 0
	while gx < top.end.x - 22.0:
		_glyph(ci, gl[i % gl.size()], Vector2(gx, top.position.y + 3 + (top.size.y - 24) * 0.5), t)
		gx += 30.0 + (i % 3) * 6.0
		i += 1
	var fy := top.end.y
	match front:
		"glass":
			ci.draw_rect(Rect2(top.position.x + 2, fy, top.size.x - 4, h - 2), Color("9ac0d0", 0.55))
			for k in int(top.size.x / 40.0):
				ci.draw_rect(Rect2(top.position.x + 8 + k * 40, fy + 2, 1, h - 6), Color(1, 1, 1, 0.5))
			ci.draw_rect(Rect2(top.position.x + 2, fy, top.size.x - 4, 2), Color("ffffff", 0.4))
		"cage":
			for k in range(int(top.position.x) + 4, int(top.end.x) - 3, 7):
				ci.draw_rect(Rect2(k, fy - 14, 2, h + 12), Color("1c1c20"))
			ci.draw_rect(Rect2(top.position.x, fy - 14, top.size.x, 3), Color("2a2a2e"))
		"steel":
			for k in range(int(top.position.x) + 10, int(top.end.x) - 6, 24):
				ci.draw_rect(Rect2(k, fy + 2, 2, h - 4), body.lightened(0.25))
		"cloth":
			ci.draw_rect(Rect2(top.position.x, fy, top.size.x, h), Color("7a1c34"))
			for k in range(int(top.position.x) + 6, int(top.end.x) - 4, 10):
				ci.draw_rect(Rect2(k, fy, 2, h), Color("5a1224"))
		"plain":
			ci.draw_rect(Rect2(top.position.x, fy, top.size.x, 2), Color("c8c4b8"))
		_:
			for k in range(int(top.position.x) + 8, int(top.end.x) - 10, 28):
				ci.draw_rect(Rect2(k, fy + 3, 20, h - 7), body.lightened(0.1))
				ci.draw_rect(Rect2(k + 8, fy + 6, 4, 2), Color("e9c46a"))


## Stocked shelving: contents depend on the room.
static func _shelf(ci: CanvasItem, R: Rect2, room: String, t: float) -> void:
	var wide := R.size.x >= R.size.y
	var h := 26.0
	_shadow(ci, R)
	var body := Color("5a3a22")
	var top := Rect2(R.position + Vector2(3, 2), R.size - Vector2(6, 2 + h))
	Pal.box(ci, top, body, h)
	var goods: Array = {
		"deli": ["f2cf5a", "a8322a", "c8e0e8", "e8dcc0"], "tailor": ["4a6a8a", "a8322a", "6a8a4a", "e9d8a8"],
		"tattoo": ["1a1a1a", "c1432a", "2a6aa0", "e9c46a"], "arms": ["3a4a3a", "5a5e66", "8a6a3a", "2a2a2e"],
		"armory": ["4a5a3a", "6a7a4a", "8a8e6a", "3a3a2a"], "pawn": ["e9c46a", "8a5a30", "5a6a8a", "a8a8b0"],
		"blackmarket": ["2a2a2e", "6aa86a", "c8a030", "8a2a2a"], "furniture": ["8a5a30", "d8c8a8", "6a4a38", "c8a060"],
		"barber": ["6aa8c0", "e8e8ea", "a8322a", "c8a060"], "cardshop": ["e76f51", "2a9d8f", "e9c46a", "6a4a9a"],
		"realty": ["e0d8c0", "6a8a6a", "a8a8b0", "c8b890"], "yacht_club": ["e8e8ea", "2a4a8a", "c8a060", "a8322a"],
		"gallery": ["d8d4c8", "a8a4a0", "c8c4b8", "e8e4dc"], "alfredos": ["6a1f2e", "e8dcc0", "6aa86a", "c8a030"],
		"velvet_room": ["6a2a5a", "c8a030", "3a1a3e", "a8322a"], "travel_agency": ["3a7aa8", "e8c070", "5a9a5a", "e8e8ea"],
		"bodyguards": ["2a2a30", "5a5a64", "8a8a94", "1c1c20"], "charity_office": ["8a6a4a", "e8d8b8", "c8a060", "6a4a2a"],
		"events_office": ["e8d8b8", "e86a9a", "e9c46a", "6a8aa8"], "haberdasher": ["2a2a30", "3a3a42", "9a7a4a", "a8322a"],
		"ocampo_store": ["c1432a", "e9a030", "5a9a4a", "e8e0c0"],
	}.get(room, ["8a5a30", "c8a060", "6a4a38", "a8a8b0"])
	var rows := 2 if wide else 3
	if wide:
		for rr in rows:
			var y := top.position.y + 3 + rr * (top.size.y / rows)
			ci.draw_rect(Rect2(top.position.x + 2, y + top.size.y / rows - 4, top.size.x - 4, 2), body.darkened(0.4))
			var x := top.position.x + 5
			var k := 0
			while x < top.end.x - 14:
				var c := Color(goods[(k + rr) % 4])
				ci.draw_rect(Rect2(x, y + 2, 9, top.size.y / rows - 7), c)
				ci.draw_rect(Rect2(x, y + 2, 9, 2), c.lightened(0.25))
				x += 11 + (k % 3) * 2
				k += 1
	else:
		for rr in int(top.size.y / 28.0):
			var y := top.position.y + 4 + rr * 28.0
			ci.draw_rect(Rect2(top.position.x + 2, y + 22, top.size.x - 4, 2), body.darkened(0.4))
			var k := 0
			var x := top.position.x + 4
			while x < top.end.x - 8:
				var c := Color(goods[(k + rr) % 4])
				ci.draw_rect(Rect2(x, y + 4, 8, 18), c)
				ci.draw_rect(Rect2(x, y + 4, 8, 2), c.lightened(0.25))
				x += 10
				k += 1


# ---------- display cases ----------
static func _case(ci: CanvasItem, R: Rect2, trim: String, goods: Array, t: float) -> void:
	_shadow(ci, R)
	var h := 18.0
	var top := Rect2(R.position + Vector2(3, 4), R.size - Vector2(6, 4 + h))
	Pal.box(ci, top, Color(trim).darkened(0.1), h)
	ci.draw_rect(Rect2(top.position + Vector2(3, 3), top.size - Vector2(6, 6)), Color("a8d0e0", 0.75))
	var x := top.position.x + 8
	var k := 0
	while x < top.end.x - 14:
		ci.draw_rect(Rect2(x, top.position.y + 7, 10, top.size.y - 16), Color(goods[k % goods.size()]))
		ci.draw_rect(Rect2(x, top.position.y + 7, 10, 2), Color(1, 1, 1, 0.35))
		x += 15
		k += 1
	ci.draw_rect(Rect2(top.position.x + 3, top.position.y + 3, top.size.x - 6, 3), Color(1, 1, 1, 0.45))
	var gl := 0.35 + 0.25 * sin(t * 3.0 + R.position.x)
	ci.draw_rect(Rect2(top.position.x + 6 + fmod(t * 20.0, maxf(top.size.x - 20.0, 4.0)), top.position.y + 4, 3, top.size.y - 10), Color(1, 1, 1, gl * 0.4))
	ci.draw_rect(Rect2(top.position.x, top.end.y, top.size.x, h - 2), Color("9ac0d0", 0.5))


static func _mannequin(ci: CanvasItem, R: Rect2) -> void:
	var cx := R.get_center().x
	var by := R.end.y
	ci.draw_rect(Rect2(cx - 14, by - 7, 30, 5), SH)
	ci.draw_rect(Rect2(cx - 11, by - 12, 22, 5), Color("3a2a1a"))
	ci.draw_rect(Rect2(cx - 2, by - 40, 4, 30), Color("3a2a1a"))
	var suit := Color("2a3a5a") if int(R.position.x / TS) % 2 == 0 else Color("6a2a3a")
	ci.draw_rect(Rect2(cx - 13, by - 62, 26, 28), suit.darkened(0.3))
	ci.draw_rect(Rect2(cx - 13, by - 64, 26, 28), suit)
	ci.draw_rect(Rect2(cx - 3, by - 64, 6, 16), Color("f4ead5"))
	ci.draw_rect(Rect2(cx - 2, by - 62, 4, 10), Color("a8322a"))
	ci.draw_rect(Rect2(cx - 5, by - 78, 10, 13), Color("d8c0a0"))


static func _rail(ci: CanvasItem, R: Rect2) -> void:
	var by := R.end.y
	ci.draw_rect(Rect2(R.position.x + 4, by - 8, R.size.x - 2, 5), SH)
	ci.draw_rect(Rect2(R.position.x + 4, by - 62, R.size.x - 8, 4), Color("b8b8c0"))
	ci.draw_rect(Rect2(R.position.x + 6, by - 62, 4, 54), Color("8a8e94"))
	ci.draw_rect(Rect2(R.end.x - 10, by - 62, 4, 54), Color("8a8e94"))
	var cols := [Color("2a3a5a"), Color("5a2a3a"), Color("3a4a3a"), Color("6a5a4a"), Color("2a2a30")]
	var n := int((R.size.x - 24) / 9.0)
	for i in n:
		var x := R.position.x + 14 + i * 9
		ci.draw_rect(Rect2(x, by - 58, 8, 40), cols[i % 5])
		ci.draw_rect(Rect2(x, by - 58, 2, 40), cols[i % 5].lightened(0.2))


static func _sewing(ci: CanvasItem, R: Rect2, t: float) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("4a3426"), 16)
	ci.draw_rect(Rect2(top.position + Vector2(6, 6), Vector2(top.size.x - 12, top.size.y - 12)), Color("2a2a30"))
	ci.draw_rect(Rect2(top.position.x + 12, top.position.y + 4, 8, top.size.y - 8), Color("c8ccd2"))
	var nd := sin(t * 14.0) * 2.0
	ci.draw_rect(Rect2(top.position.x + 15, top.position.y + 8 + nd, 2, 8), Color("e8e8ea"))
	ci.draw_rect(Rect2(top.position.x + top.size.x - 30, top.position.y + 8, 16, 10), Color("c1432a"))


static func _cutting(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("8a6a3a"), 12)
	ci.draw_rect(Rect2(top.position + Vector2(4, 4), top.size - Vector2(8, 8)), Color("4a6a8a"))
	ci.draw_rect(Rect2(top.position + Vector2(4, 4), Vector2(top.size.x - 8, 3)), Color("6a8aaa"))
	for i in int(top.size.x / 24.0):
		ci.draw_line(top.position + Vector2(10 + i * 24, 8), top.position + Vector2(10 + i * 24, top.size.y - 8), Color("e9d8a8", 0.7), 1)
	ci.draw_rect(Rect2(top.end.x - 34, top.position.y + 6, 24, 4), Color("c8ccd2"))


static func _chair(ci: CanvasItem, R: Rect2, base: String, seat: String) -> void:
	var c := R.get_center() + Vector2(0, 6)
	ci.draw_circle(c + Vector2(4, 12), 18, SH)
	ci.draw_rect(Rect2(c.x - 5, c.y + 4, 10, 14), Color(base))
	ci.draw_rect(Rect2(c.x - 15, c.y + 14, 30, 5), Color(base).darkened(0.3))
	ci.draw_rect(Rect2(c.x - 15, c.y - 12, 30, 22), Color(seat).darkened(0.3))
	ci.draw_rect(Rect2(c.x - 15, c.y - 16, 30, 20), Color(seat))
	ci.draw_rect(Rect2(c.x - 11, c.y - 36, 22, 22), Color(seat).lightened(0.1))
	ci.draw_rect(Rect2(c.x - 9, c.y - 42, 18, 8), Color(seat).lightened(0.25))
	ci.draw_rect(Rect2(c.x - 22, c.y - 14, 6, 14), Color(base))
	ci.draw_rect(Rect2(c.x + 16, c.y - 14, 6, 14), Color(base))


static func _mirror(ci: CanvasItem, R: Rect2) -> void:
	var by := R.end.y
	_shadow(ci, R)
	var top := _box(ci, R, Color("3a5a6a"), 10)
	var n := maxi(int(R.size.x / 56.0), 1)
	for i in n:
		var x := top.position.x + 6 + i * (top.size.x - 8) / n
		var w := (top.size.x - 8) / n - 8
		ci.draw_rect(Rect2(x, top.position.y - 52, w, 50), Color("4a3a2a"))
		ci.draw_rect(Rect2(x + 3, top.position.y - 49, w - 6, 44), Color("bfe0ec"))
		ci.draw_rect(Rect2(x + 6, top.position.y - 46, 4, 36), Color(1, 1, 1, 0.5))
	for i in n:
		var x2 := top.position.x + 12 + i * (top.size.x - 8) / n
		ci.draw_rect(Rect2(x2, top.position.y + 6, 12, 6), Color("1c1c20"))
		ci.draw_rect(Rect2(x2 + 16, top.position.y + 5, 5, 9), Color("6aa8c0"))
	var _by := by


static func _gunrack(ci: CanvasItem, R: Rect2) -> void:
	var by := R.end.y
	ci.draw_rect(Rect2(R.position.x + 3, by - 8, R.size.x - 4, 5), SH)
	ci.draw_rect(Rect2(R.position.x + 4, by - 66, R.size.x - 8, 60), Color("3a2a1a"))
	ci.draw_rect(Rect2(R.position.x + 7, by - 63, R.size.x - 14, 54), Color("1c1c20"))
	var n := maxi(int((R.size.x - 16) / 12.0), 1)
	for i in n:
		var x := R.position.x + 13 + i * 12
		ci.draw_rect(Rect2(x, by - 58, 4, 44), Color("2a2a2e"))
		ci.draw_rect(Rect2(x - 1, by - 28, 6, 14), Color("6a4a2a"))
		ci.draw_rect(Rect2(x, by - 58, 4, 3), Color("8a8e94"))
	ci.draw_rect(Rect2(R.position.x + 6, by - 44, R.size.x - 12, 3), Color("8a8e94"))
	ci.draw_rect(Rect2(R.position.x + 6, by - 20, R.size.x - 12, 3), Color("8a8e94"))


static func _ammo(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("4a5a3a"), 22)
	var cols := int(top.size.x / 22.0)
	var rows := int(top.size.y / 18.0)
	for yy in maxi(rows, 1):
		for xx in maxi(cols, 1):
			var o := top.position + Vector2(2 + xx * 22, 2 + yy * 18)
			ci.draw_rect(Rect2(o, Vector2(19, 14)), Color("6a7a4a") if (xx + yy) % 2 == 0 else Color("5a6a3a"))
			ci.draw_rect(Rect2(o.x + 4, o.y + 5, 11, 4), Color("e9c46a"))


static func _cage(ci: CanvasItem, R: Rect2) -> void:
	var by := R.end.y
	ci.draw_rect(Rect2(R.position.x + 3, by - 8, R.size.x - 4, 5), SH)
	ci.draw_rect(Rect2(R.position.x + 2, by - 64, R.size.x - 4, 4), Color("2a2a2e"))
	for x in range(int(R.position.x) + 4, int(R.end.x) - 2, 8):
		ci.draw_rect(Rect2(x, by - 62, 2, 56), Color("3a3a40"))
	for y in range(int(by) - 54, int(by) - 8, 14):
		ci.draw_rect(Rect2(R.position.x + 2, y, R.size.x - 4, 2), Color("3a3a40"))
	ci.draw_rect(Rect2(R.position.x + 2, by - 10, R.size.x - 4, 4), Color("2a2a2e"))


static func _guitars(ci: CanvasItem, R: Rect2) -> void:
	var by := R.end.y
	ci.draw_rect(Rect2(R.position.x + 3, by - 8, R.size.x - 4, 5), SH)
	ci.draw_rect(Rect2(R.position.x + 4, by - 66, R.size.x - 8, 60), Color("3a2a1a"))
	var cols := [Color("a8603a"), Color("1c1c20"), Color("c1432a"), Color("e9c46a")]
	var n := maxi(int((R.size.x - 8) / 16.0), 1)
	for i in n:
		var x := R.position.x + 12 + i * 16
		var c: Color = cols[i % 4]
		ci.draw_rect(Rect2(x - 2, by - 60, 4, 22), Color("5a3a1c"))
		ci.draw_circle(Vector2(x, by - 28), 9, c)
		ci.draw_circle(Vector2(x, by - 38), 6, c)
		ci.draw_circle(Vector2(x, by - 28), 3, Color("1c1c20"))


static func _wine(ci: CanvasItem, R: Rect2) -> void:
	var by := R.end.y
	ci.draw_rect(Rect2(R.position.x + 3, by - 8, R.size.x - 4, 5), SH)
	ci.draw_rect(Rect2(R.position.x + 3, by - 62, R.size.x - 6, 56), Color("4a2a1a"))
	var n := maxi(int((R.size.x - 10) / 12.0), 1)
	for rr in 4:
		for i in n:
			var c := Color("6a1f2e") if (i + rr) % 3 != 0 else Color("4a6a3a")
			ci.draw_circle(Vector2(R.position.x + 11 + i * 12, by - 52 + rr * 12), 4.5, c)
			ci.draw_circle(Vector2(R.position.x + 11 + i * 12, by - 52 + rr * 12), 1.8, Color("e9c46a"))


static func _dining(ci: CanvasItem, R: Rect2, t: float) -> void:
	var c := R.get_center() + Vector2(0, 4)
	var rad := minf(R.size.x, R.size.y) * 0.34
	for a in 4:
		var d := Vector2.from_angle(a * PI / 2.0 + 0.4) * (rad + 11)
		ci.draw_rect(Rect2(c + d - Vector2(7, 7), Vector2(14, 14)), Color("5a2a1a"))
		ci.draw_rect(Rect2(c + d - Vector2(7, 7), Vector2(14, 4)), Color("7a3a22"))
	ci.draw_circle(c + Vector2(4, 9), rad + 2, SH)
	ci.draw_circle(c + Vector2(0, 5), rad, Color("6a6a6a"))
	ci.draw_circle(c, rad, Color("f4ead5"))
	var chk := Color("c1432a") if int(R.position.x / TS) % 2 == 0 else Color("2a6a5a")
	for qy in 4:
		for qx in 4:
			if (qx + qy) % 2 == 0:
				var q := c + Vector2(qx - 2, qy - 2) * (rad * 0.5)
				if q.distance_to(c) < rad * 0.95:
					ci.draw_rect(Rect2(q, Vector2(rad * 0.5, rad * 0.5)), Color(chk, 0.55))
	ci.draw_rect(Rect2(c.x - 2, c.y - 4, 4, 7), Color("f4ead5"))
	ci.draw_circle(c + Vector2(0, -6 + sin(t * 9.0 + R.position.x) * 0.5), 2.5, Color("ffd070"))
	for a in 4:
		var d2 := Vector2.from_angle(a * PI / 2.0 + 0.4) * (rad * 0.62)
		ci.draw_circle(c + d2, 3.5, Color("ffffff"))


static func _host(ci: CanvasItem, R: Rect2, t: float) -> void:
	var by := R.end.y
	_shadow(ci, R)
	var top := _box(ci, R, Color("3a1a1a"), 28)
	ci.draw_rect(Rect2(top.position + Vector2(5, 4), Vector2(top.size.x - 10, 8)), Color("f4ead5"))
	ci.draw_rect(Rect2(top.position + Vector2(8, 6), Vector2(14, 3)), Color("1c1c20"))
	ci.draw_circle(Vector2(top.end.x - 12, top.position.y + 10 + sin(t * 9.0) * 0.4), 3, Color("ffd070"))
	ci.draw_rect(Rect2(top.position.x, top.end.y + 6, top.size.x, 10), Color("e9c46a", 0.55))
	var _by := by


static func _pedestal(ci: CanvasItem, R: Rect2) -> void:
	var cx := R.get_center().x
	var by := R.end.y
	ci.draw_rect(Rect2(cx - 16, by - 8, 34, 5), SH)
	ci.draw_rect(Rect2(cx - 14, by - 32, 28, 26), Color("c8c4b8").darkened(0.2))
	ci.draw_rect(Rect2(cx - 14, by - 36, 28, 8), Color("e8e4dc"))
	var v := int(R.position.x / TS + R.position.y / TS) % 3
	if v == 0:
		ci.draw_circle(Vector2(cx, by - 52), 11, Color("c8a060"))
		ci.draw_circle(Vector2(cx - 3, by - 55), 4, Color("e9c46a"))
	elif v == 1:
		ci.draw_rect(Rect2(cx - 5, by - 68, 10, 30), Color("5a6a8a"))
		ci.draw_rect(Rect2(cx - 10, by - 56, 20, 6), Color("5a6a8a"))
	else:
		ci.draw_rect(Rect2(cx - 10, by - 58, 20, 22), Color("a8322a"))
		ci.draw_circle(Vector2(cx, by - 60), 8, Color("e9c46a"))


static func _easel(ci: CanvasItem, R: Rect2) -> void:
	var cx := R.get_center().x
	var by := R.end.y
	ci.draw_rect(Rect2(cx - 16, by - 8, 34, 5), SH)
	ci.draw_rect(Rect2(cx - 16, by - 10, 4, 6), Color("4a3a2a"))
	ci.draw_rect(Rect2(cx + 12, by - 10, 4, 6), Color("4a3a2a"))
	ci.draw_rect(Rect2(cx - 14, by - 70, 28, 56), Color("4a3a2a"))
	var pal := [Color("2a4a8a"), Color("e9c46a"), Color("a8322a"), Color("e8e4dc")]
	var v := int(R.position.x / TS) % 4
	ci.draw_rect(Rect2(cx - 11, by - 67, 22, 50), pal[v])
	ci.draw_rect(Rect2(cx - 11, by - 50 + v * 3, 22, 14), pal[(v + 1) % 4])
	ci.draw_rect(Rect2(cx - 5, by - 62, 10, 22), pal[(v + 2) % 4])


static func _globe(ci: CanvasItem, R: Rect2) -> void:
	var c := R.get_center()
	ci.draw_rect(Rect2(c.x - 14, R.end.y - 8, 30, 5), SH)
	ci.draw_rect(Rect2(c.x - 3, c.y, 6, 20), Color("4a3a2a"))
	ci.draw_rect(Rect2(c.x - 12, R.end.y - 12, 24, 5), Color("4a3a2a"))
	Pal.pxc(ci, c + Vector2(0, -10), 18, Color("3a7aa8"))
	Pal.pxc(ci, c + Vector2(-5, -14), 8, Color("5a9a5a"))
	Pal.pxc(ci, c + Vector2(7, -6), 5, Color("5a9a5a"))


static func _brochures(ci: CanvasItem, R: Rect2) -> void:
	var by := R.end.y
	ci.draw_rect(Rect2(R.position.x + 3, by - 8, R.size.x - 4, 5), SH)
	ci.draw_rect(Rect2(R.position.x + 4, by - 60, R.size.x - 8, 54), Color("e8e4d8"))
	var cols := [Color("3a7aa8"), Color("e8a030"), Color("5a9a5a"), Color("c1432a")]
	for rr in 3:
		for i in maxi(int((R.size.x - 14) / 14.0), 1):
			ci.draw_rect(Rect2(R.position.x + 9 + i * 14, by - 54 + rr * 17, 11, 14), cols[(i + rr) % 4])
			ci.draw_rect(Rect2(R.position.x + 11 + i * 14, by - 52 + rr * 17, 7, 3), Color("f4ead5"))


static func _sofa(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var cols := [Color("8a4a3a"), Color("3a5a7a"), Color("5a6a3a"), Color("6a4a6a")]
	var c: Color = cols[int(R.position.x / TS + R.position.y / TS) % 4]
	var top := _box(ci, R, c, 14)
	ci.draw_rect(Rect2(top.position, Vector2(top.size.x, 12)), c.lightened(0.15))
	var n := maxi(int(top.size.x / 46.0), 1)
	for i in n:
		ci.draw_rect(Rect2(top.position.x + 5 + i * (top.size.x - 10) / n, top.position.y + 16, (top.size.x - 10) / n - 4, top.size.y - 22), c.lightened(0.08))
	ci.draw_rect(Rect2(top.position.x, top.position.y, 7, top.size.y), c.darkened(0.15))
	ci.draw_rect(Rect2(top.end.x - 7, top.position.y, 7, top.size.y), c.darkened(0.15))


static func _lamp(ci: CanvasItem, R: Rect2, t: float) -> void:
	var cx := R.get_center().x
	var by := R.end.y
	ci.draw_rect(Rect2(cx - 10, by - 8, 22, 5), SH)
	ci.draw_rect(Rect2(cx - 2, by - 56, 4, 50), Color("3a2a1a"))
	ci.draw_rect(Rect2(cx - 9, by - 10, 18, 5), Color("3a2a1a"))
	ci.draw_rect(Rect2(cx - 13, by - 76, 26, 22), Color("ffe0a0"))
	ci.draw_rect(Rect2(cx - 13, by - 76, 26, 4), Color("fff0c8"))
	ci.draw_circle(Vector2(cx, by - 42), 16 + sin(t * 2.0) * 1.0, Color(1, 0.88, 0.55, 0.12))


static func _hifi(ci: CanvasItem, R: Rect2, t: float) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("5a3a22"), 24)
	ci.draw_rect(Rect2(top.position + Vector2(4, 3), Vector2(top.size.x - 8, top.size.y - 6)), Color("1c1c20"))
	for i in 5:
		var h := 4.0 + absf(sin(t * 5.0 + i * 1.3)) * 10.0
		ci.draw_rect(Rect2(top.position.x + 10 + i * 8, top.position.y + 20 - h, 5, h), Color("6aff8a"))
	ci.draw_circle(Vector2(top.end.x - 20, top.position.y + 14), 8, Color("c8ccd2"))
	ci.draw_circle(Vector2(top.end.x - 20, top.position.y + 14), 2, Color("1c1c20"))


static func _showcar(ci: CanvasItem, R: Rect2, t: float) -> void:
	var c := R.get_center() + Vector2(0, 4)
	var pl := Rect2(R.position + Vector2(4, 8), R.size - Vector2(8, 16))
	ci.draw_rect(Rect2(pl.position + Vector2(5, 9), pl.size), SH)
	ci.draw_rect(Rect2(pl.position + Vector2(0, 6), pl.size), Color("5a5a60"))
	ci.draw_rect(pl, Color("c8c8d0"))
	ci.draw_rect(Rect2(pl.position, Vector2(pl.size.x, 3)), Color("ffffff", 0.6))
	var cols := [Color("a8322a"), Color("2a4a8a"), Color("e9c46a"), Color("1c1c20"), Color("2a9d8f")]
	var cc: Color = cols[int(R.position.x / TS * 3 + R.position.y / TS) % 5]
	var cw := R.size.x * 0.78
	var ch := R.size.y * 0.5
	var o := c - Vector2(cw / 2, ch / 2 + 4)
	ci.draw_rect(Rect2(o + Vector2(0, 10), Vector2(cw, ch)), cc.darkened(0.45))
	ci.draw_rect(Rect2(o, Vector2(cw, ch)), cc)
	ci.draw_rect(Rect2(o + Vector2(cw * 0.26, 4), Vector2(cw * 0.42, ch - 8)), Color("7ab0c0"))
	ci.draw_rect(Rect2(o + Vector2(cw * 0.3, 6), Vector2(cw * 0.1, ch - 12)), Color("a8d0e0"))
	ci.draw_rect(Rect2(o + Vector2(cw - 6, 4), Vector2(5, 5)), Color("ffe8a0"))
	ci.draw_rect(Rect2(o + Vector2(cw - 6, ch - 9), Vector2(5, 5)), Color("ffe8a0"))
	var sp := fmod(t * 0.6, 1.0)
	ci.draw_rect(Rect2(o.x + cw * sp, o.y, 4, ch), Color(1, 1, 1, 0.22))


# ---------- fronts ----------
static func _washer(ci: CanvasItem, R: Rect2, t: float, wet: bool) -> void:
	var n := maxi(int(R.size.x / TS), 1)
	_shadow(ci, R)
	var top := _box(ci, R, Color("e8ecf0") if wet else Color("c8ccd2"), 26)
	var w := top.size.x / n
	for i in n:
		var x := top.position.x + i * w
		ci.draw_rect(Rect2(x + 3, top.position.y + 3, w - 6, 6), Color("8a8e94"))
		var d := Vector2(x + w / 2, top.position.y + 22)
		ci.draw_circle(d, 10, Color("5a5e66"))
		ci.draw_circle(d, 7.5, Color("5ab0d0") if wet else Color("2a2a30"))
		var a := t * (3.0 if wet else 2.0) + i
		ci.draw_circle(d + Vector2(cos(a), sin(a)) * 3.0, 2.5, Color("f4ead5") if i % 2 == 0 else Color("e76f51"))
		ci.draw_rect(Rect2(x + w - 11, top.position.y + 4, 5, 3), Color("c1432a") if int(t * 2 + i) % 2 == 0 else Color("2a2a30"))


static func _fold(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("a8acb2"), 10)
	ci.draw_rect(Rect2(top.position + Vector2(3, 3), top.size - Vector2(6, 6)), Color("e8f0f4"))
	for i in 3:
		ci.draw_rect(Rect2(top.position.x + 8 + i * 34, top.position.y + 7, 26, top.size.y - 14), [Color("4a6a8a"), Color("c1432a"), Color("e9c46a")][i % 3])


static func _oven(ci: CanvasItem, R: Rect2, t: float) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("8a4a2a"), 30)
	ci.draw_rect(Rect2(top.position + Vector2(6, 6), top.size - Vector2(12, 8)), Color("5a2a1a"))
	var mouth := Rect2(top.position.x + top.size.x * 0.25, top.position.y + 12, top.size.x * 0.5, top.size.y - 18)
	ci.draw_rect(mouth, Color("1c0c08"))
	ci.draw_rect(Rect2(mouth.position + Vector2(3, mouth.size.y * 0.4), Vector2(mouth.size.x - 6, mouth.size.y * 0.6 - 2)), Color("ff7a30", 0.75 + 0.2 * sin(t * 8.0)))
	ci.draw_rect(Rect2(mouth.position + Vector2(6, mouth.size.y * 0.55), Vector2(mouth.size.x - 12, 3)), Color("ffd070", 0.8))
	for q in 3: # smoke and steam from the flue
		var sy := fmod(t * 16.0 + q * 10.0, 34.0)
		ci.draw_circle(Vector2(top.position.x + top.size.x * 0.5 + sin(t * 1.7 + q) * 4.0, top.position.y - 4 - sy), 3.0 + sy * 0.08, Color(0.85, 0.85, 0.85, 0.5 - sy / 70.0))


static func _dough(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("c8ccd2"), 12)
	ci.draw_rect(Rect2(top.position + Vector2(3, 3), top.size - Vector2(6, 6)), Color("e8e4dc"))
	ci.draw_circle(top.position + Vector2(24, top.size.y / 2), 11, Color("f0e0b0"))
	ci.draw_circle(top.position + Vector2(62, top.size.y / 2 - 2), 9, Color("f0e0b0"))
	ci.draw_rect(Rect2(top.end.x - 40, top.position.y + 8, 26, 5), Color("a8774a"))
	ci.draw_rect(Rect2(top.end.x - 22, top.position.y + top.size.y - 16, 12, 8), Color("c1432a"))


static func _tunnel(ci: CanvasItem, R: Rect2, t: float) -> void:
	var by := R.end.y
	ci.draw_rect(Rect2(R.position.x + 6, by - 10, R.size.x - 4, 7), SH)
	ci.draw_rect(Rect2(R.position.x + 4, by - 70, 10, 64), Color("3a5a8a"))
	ci.draw_rect(Rect2(R.end.x - 14, by - 70, 10, 64), Color("3a5a8a"))
	ci.draw_rect(Rect2(R.position.x + 4, by - 76, R.size.x - 8, 12), Color("2a6aa0"))
	ci.draw_rect(Rect2(R.position.x + 4, by - 76, R.size.x - 8, 3), Color("5aa0d0"))
	for i in int((R.size.x - 24) / 10.0):
		var x := R.position.x + 16 + i * 10
		var off := fmod(t * 60.0 + i * 13, 40.0)
		ci.draw_rect(Rect2(x, by - 64 + off, 3, 8), Color("bfe6f0", 0.75))
	for i in 3:
		ci.draw_rect(Rect2(R.position.x + 14 + i * (R.size.x - 40) / 2.0, by - 8, 14, 6), [Color("c1432a"), Color("e9c46a"), Color("2a9d8f")][i])


static func _hose(ci: CanvasItem, R: Rect2) -> void:
	var c := R.get_center() + Vector2(0, 6)
	ci.draw_circle(c + Vector2(3, 8), 16, SH)
	ci.draw_arc(c, 14, 0, TAU, 20, Color("2a6a3a"), 6)
	ci.draw_arc(c, 8, 0, TAU, 16, Color("2a6a3a"), 5)
	ci.draw_circle(c, 4, Color("c8ccd2"))
	ci.draw_rect(Rect2(c.x + 12, c.y + 6, 12, 4), Color("e9c46a"))


static func _casket(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var woods := [Color("5a3a22"), Color("2a2a30"), Color("c8c4b8")]
	var c: Color = woods[int(R.position.x / TS) % 3]
	var top := _box(ci, R, c, 16)
	ci.draw_rect(Rect2(top.position + Vector2(5, 5), top.size - Vector2(10, 10)), c.lightened(0.12))
	ci.draw_rect(Rect2(top.position + Vector2(8, 8), Vector2(top.size.x * 0.38, top.size.y - 16)), Color("e8e4dc", 0.85))
	ci.draw_rect(Rect2(top.get_center().x, top.position.y + 7, 3, top.size.y - 14), Color("e9c46a", 0.7))
	ci.draw_rect(Rect2(top.end.x - 22, top.position.y + top.size.y / 2 - 4, 12, 8), Color("e9c46a"))


static func _urns(ci: CanvasItem, R: Rect2) -> void:
	var by := R.end.y
	ci.draw_rect(Rect2(R.position.x + 3, by - 8, R.size.x - 4, 5), SH)
	ci.draw_rect(Rect2(R.position.x + 4, by - 62, R.size.x - 8, 56), Color("3a2a2a"))
	for rr in 2:
		ci.draw_rect(Rect2(R.position.x + 6, by - 32 - rr * 28, R.size.x - 12, 3), Color("6a5a4a"))
		for i in maxi(int((R.size.x - 14) / 18.0), 1):
			var x := R.position.x + 16 + i * 18
			var c: Color = [Color("c8c4b8"), Color("6a5a8a"), Color("a8774a")][(i + rr) % 3]
			ci.draw_rect(Rect2(x - 6, by - 52 + rr * 28, 12, 16), c)
			ci.draw_rect(Rect2(x - 4, by - 56 + rr * 28, 8, 5), c.lightened(0.2))


static func _flowers(ci: CanvasItem, R: Rect2) -> void:
	var by := R.end.y
	ci.draw_rect(Rect2(R.position.x + 3, by - 8, R.size.x - 4, 5), SH)
	ci.draw_rect(Rect2(R.position.x + 4, by - 20, R.size.x - 8, 14), Color("5a3a22"))
	var cols := [Color("e86a9a"), Color("f4ead5"), Color("e9c46a"), Color("c1432a")]
	for i in maxi(int((R.size.x - 10) / 14.0), 1):
		var x := R.position.x + 12 + i * 14
		ci.draw_rect(Rect2(x - 1, by - 32, 2, 14), Color("2f6b2e"))
		Pal.pxc(ci, Vector2(x, by - 36 - (i % 2) * 4), 7, cols[i % 4])


static func _pallet(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("8a6a3a"), 8)
	for i in int(top.size.x / 10.0):
		ci.draw_rect(Rect2(top.position.x + 2 + i * 10, top.position.y, 2, top.size.y), Color("5a4a2a"))
	ci.draw_rect(Rect2(top.position + Vector2(5, 3), top.size - Vector2(18, 14)), Color("c8b080"))
	ci.draw_rect(Rect2(top.position + Vector2(5, 3), Vector2(top.size.x - 18, 4)), Color("e8d8a8"))


static func _vend(ci: CanvasItem, R: Rect2, t: float) -> void:
	var by := R.end.y
	ci.draw_rect(Rect2(R.position.x + 3, by - 8, R.size.x - 4, 5), SH)
	var n := maxi(int(R.size.x / TS), 1)
	for i in n:
		var x := R.position.x + i * (R.size.x / n)
		var w := R.size.x / n - 6
		var c: Color = [Color("2a6aa0"), Color("a8322a"), Color("2a8a5a")][i % 3]
		ci.draw_rect(Rect2(x + 3, by - 68, w, 62), c.darkened(0.4))
		ci.draw_rect(Rect2(x + 3, by - 70, w, 62), c)
		ci.draw_rect(Rect2(x + 7, by - 64, w - 18, 38), Color("1c2a34"))
		for rr in 3:
			for k in 3:
				ci.draw_rect(Rect2(x + 9 + k * 8, by - 60 + rr * 11, 6, 8), [Color("e76f51"), Color("f4ead5"), Color("e9c46a")][(rr + k) % 3])
		ci.draw_rect(Rect2(x + w - 8, by - 62, 6, 20), Color("c8ccd2"))
		ci.draw_rect(Rect2(x + 9, by - 18, w - 14, 7), Color("1c1c20"))
		if int(t * 2 + i) % 7 == 0:
			ci.draw_rect(Rect2(x + w - 8, by - 36, 6, 5), Color("6aff8a"))


static func _produce(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("8a6a3a"), 14)
	var cols := [Color("c1432a"), Color("e9a030"), Color("5a9a3a"), Color("8a4a8a"), Color("e8d060")]
	var n := maxi(int(top.size.x / 34.0), 1)
	for i in n:
		var x := top.position.x + 4 + i * (top.size.x - 6) / n
		ci.draw_rect(Rect2(x, top.position.y + 3, (top.size.x - 6) / n - 4, top.size.y - 6), Color("5a3a1c"))
		for k in 6:
			ci.draw_circle(Vector2(x + 7 + (k % 3) * 8, top.position.y + 9 + (k / 3) * 9), 4.2, cols[(i + k) % 5])


static func _fridgecase(ci: CanvasItem, R: Rect2, t: float) -> void:
	var by := R.end.y
	ci.draw_rect(Rect2(R.position.x + 3, by - 8, R.size.x - 4, 5), SH)
	ci.draw_rect(Rect2(R.position.x + 3, by - 66, R.size.x - 6, 60), Color("c8dce4"))
	ci.draw_rect(Rect2(R.position.x + 6, by - 62, R.size.x - 12, 50), Color("1c2a34"))
	var cols := [Color("e8e4dc"), Color("e9c46a"), Color("6aa8c0"), Color("e76f51")]
	for rr in 3:
		ci.draw_rect(Rect2(R.position.x + 7, by - 46 + rr * 14, R.size.x - 14, 2), Color("8a8e94"))
		for i in maxi(int((R.size.x - 16) / 10.0), 1):
			ci.draw_rect(Rect2(R.position.x + 9 + i * 10, by - 58 + rr * 14, 7, 11), cols[(i + rr) % 4])
	ci.draw_rect(Rect2(R.position.x + 6, by - 62, R.size.x - 12, 3), Color(0.7, 0.95, 1.0, 0.35 + 0.1 * sin(t * 2.0)))


static func _office(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("6a4a2a"), 12)
	ci.draw_rect(Rect2(top.position + Vector2(5, 4), Vector2(18, 12)), Color("2a2a30"))
	ci.draw_rect(Rect2(top.position + Vector2(7, 6), Vector2(14, 8)), Color("6aa0c0"))
	ci.draw_rect(Rect2(top.end.x - 34, top.position.y + 5, 22, 14), Color("f4ead5"))
	ci.draw_rect(Rect2(top.end.x - 30, top.position.y + 9, 14, 2), Color("8a8e94"))
	ci.draw_rect(Rect2(top.position.x + 34, top.position.y + 8, 6, 8), Color("3a3a3a"))


static func _model(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("e8e4d8"), 14)
	for i in 4:
		var x := top.position.x + 10 + i * (top.size.x - 20) / 4.0
		var hw := 20.0
		ci.draw_rect(Rect2(x, top.position.y + 12, hw, 16), [Color("e8c070"), Color("c8a888"), Color("a8c0a0"), Color("d8a8a0")][i % 4])
		ci.draw_rect(Rect2(x - 2, top.position.y + 6, hw + 4, 8), Color("8a3a2a"))
	ci.draw_rect(Rect2(top.position.x + 3, top.end.y - 7, top.size.x - 6, 4), Color("5a9a4a"))


static func _mat(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R, 2)
	ci.draw_rect(Rect2(R.position + Vector2(4, 6), R.size - Vector2(8, 12)), Color("2a4a8a"))
	ci.draw_rect(Rect2(R.position + Vector2(8, 10), R.size - Vector2(16, 20)), Color("3a5aa0"))


static func _cake(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("f4ead5"), 12)
	for i in 3:
		var x := top.position.x + 14 + i * (top.size.x - 28) / 2.0
		ci.draw_rect(Rect2(x - 9, top.position.y + 8, 18, 12), Color("e86a9a"))
		ci.draw_rect(Rect2(x - 9, top.position.y + 5, 18, 5), Color("f4ead5"))
		ci.draw_circle(Vector2(x, top.position.y + 3), 2.5, Color("ffd070"))


# ---------- round two: law, money, bars, hideouts ----------
static func _bench(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("4a2a1a"), 30)
	ci.draw_rect(Rect2(top.position + Vector2(3, 3), top.size - Vector2(6, 6)), Color("6a3a22"))
	ci.draw_rect(Rect2(top.get_center().x - 14, top.position.y + 6, 28, 10), Color("f4ead5"))
	ci.draw_rect(Rect2(top.get_center().x + 22, top.position.y + 6, 10, 12), Color("c8a030"))
	ci.draw_rect(Rect2(top.end.x - 36, top.position.y + 8, 22, 4), Color("3a2a1a"))


static func _jury(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("5a3a22"), 22)
	var n := maxi(int(top.size.x / 36.0), 1)
	for i in n:
		var x := top.position.x + 6 + i * (top.size.x - 8) / n
		ci.draw_rect(Rect2(x, top.position.y + 6, (top.size.x - 8) / n - 8, top.size.y - 12), Color("8a5a3a"))
		ci.draw_rect(Rect2(x, top.position.y + 6, (top.size.x - 8) / n - 8, 4), Color("a8774a"))


static func _witness(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("5a3a22"), 26)
	ci.draw_rect(Rect2(top.position + Vector2(4, 4), top.size - Vector2(8, 8)), Color("7a4a2a"))
	ci.draw_rect(Rect2(top.get_center().x - 6, top.position.y + 8, 12, 8), Color("f4ead5"))


static func _trading(ci: CanvasItem, R: Rect2, t: float) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("3a3a44"), 16)
	var n := maxi(int(top.size.x / 44.0), 1)
	for i in n:
		var x := top.position.x + 5 + i * (top.size.x - 6) / n
		ci.draw_rect(Rect2(x, top.position.y + 4, (top.size.x - 6) / n - 8, 12), Color("1c1c24"))
		var up := sin(t * 2.0 + i * 1.7) > 0.0
		ci.draw_rect(Rect2(x + 3, top.position.y + 6, (top.size.x - 6) / n - 14, 8), Color("2a6a3a") if up else Color("8a2a2a"))
		ci.draw_rect(Rect2(x + 2, top.position.y + 20, 14, 5), Color("c8ccd2"))


static func _rope(ci: CanvasItem, R: Rect2) -> void:
	var by := R.end.y
	var n := maxi(int(R.size.x / TS), 1) + 1
	for i in n:
		var x := R.position.x + 10 + i * (R.size.x - 20) / maxf(n - 1, 1)
		ci.draw_rect(Rect2(x - 3, by - 34, 6, 28), Color("c8a030"))
		ci.draw_circle(Vector2(x, by - 36), 5, Color("e9c46a"))
		ci.draw_rect(Rect2(x - 7, by - 8, 14, 4), Color("8a6a1a"))
		if i > 0:
			var px := R.position.x + 10 + (i - 1) * (R.size.x - 20) / maxf(n - 1, 1)
			ci.draw_line(Vector2(px, by - 30), Vector2(x, by - 30), Color("8a1a2a"), 4)


static func _stools(ci: CanvasItem, R: Rect2) -> void:
	var n := maxi(int(R.size.x / 40.0), 1)
	for i in n:
		var x := R.position.x + 20 + i * (R.size.x - 24) / n
		var by := R.end.y - 8
		ci.draw_rect(Rect2(x - 7, by - 4, 18, 5), SH)
		ci.draw_rect(Rect2(x - 1, by - 18, 3, 16), Color("8a8e94"))
		ci.draw_rect(Rect2(x - 8, by - 24, 16, 8), Color("a8322a"))
		ci.draw_rect(Rect2(x - 8, by - 24, 16, 3), Color("c85a4a"))


static func _roulette(ci: CanvasItem, R: Rect2, t: float) -> void:
	var c := R.get_center() + Vector2(0, 3)
	ci.draw_circle(c + Vector2(5, 9), R.size.x * 0.46, SH)
	Pal.pxc(ci, c + Vector2(0, 6), R.size.x * 0.44, Color("3a2210"))
	Pal.pxc(ci, c, R.size.x * 0.44, Color("6a3a1c"))
	Pal.pxc(ci, c, R.size.x * 0.36, Color("2f6b45"))
	Pal.pxc(ci, c + Vector2(-8, -2), 15, Color("1c1c20"))
	for i in 8:
		var a := t * 2.0 + i * TAU / 8.0
		ci.draw_circle(c + Vector2(-8, -2) + Vector2(cos(a), sin(a)) * 11, 2.2, Color("c1432a") if i % 2 == 0 else Color("f4ead5"))
	ci.draw_circle(c + Vector2(-8, -2), 3, Color("e9c46a"))
	for i in 4:
		ci.draw_rect(Rect2(c.x + 8 + (i % 2) * 7, c.y - 6 + (i / 2) * 8, 6, 6), [Color("c1432a"), Color("1c1c20")][i % 2])


static func _stash(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("5a3a22"), 12)
	for i in maxi(int(top.size.x / 30.0), 1):
		var x := top.position.x + 6 + i * 30
		ci.draw_rect(Rect2(x, top.position.y + 5, 22, 12), Color("e8e4dc"))
		ci.draw_rect(Rect2(x + 3, top.position.y + 8, 16, 3), Color("c8c4b8"))
		ci.draw_rect(Rect2(x + 8, top.position.y + 18, 14, 7), Color("5a8a4a"))
	ci.draw_rect(Rect2(top.end.x - 24, top.position.y + 4, 14, 10), Color("1c1c20"))


static func _bunk(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("5a5e66"), 16)
	ci.draw_rect(Rect2(top.position + Vector2(3, 3), top.size - Vector2(6, 6)), Color("8a7a5a"))
	ci.draw_rect(Rect2(top.position + Vector2(5, 5), Vector2(22, top.size.y - 10)), Color("e8e4dc"))
	ci.draw_rect(Rect2(top.position + Vector2(30, 5), Vector2(top.size.x - 36, top.size.y - 10)), Color("6a4a3a"))


static func _interrog(ci: CanvasItem, R: Rect2) -> void:
	_shadow(ci, R)
	var top := _box(ci, R, Color("6a6e72"), 12)
	ci.draw_rect(Rect2(top.position + Vector2(4, 4), top.size - Vector2(8, 8)), Color("8a8e94"))
	ci.draw_rect(Rect2(top.position.x + 10, top.position.y + 6, 12, 10), Color("1c1c20"))
	ci.draw_rect(Rect2(top.end.x - 28, top.position.y + 6, 16, 12), Color("f4ead5"))
	ci.draw_circle(Vector2(top.position.x + 16, top.position.y + 11), 3, Color("ffe080"))


# ---------- wall props (called from InteriorStyle._wall_prop) ----------
static func wall(ci: CanvasItem, x: float, kind: String, wc: Color, t: float) -> bool:
	if not kind in WALL_KINDS:
		return false
	match kind:
		"bottles":
			ci.draw_rect(Rect2(x, 8, 96, 3), Color("3a2a1a"))
			ci.draw_rect(Rect2(x, 24, 96, 3), Color("3a2a1a"))
			for i in 8:
				var c: Color = [Color("6aa86a"), Color("8a4a2a"), Color("c8a030"), Color("6a8ac0")][i % 4]
				ci.draw_rect(Rect2(x + 4 + i * 11, 0 + 2, 6, 6), c)
				ci.draw_rect(Rect2(x + 4 + i * 11, 17, 6, 7), c)
		"wanted":
			for i in 3:
				ci.draw_rect(Rect2(x + 3 + i * 15, 6, 12, 18), Color("e8dcc0"))
				ci.draw_rect(Rect2(x + 6 + i * 15, 9, 6, 6), Color("3a2a1a"))
				ci.draw_rect(Rect2(x + 5 + i * 15, 18, 8, 2), Color("a8322a"))
		"ticker":
			ci.draw_rect(Rect2(x, 4, 96, 36), Color("1c1c24"))
			for i in 6:
				var up := sin(t * 1.5 + i * 2.1) > 0.0
				ci.draw_rect(Rect2(x + 6 + i * 15, 10 + (i % 3) * 5, 10, 3), Color("5aff8a") if up else Color("ff5a5a"))
				ci.draw_rect(Rect2(x + 6 + i * 15, 22 + (i % 2) * 6, 10, 3), Color("ffe080"))
		"seal":
			ci.draw_circle(Vector2(x + 24, 22), 16, Color("c8a030"))
			ci.draw_circle(Vector2(x + 24, 22), 12, Color("1d2f5a"))
			ci.draw_rect(Rect2(x + 20, 14, 8, 16), Color("e9c46a"))
		"pinboard":
			ci.draw_rect(Rect2(x, 5, 62, 34), Color("5a3a1c"))
			ci.draw_rect(Rect2(x + 3, 8, 56, 28), Color("a8774a"))
			for i in 5:
				ci.draw_rect(Rect2(x + 6 + i * 11, 11 + (i % 2) * 9, 9, 11), Color("f4ead5"))
				ci.draw_circle(Vector2(x + 10 + i * 11, 12 + (i % 2) * 9), 1.5, Color("c1432a"))
		"tapestry":
			ci.draw_rect(Rect2(x + 3, 3, 42, 36), Color("6a1f2e"))
			ci.draw_rect(Rect2(x + 3, 3, 42, 4), Color("c8a030"))
			ci.draw_rect(Rect2(x + 20, 12, 8, 18), Color("c8a030"))
			ci.draw_rect(Rect2(x + 14, 18, 20, 6), Color("c8a030"))
		"guns":
			ci.draw_rect(Rect2(x, 6, 96, 34), Color("2a2018"))
			for i in 5:
				ci.draw_rect(Rect2(x + 6 + i * 18, 10, 3, 24), Color("1c1c20"))
				ci.draw_rect(Rect2(x + 4 + i * 18, 26, 7, 8), Color("6a4a2a"))
		"salami":
			ci.draw_rect(Rect2(x, 8, 96, 3), Color("3a2a1a"))
			for i in 5:
				var sway := sin(t * 1.5 + i) * 1.2
				ci.draw_line(Vector2(x + 8 + i * 18, 10), Vector2(x + 8 + i * 18 + sway, 18), Color("d8c8a0"), 1)
				ci.draw_rect(Rect2(x + 4 + i * 18 + sway, 18, 9, 20), Color("a8322a"))
				ci.draw_rect(Rect2(x + 5 + i * 18 + sway, 18, 3, 20), Color("c85a4a"))
		"mirror":
			ci.draw_rect(Rect2(x + 3, 4, 42, 36), Color("4a3a2a"))
			ci.draw_rect(Rect2(x + 6, 7, 36, 30), Color("bfe0ec"))
			ci.draw_rect(Rect2(x + 10, 9, 5, 24), Color(1, 1, 1, 0.5))
		"flash":
			for i in 4:
				ci.draw_rect(Rect2(x + 3 + (i % 2) * 24, 6 + (i / 2) * 17, 20, 15), Color("f4ead5"))
				ci.draw_rect(Rect2(x + 7 + (i % 2) * 24, 9 + (i / 2) * 17, 12, 9), [Color("c1432a"), Color("2a6aa0"), Color("1c1c20"), Color("e9a030")][i])
		"menu":
			ci.draw_rect(Rect2(x + 3, 4, 42, 36), Color("1c1c20"))
			for i in 5:
				ci.draw_rect(Rect2(x + 8, 9 + i * 6, 14 + (i * 7) % 18, 2), Color("f4ead5"))
		"map":
			ci.draw_rect(Rect2(x, 5, 62, 34), Color("3a2a1a"))
			ci.draw_rect(Rect2(x + 3, 8, 56, 28), Color("5a8ab0"))
			ci.draw_rect(Rect2(x + 8, 12, 16, 12), Color("8ab070"))
			ci.draw_rect(Rect2(x + 30, 18, 20, 12), Color("8ab070"))
			ci.draw_rect(Rect2(x + 22, 26, 3, 3), Color("c1432a"))
		"painting":
			ci.draw_rect(Rect2(x + 2, 4, 44, 36), Color("c8a030"))
			var v := int(x / 48.0) % 3
			ci.draw_rect(Rect2(x + 6, 8, 36, 28), [Color("2a4a8a"), Color("a8322a"), Color("2a6a5a")][v])
			ci.draw_rect(Rect2(x + 10, 14, 14, 18), [Color("e9c46a"), Color("e8e4dc"), Color("d8a860")][v])
			ci.draw_circle(Vector2(x + 32, 18), 6, Color("f4ead5"))
		"keys":
			ci.draw_rect(Rect2(x + 4, 6, 40, 32), Color("3a2a1a"))
			for i in 6:
				ci.draw_rect(Rect2(x + 9 + (i % 3) * 12, 10 + (i / 3) * 14, 3, 9), Color("c8ccd2"))
				ci.draw_circle(Vector2(x + 10 + (i % 3) * 12, 22 + (i / 3) * 14), 2.5, Color("c8ccd2"))
		"hats":
			for i in 3:
				ci.draw_rect(Rect2(x + 3 + i * 16, 22, 14, 3), Color("1c1c20"))
				ci.draw_rect(Rect2(x + 6 + i * 16, 14, 8, 9), Color("3a3a42"))
		"guitars":
			for i in 3:
				ci.draw_circle(Vector2(x + 12 + i * 16, 28), 6, [Color("a8603a"), Color("1c1c20"), Color("c1432a")][i])
				ci.draw_rect(Rect2(x + 11 + i * 16, 6, 3, 22), Color("5a3a1c"))
		"bolts":
			for i in 5:
				ci.draw_rect(Rect2(x + 2 + i * 10, 6, 9, 32), [Color("4a6a8a"), Color("a8322a"), Color("6a8a4a"), Color("e9d8a8"), Color("5a3a6a")][i])
				ci.draw_rect(Rect2(x + 2 + i * 10, 6, 2, 32), Color(1, 1, 1, 0.2))
		"tvs":
			for i in 2:
				ci.draw_rect(Rect2(x + 3 + i * 26, 8, 24, 24), Color("1c1c20"))
				var flick := 0.6 + 0.4 * sin(t * (6.0 + i * 3.0))
				ci.draw_rect(Rect2(x + 6 + i * 26, 11, 18, 16), Color(0.3 * flick, 0.5 * flick, 0.7 * flick))
		"pizza_sign":
			ci.draw_rect(Rect2(x + 4, 6, 40, 30), Color("1c1410"))
			ci.draw_circle(Vector2(x + 24, 21), 12, Color("e8c070"))
			ci.draw_circle(Vector2(x + 24, 21), 9, Color("c8503a") if int(t * 2) % 8 != 0 else Color("a83a2a"))
		"pegboard":
			ci.draw_rect(Rect2(x, 6, 64, 32), Color("8a6a3a"))
			for i in 5:
				ci.draw_rect(Rect2(x + 5 + i * 12, 10, 3, 18), Color("c8ccd2"))
				ci.draw_rect(Rect2(x + 3 + i * 12, 26, 8, 5), Color("c1432a"))
		"wine":
			for i in 4:
				ci.draw_rect(Rect2(x + 6 + i * 10, 14, 7, 20), Color("2a4a2a") if i % 2 == 0 else Color("6a1f2e"))
				ci.draw_rect(Rect2(x + 8 + i * 10, 8, 3, 7), Color("2a4a2a") if i % 2 == 0 else Color("6a1f2e"))
		"brochures":
			for i in 4:
				ci.draw_rect(Rect2(x + 4 + i * 11, 10, 9, 24), [Color("3a7aa8"), Color("e8a030"), Color("5a9a5a"), Color("c1432a")][i])
		"flag":
			ci.draw_rect(Rect2(x + 6, 6, 3, 34), Color("5a3a1c"))
			ci.draw_rect(Rect2(x + 9, 8, 30, 20), Color("1d2f5a"))
			ci.draw_rect(Rect2(x + 9, 16, 30, 5), Color("f4ead5"))
		"cards":
			for i in 6:
				ci.draw_rect(Rect2(x + 4 + (i % 3) * 14, 7 + (i / 3) * 17, 11, 15), [Color("f4ead5"), Color("e76f51"), Color("2a9d8f")][i % 3])
		"lockers_w":
			for i in 4:
				ci.draw_rect(Rect2(x + 3 + i * 11, 6, 10, 32), Color("4a6a8a"))
				ci.draw_rect(Rect2(x + 10 + i * 11, 20, 2, 5), Color("c8ccd2"))
	return true
