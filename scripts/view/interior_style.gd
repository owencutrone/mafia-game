class_name InteriorStyle
extends RefCounted
## Dressing for walkable rooms: textured floors, wall face with props, lamp glow and vignette,
## floor clutter and detailed furniture. All procedural, pixel-snapped to 3px, warm Retro 70s palette.

const TS := 48.0
const PX := 3.0


static func _h(x: int, y: int, salt := 0) -> float:
	var n := (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)
	return float(absi(n) % 1000) / 1000.0


static func _px(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color) -> void:
	ci.draw_rect(Rect2(snappedf(x, PX), snappedf(y, PX), maxf(snappedf(w, PX), PX), maxf(snappedf(h, PX), PX)), c)


# ---------- floor ----------
static func floor(ci: CanvasItem, room: Dictionary) -> void:
	var size: Vector2i = room.size
	var fc := Color(room.floor)
	var kind: String = room.get("kind", "planks")
	var salt: int = String(room.name).hash() % 997
	for y in range(1, size.y - 1):
		for x in range(1, size.x - 1):
			var v := _h(x, y, salt)
			var c := fc.lightened((v - 0.5) * 0.10)
			var o := Vector2(x, y) * TS
			ci.draw_rect(Rect2(o, Vector2(TS, TS)), c)
			match kind:
				"tile":
					if (x + y) % 2 == 0:
						ci.draw_rect(Rect2(o, Vector2(TS, TS)), Color(0, 0, 0, 0.07))
					ci.draw_rect(Rect2(o, Vector2(TS, 2)), Color(0, 0, 0, 0.16))
					ci.draw_rect(Rect2(o, Vector2(2, TS)), Color(0, 0, 0, 0.16))
					ci.draw_rect(Rect2(o + Vector2(2, 2), Vector2(TS - 2, 3)), Color(1, 1, 1, 0.06))
				"concrete":
					ci.draw_rect(Rect2(o, Vector2(TS, 2)), Color(0, 0, 0, 0.14))
					ci.draw_rect(Rect2(o, Vector2(2, TS)), Color(0, 0, 0, 0.14))
					if v > 0.8:
						_px(ci, o.x + v * 30, o.y + 12, 18, 3, Color(0, 0, 0, 0.12))
						_px(ci, o.x + v * 20 + 9, o.y + 15, 3, 12, Color(0, 0, 0, 0.12))
					if v < 0.12:
						_px(ci, o.x + 9, o.y + 18, 24, 15, Color(0.1, 0.06, 0.02, 0.16))
				"carpet", "club":
					if (x * 3 + y * 5) % 4 == 0:
						_px(ci, o.x + 15, o.y + 15, 6, 6, Color(1, 1, 1, 0.06))
					_px(ci, o.x + 24, o.y + 33, 6, 3, Color(0, 0, 0, 0.08))
				"grass":
					if v > 0.55:
						_px(ci, o.x + v * 30, o.y + 9 + v * 20, 3, 6, fc.darkened(0.25))
						_px(ci, o.x + v * 30 + 6, o.y + 12 + v * 20, 3, 6, fc.lightened(0.12))
					if v < 0.04:
						_px(ci, o.x + 18, o.y + 18, 3, 3, Color("f4e06a"))
					if v > 0.96:
						_px(ci, o.x + 24, o.y + 24, 3, 3, Color("f4a0c0"))
				"dirt":
					if v > 0.6:
						_px(ci, o.x + v * 24, o.y + 15, 9, 3, Color(0, 0, 0, 0.12))
					if v < 0.2:
						_px(ci, o.x + 9, o.y + 27, 6, 6, Color(1, 1, 1, 0.07))
				"asphalt":
					if v > 0.7:
						_px(ci, o.x + 6, o.y + v * 30, 24, 3, Color(0, 0, 0, 0.18))
					if v < 0.1:
						_px(ci, o.x + 15, o.y + 15, 18, 12, Color(0, 0, 0, 0.14))
					if (x + y) % 5 == 0:
						_px(ci, o.x + 21, o.y + 21, 3, 3, Color(1, 1, 1, 0.07))
				"boards":
					ci.draw_rect(Rect2(o, Vector2(TS, 2)), Color(0, 0, 0, 0.3))
					ci.draw_rect(Rect2(o + Vector2(0, 24), Vector2(TS, 1)), Color(0, 0, 0, 0.14))
					ci.draw_rect(Rect2(o + Vector2(int(v * 40), 0), Vector2(2, 24)), Color(0, 0, 0, 0.18))
				"cobble":
					ci.draw_rect(Rect2(o + Vector2(0, 22), Vector2(TS, 2)), Color(0, 0, 0, 0.2))
					ci.draw_rect(Rect2(o + Vector2(24 if y % 2 == 0 else 0, 0), Vector2(2, 22)), Color(0, 0, 0, 0.2))
					ci.draw_rect(Rect2(o + Vector2(12 if y % 2 == 0 else 36, 24), Vector2(2, 24)), Color(0, 0, 0, 0.2))
					if v > 0.7:
						_px(ci, o.x + 6, o.y + 6, 9, 6, Color(1, 1, 1, 0.05))
				_:  # planks
					for i in 3:
						ci.draw_rect(Rect2(o + Vector2(0, i * 16), Vector2(TS, 1)), Color(0, 0, 0, 0.18))
					var jx := 12 + int(v * 24)
					ci.draw_rect(Rect2(o + Vector2(jx, (int(v * 3)) * 16), Vector2(1, 16)), Color(0, 0, 0, 0.18))
					if v > 0.9:
						_px(ci, o.x + 18, o.y + 21, 6, 3, Color(0, 0, 0, 0.18))
	# scattered clutter: paper, stains, chips
	var rng := RandomNumberGenerator.new()
	rng.seed = salt + 11
	for i in int(room.get("clutter", size.x * size.y / 14)):
		var p := Vector2(rng.randf_range(1.2, size.x - 1.2), rng.randf_range(1.2, size.y - 1.2)) * TS
		match rng.randi() % 3:
			0: _px(ci, p.x, p.y, 9, 6, Color(0.93, 0.9, 0.8, 0.55))
			1: _px(ci, p.x, p.y, 15, 9, Color(0, 0, 0, 0.12))
			_: _px(ci, p.x, p.y, 3, 3, Color(0.8, 0.6, 0.3, 0.5))


# ---------- walls ----------
static func walls(ci: CanvasItem, room: Dictionary, t: float, props := true) -> void:
	if room.get("outdoor", false):
		_outdoor_edge(ci, room, t)
		return
	var size: Vector2i = room.size
	var wc := Color(room.get("wall", "5a3a28"))
	var W := Vector2(size) * TS
	ci.draw_rect(Rect2(Vector2.ZERO, W), wc.darkened(0.45))
	# top wall: lit face with panel seams, baseboard, cap
	var face := Rect2(Vector2(0, 0), Vector2(W.x, TS))
	ci.draw_rect(face, wc)
	for x in range(0, int(W.x), 96):
		ci.draw_rect(Rect2(x, 0, 2, TS - 6), wc.darkened(0.22))
	ci.draw_rect(Rect2(0, 0, W.x, 6), wc.lightened(0.18))
	ci.draw_rect(Rect2(0, TS - 12, W.x, 12), wc.darkened(0.35))
	ci.draw_rect(Rect2(TS, TS - 3, W.x - 2 * TS, 3), Color(0, 0, 0, 0.35))
	# side walls: darker strips with a lit inner edge
	ci.draw_rect(Rect2(0, TS, TS, W.y - TS), wc.darkened(0.3))
	ci.draw_rect(Rect2(W.x - TS, TS, TS, W.y - TS), wc.darkened(0.3))
	ci.draw_rect(Rect2(TS - 4, TS, 4, W.y - 2 * TS), wc.lightened(0.1))
	ci.draw_rect(Rect2(W.x - TS, TS, 4, W.y - 2 * TS), wc.darkened(0.5))
	ci.draw_rect(Rect2(0, W.y - TS, W.x, TS), wc.darkened(0.55))
	if props:
		wall_props(ci, room, t)


## Signs, clocks, TVs on the wall face. Drawn live (they animate) over the cached walls.
static func wall_props(ci: CanvasItem, room: Dictionary, t: float) -> void:
	var wc := Color(room.get("wall", "5a3a28"))
	for wp in room.get("wall_props", []): # [tile_x, kind]
		_wall_prop(ci, float(wp[0]) * TS, wp[1], wc, t)


static func _outdoor_edge(ci: CanvasItem, room: Dictionary, t: float) -> void:
	var size: Vector2i = room.size
	var W := Vector2(size) * TS
	var edge: String = room.get("edge", "fence")
	var base := Color(room.floor).darkened(0.35)
	if edge == "water":
		base = Color("2f5d6b")
	ci.draw_rect(Rect2(Vector2.ZERO, W), base)
	if edge == "water":
		for i in int(W.x / 36.0) * int(W.y / 36.0):
			var x := (i * 37) % int(W.x)
			var y := (i * 53) % int(W.y)
			if x < TS or y < TS or x > W.x - TS or y > W.y - TS:
				_px(ci, x, y + sin(t * 2.0 + i) * 2.0, 15, 3, Color(1, 1, 1, 0.14))
		return
	var ec := Color(room.get("edge_color", "6b5a45"))
	for i in int(W.x / TS):
		var x := i * TS
		if edge == "hedge":
			ci.draw_circle(Vector2(x + 24, 24), 27, Color("2f5a2a"))
			ci.draw_circle(Vector2(x + 24, W.y - 24), 27, Color("2f5a2a"))
			ci.draw_circle(Vector2(x + 18, 18), 12, Color("3f7a34"))
		else:
			ci.draw_rect(Rect2(x + 6, 6, 6, TS - 6), ec)
			ci.draw_rect(Rect2(x + 24, 6, 6, TS - 6), ec.darkened(0.2))
			ci.draw_rect(Rect2(x, 15, TS, 6), ec.lightened(0.1))
			ci.draw_rect(Rect2(x + 6, W.y - TS + 6, 6, TS - 6), ec)
			ci.draw_rect(Rect2(x, W.y - TS + 15, TS, 6), ec.lightened(0.1))
	for j in range(1, int(W.y / TS) - 1):
		var y := j * TS
		for sx in [0.0, W.x - TS]:
			if edge == "hedge":
				ci.draw_circle(Vector2(sx + 24, y + 24), 27, Color("2f5a2a"))
			else:
				ci.draw_rect(Rect2(sx + 18, y, 6, TS), ec)
				ci.draw_rect(Rect2(sx, y + 15, TS, 6), ec.lightened(0.1))


static func _wall_prop(ci: CanvasItem, x: float, kind: String, wc: Color, t: float) -> void:
	if BizArt.wall(ci, x, kind, wc, t):
		return
	if kind.begins_with("photo:"): # a framed photo of someone; a black ribbon once they are dead
		var id := kind.substr(6)
		_px(ci, x + 6, 6, 36, 30, Color("d4a24c"))
		_px(ci, x + 9, 9, 30, 24, Color("2b2018"))
		if Game.PEOPLE.has(id) or Looks.CAST.has(id):
			var lk: Dictionary = PixelPerson.look_for(id)
			_px(ci, x + 18, 14, 12, 12, lk.skin)
			_px(ci, x + 18, 14, 12, 4, lk.hair)
			_px(ci, x + 15, 26, 18, 7, lk.suit)
			if Game.people.has(id) and not Game.people[id].alive:
				_px(ci, x + 6, 6, 8, 3, Color("101010"))
				_px(ci, x + 6, 6, 3, 9, Color("101010"))
		return
	match kind:
		"cross":
			_px(ci, x + 21, 6, 6, 30, Color("e9d8a8"))
			_px(ci, x + 12, 14, 24, 6, Color("e9d8a8"))
			return
		"stained":
			_px(ci, x + 9, 4, 30, 36, Color("2a1a10"))
			for i in 6:
				_px(ci, x + 12 + (i % 2) * 13, 7 + (i / 2) * 11, 11, 9, [Color("c1432a"), Color("2a6a8a"), Color("e9c46a")][(i + int(t * 0.0)) % 3])
			return
		"badge":
			_px(ci, x + 12, 8, 24, 24, Color("d4a24c"))
			_px(ci, x + 18, 14, 12, 12, Color("2a4a8a"))
			return
		"window":
			_px(ci, x + 3, 9, 42, 24, Color("2a1a10"))
			_px(ci, x + 6, 12, 36, 18, Color("f4c874", 0.85))
			_px(ci, x + 24, 12, 3, 18, Color("2a1a10"))
			_px(ci, x + 6, 21, 36, 3, Color("2a1a10"))
		"poster":
			_px(ci, x + 9, 9, 27, 24, Color("e9d8a8"))
			_px(ci, x + 15, 15, 15, 9, Color("c1432a"))
			_px(ci, x + 15, 27, 15, 3, wc.darkened(0.4))
		"sign":
			_px(ci, x, 12, 48, 15, Color("1c1410"))
			_px(ci, x + 3, 15, 42, 9, Color("e9c46a") if int(t * 2) % 8 != 0 else Color("a07a3a"))
		"clock":
			var hr := float(Game.hour())
			var ha := fmod(hr, 12.0) / 12.0 * TAU - PI / 2.0
			var ma := fmod(hr, 1.0) * TAU - PI / 2.0
			ci.draw_circle(Vector2(x + 24, 21), 12, Color("f4ead5"))
			ci.draw_line(Vector2(x + 24, 21), Vector2(x + 24, 21) + Vector2(cos(ma), sin(ma)) * 10.0, Color("1c1410"), 1.5)
			ci.draw_line(Vector2(x + 24, 21), Vector2(x + 24, 21) + Vector2(cos(ha), sin(ha)) * 6.5, Color("1c1410"), 2.5)
		"pipes":
			_px(ci, x, 12, 96, 6, wc.darkened(0.5))
			_px(ci, x, 12, 96, 3, wc.lightened(0.1))
			_px(ci, x + 30, 12, 6, 24, wc.darkened(0.5))
		"vent":
			_px(ci, x + 9, 12, 30, 18, wc.darkened(0.5))
			for i in 4:
				_px(ci, x + 12, 15 + i * 4, 24, 1, wc.darkened(0.75))
		"sconce":
			_px(ci, x + 18, 12, 12, 12, Color("2a1a10"))
			_px(ci, x + 21, 15, 6, 6, Color("ffd88a"))
		"board":
			_px(ci, x + 3, 9, 42, 24, Color("5a3a1c"))
			_px(ci, x + 6, 12, 36, 18, Color("d8cdb0"))
			for i in 3:
				_px(ci, x + 9, 15 + i * 6, 24 - i * 4, 2, Color("3a3a3a"))


# ---------- lighting (drawn last, over everything) ----------
static func lighting(ci: CanvasItem, room: Dictionary, t: float, night := 0.0, glow: CityGlow = null) -> void:
	var size: Vector2i = room.size
	var W := Vector2(size) * TS
	var pools: Array = []
	for L in room.get("lights", []):
		var p: Vector2 = (Vector2(L[0]) + Vector2(0.5, 0.5)) * TS
		var rad: float = L[1] * TS
		var col := Color(L[2])
		var flick := 1.0 + 0.04 * sin(t * 7.0 + p.x)
		var a := 0.045 * (1.0 + 2.2 * night) * (0.3 + 0.7 * night if room.get("outdoor", false) else 1.0)
		if glow != null:
			pools.append({"p": p, "r": rad * 1.15 * flick, "c": Color(col.r, col.g, col.b, minf(a * 7.0, 0.5))})
			continue
		for i in 7:
			var k := float(i) / 7.0
			ci.draw_circle(p, rad * (1.0 - k) * flick, Color(col.r, col.g, col.b, a))
	if glow != null:
		glow.pools = pools
		glow.queue_redraw()
	# keep glow inside the room: paint the outside back to the backdrop
	var back := Color("151519")
	ci.draw_rect(Rect2(-3000, -3000, 6000 + W.x, 3000), back)
	ci.draw_rect(Rect2(-3000, W.y, 6000 + W.x, 3000), back)
	ci.draw_rect(Rect2(-3000, 0, 3000, W.y), back)
	ci.draw_rect(Rect2(W.x, 0, 3000, W.y), back)
	# vignette: darken toward the edges
	for i in 5:
		var a := 0.035 * (5 - i)
		var m := TS + i * 30.0
		ci.draw_rect(Rect2(0, 0, W.x, m), Color(0, 0, 0, a * 0.5))
		ci.draw_rect(Rect2(0, W.y - m, W.x, m), Color(0, 0, 0, a))
		ci.draw_rect(Rect2(0, 0, m, W.y), Color(0, 0, 0, a * 0.7))
		ci.draw_rect(Rect2(W.x - m, 0, m, W.y), Color(0, 0, 0, a * 0.7))


# ---------- furniture detail ----------
## rect is the furniture top face; h its visual height; c base color; tiles = size in tiles.
static func detail(ci: CanvasItem, kind: String, rect: Rect2, c: Color, h: float, tiles: Vector2i, t: float) -> bool:
	# soft highlight on every top face
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 3)), Color(1, 1, 1, 0.14))
	match kind:
		"bed":
			ci.draw_rect(Rect2(rect.position + Vector2(4, 4), rect.size - Vector2(8, 8)), Color("e9d8a8"))
			ci.draw_rect(Rect2(rect.position + Vector2(4, 4), Vector2(rect.size.x - 8, 10)), Color("f4f4f0"))
			ci.draw_rect(Rect2(rect.position + Vector2(4, 18), rect.size - Vector2(8, 22)), c.lightened(0.05))
			return true
		"pew":
			ci.draw_rect(Rect2(rect.position + Vector2(2, rect.size.y - 14), Vector2(rect.size.x - 4, 5)), c.darkened(0.2))
			ci.draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2(rect.size.x - 4, 6)), c.lightened(0.12))
			return true
		"coffin":
			ci.draw_rect(Rect2(rect.position + Vector2(4, 4), rect.size - Vector2(8, 8)), c.darkened(0.25))
			ci.draw_rect(Rect2(rect.position + Vector2(10, 10), rect.size - Vector2(20, 20)), c)
			ci.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.5 - 2, 12), Vector2(4, rect.size.y - 24)), Color("e9c46a", 0.6))
			return true
		"cell":
			for i in int(rect.size.x / 9.0):
				ci.draw_rect(Rect2(rect.position + Vector2(3 + i * 9, 0), Vector2(3, rect.size.y - 6)), Color("8a8e94"))
			ci.draw_rect(Rect2(rect.position + Vector2(0, 0), Vector2(rect.size.x, 4)), Color("5a5e66"))
			return true
		"altar":
			ci.draw_rect(Rect2(rect.position + Vector2(0, 8), Vector2(rect.size.x, rect.size.y - 8)), Color("e9d8a8"))
			ci.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.5 - 2, -6), Vector2(4, 16)), Color("e9c46a"))
			ci.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.5 - 6, -2), Vector2(12, 4)), Color("e9c46a"))
			return true
		"crates":
			for ty in tiles.y:
				for tx in tiles.x:
					var o := rect.position + Vector2(tx, ty) * Vector2(rect.size.x / tiles.x, rect.size.y / tiles.y)
					var w := rect.size.x / tiles.x
					var hh := rect.size.y / tiles.y
					var v := _h(tx, ty, int(rect.position.x))
					var bc := c.lightened((v - 0.5) * 0.2)
					ci.draw_rect(Rect2(o + Vector2(3, 3), Vector2(w - 6, hh - 6)), bc)
					ci.draw_rect(Rect2(o + Vector2(3, hh - 9), Vector2(w - 6, 6)), bc.darkened(0.3))   # box side
					ci.draw_rect(Rect2(o + Vector2(w / 2 - 3, 3), Vector2(6, hh - 12)), Color("e8d9a8", 0.75))  # tape
					if v > 0.5:
						_px(ci, o.x + 9, o.y + 12, 12, 9, Color("f4ead5"))   # label
						_px(ci, o.x + 12, o.y + 15, 6, 2, Color("3a3a3a"))
			ci.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 1), Vector2(rect.size.x, 5)), Color("5a3a1c"))  # pallet
			return true
		"shelf":
			ci.draw_rect(rect.grow(-3), c.darkened(0.35))
			var rows := maxi(2, int(rect.size.y / 36.0)) if rect.size.y > rect.size.x else 2
			if rect.size.y > rect.size.x:
				for i in int(rect.size.y / 24.0):
					ci.draw_rect(Rect2(rect.position + Vector2(3, 6 + i * 24), Vector2(rect.size.x - 6, 3)), c.lightened(0.15))
					for j in 2:
						var v := _h(i, j, int(rect.position.y))
						_px(ci, rect.position.x + 9 + j * 15, rect.position.y + 8 + i * 24 - 9, 9, 9 + v * 6, Color.from_hsv(v, 0.5, 0.85))
			else:
				for j in int(rect.size.x / 15.0):
					var v := _h(j, 3, int(rect.position.x))
					_px(ci, rect.position.x + 6 + j * 15, rect.position.y + 3, 9, 9 + v * 6, Color.from_hsv(v, 0.5, 0.85))
			return true
		"conveyor", "truck_belt":
			ci.draw_rect(rect.grow(-3), Color("3a3a40"))
			var off := fmod(t * 30.0, 12.0)
			for i in range(-1, int(rect.size.x / 12.0) + 1):
				var x := rect.position.x + i * 12.0 + off
				if x > rect.position.x + 3 and x < rect.end.x - 6:
					ci.draw_rect(Rect2(x, rect.position.y + 6, 3, rect.size.y - 12), Color("55555c"))
			ci.draw_rect(Rect2(rect.position + Vector2(0, 3), Vector2(rect.size.x, 3)), Color("8a8a90"))
			ci.draw_circle(rect.position + Vector2(rect.size.x - 9, rect.size.y - 9), 3, Color("e76f51") if int(t * 2) % 2 == 0 else Color("5a2a20"))
			return true
		"machine":
			ci.draw_rect(rect.grow(-3), c.darkened(0.1))
			_px(ci, rect.position.x + 9, rect.position.y + 9, rect.size.x - 18, 15, Color("1c2a2a"))
			for i in 3:
				var on := int(t * 1.5 + i) % 3 != 0
				_px(ci, rect.position.x + 12 + i * 12, rect.position.y + 12, 6, 6, Color("5adf6a") if on else Color("2a4a2a"))
			_px(ci, rect.position.x + 9, rect.end.y - 18, 9, 9, Color("c1432a"))
			return true
		"workbench":
			_px(ci, rect.position.x + 9, rect.position.y + 6, 18, 9, Color("8a8a90"))
			_px(ci, rect.position.x + 33, rect.position.y + 9, 9, 6, Color("c1432a"))
			_px(ci, rect.position.x + 54, rect.position.y + 6, 24, 3, Color("d0d0d4"))
			return true
		"counter", "bar", "desk":
			ci.draw_rect(Rect2(rect.position + Vector2(0, 3), Vector2(rect.size.x, 6)), c.lightened(0.18))   # polished lip
			if kind == "counter":
				for i in int(rect.size.x / 48.0):
					_px(ci, rect.position.x + 9 + i * 48, rect.position.y + 12, 15, 9, Color("c8c8cc"))   # pots
					_px(ci, rect.position.x + 30 + i * 48, rect.position.y + 12, 9, 6, Color("e76f51"))
			return false
		"table":
			ci.draw_rect(Rect2(rect.position + Vector2(0, 3), Vector2(rect.size.x, 3)), c.lightened(0.2))
			var cloth := Color("c1432a")
			ci.draw_rect(Rect2(rect.position + Vector2(3, 9), Vector2(rect.size.x - 6, rect.size.y - 15)), cloth.darkened(0.1))
			return false
	return false


# ---------- outdoor props (drawn instead of a furniture box) ----------
static func prop(ci: CanvasItem, kind: String, r: Rect2i, t: float) -> bool:
	if RoomProps.draw(ci, kind, r, t) or BizArt.draw(ci, kind, r, t):
		return true
	var R := Rect2(Vector2(r.position) * TS, Vector2(r.size) * TS)
	var cx := R.get_center().x
	var by := R.end.y
	match kind:
		"tree":
			ci.draw_rect(Rect2(cx - 16, by - 9, 32, 6), Pal.SHADOW)
			ci.draw_rect(Rect2(cx - 5, by - 36, 10, 30), Color("5a3a1c"))
			ci.draw_rect(Rect2(cx - 5, by - 36, 4, 30), Color("7a5028"))
			Pal.pxc(ci, Vector2(cx + 3, by - 54), 33, Color("1f4a22"))
			Pal.pxc(ci, Vector2(cx, by - 60), 30, Color("2f6b2e"))
			Pal.pxc(ci, Vector2(cx - 9, by - 69), 15, Color("4a8a3c"))
			return true
		"bench":
			ci.draw_rect(Rect2(R.position.x + 6, by - 9, R.size.x - 12, 6), Pal.SHADOW)
			ci.draw_rect(Rect2(R.position.x + 9, by - 18, 6, 12), Color("2a2a2e"))
			ci.draw_rect(Rect2(R.end.x - 15, by - 18, 6, 12), Color("2a2a2e"))
			ci.draw_rect(Rect2(R.position.x + 6, by - 24, R.size.x - 12, 6), Color("a8774a"))
			ci.draw_rect(Rect2(R.position.x + 6, by - 36, R.size.x - 12, 9), Color("8a5a30"))
			ci.draw_rect(Rect2(R.position.x + 6, by - 36, R.size.x - 12, 3), Color("c8905a"))
			return true
		"lamppost":
			ci.draw_rect(Rect2(cx - 12, by - 6, 24, 5), Pal.SHADOW)
			ci.draw_rect(Rect2(cx - 3, by - 66, 6, 60), Color("2a2a2e"))
			ci.draw_rect(Rect2(cx - 9, by - 75, 18, 12), Color("1c1c20"))
			ci.draw_rect(Rect2(cx - 6, by - 72, 12, 6), Color("ffd88a"))
			return true
		"trash":
			ci.draw_rect(Rect2(cx - 14, by - 6, 28, 5), Pal.SHADOW)
			ci.draw_rect(Rect2(cx - 11, by - 30, 22, 26), Color("6a6e72"))
			ci.draw_rect(Rect2(cx - 11, by - 30, 8, 26), Color("8a8e92"))
			ci.draw_rect(Rect2(cx - 14, by - 36, 28, 6), Color("4a4e52"))
			return true
		"hedge":
			ci.draw_rect(Rect2(R.position + Vector2(5, 15), R.size - Vector2(0, 12)), Color("1f4a22"))
			ci.draw_rect(Rect2(R.position + Vector2(3, 6), R.size - Vector2(6, 21)), Color("2f6b2e"))
			for i in int(R.size.x / 12.0):
				_px(ci, R.position.x + 9 + i * 12, R.position.y + 9 + (i % 2) * 6, 6, 3, Color("4a8a3c"))
			return true
		"fountain":
			var c := R.get_center() + Vector2(0, 6)
			ci.draw_circle(c + Vector2(6, 9), R.size.x * 0.5, Pal.SHADOW)
			Pal.pxc(ci, c, R.size.x * 0.46, Color("8a8a84"))
			Pal.pxc(ci, c, R.size.x * 0.38, Color("4a9ab0"))
			ci.draw_arc(c, R.size.x * 0.22 + sin(t * 3.0) * 3.0, 0, TAU, 20, Color(1, 1, 1, 0.5), 2)
			ci.draw_rect(Rect2(c.x - 6, c.y - 30, 12, 24), Color("8a8a84"))
			ci.draw_circle(c + Vector2(0, -32), 9 + sin(t * 6.0) * 1.5, Color("bfe6f0", 0.85))
			return true
		"container":
			var cols := [Color("a8432a"), Color("2a6a8a"), Color("5a7a3a"), Color("c8902a")]
			var cc: Color = cols[(r.position.x + r.position.y) % 4]
			var h := 30.0
			var body := Rect2(R.position + Vector2(0, 6), Vector2(R.size.x, R.size.y - 6 - h))
			ci.draw_rect(Rect2(body.position + Vector2(8, h + 8), body.size), Pal.SHADOW)
			ci.draw_rect(Rect2(body.position + Vector2(0, h), body.size), Pal.side(cc))
			ci.draw_rect(body, cc)
			for x in range(int(body.position.x) + 9, int(body.end.x) - 6, 12):
				ci.draw_rect(Rect2(x, body.position.y + 3, 3, body.size.y - 6), cc.darkened(0.25))
			ci.draw_rect(Rect2(body.position.x, body.position.y, body.size.x, 3), cc.lightened(0.2))
			for x in range(int(body.position.x) + 12, int(body.end.x) - 6, 12):
				ci.draw_rect(Rect2(x, body.end.y + 2, 3, h - 8), Pal.side(cc).darkened(0.2))
			return true
		"car":
			var cols := [Color("2a6a8a"), Color("a8432a"), Color("c8c0a8"), Color("3a3a40")]
			var cc: Color = cols[(r.position.x * 3 + r.position.y) % 4]
			ci.draw_rect(Rect2(R.position + Vector2(9, R.size.y - 12), Vector2(R.size.x - 6, 9)), Pal.SHADOW)
			ci.draw_rect(Rect2(R.position + Vector2(3, 18), Vector2(R.size.x - 6, R.size.y - 27)), cc.darkened(0.45))
			ci.draw_rect(Rect2(R.position + Vector2(3, 6), Vector2(R.size.x - 6, R.size.y - 27)), cc)
			ci.draw_rect(Rect2(R.position + Vector2(R.size.x * 0.28, 9), Vector2(R.size.x * 0.4, R.size.y - 33)), Color("7ab0c0"))
			ci.draw_rect(Rect2(R.position + Vector2(R.size.x * 0.3, 12), Vector2(R.size.x * 0.12, R.size.y - 39)), Color("a8d0e0"))
			ci.draw_circle(R.position + Vector2(15, R.size.y - 12), 6, Color("1c1c20"))
			ci.draw_circle(R.position + Vector2(R.size.x - 15, R.size.y - 12), 6, Color("1c1c20"))
			return true
		"wreck":
			ci.draw_rect(Rect2(R.position + Vector2(9, R.size.y - 12), Vector2(R.size.x - 6, 9)), Pal.SHADOW)
			var rc := Color("6a4a3a")
			ci.draw_rect(Rect2(R.position + Vector2(3, 18), Vector2(R.size.x - 6, R.size.y - 27)), rc.darkened(0.5))
			ci.draw_rect(Rect2(R.position + Vector2(3, 9), Vector2(R.size.x - 6, R.size.y - 27)), rc)
			ci.draw_rect(Rect2(R.position + Vector2(R.size.x * 0.3, 12), Vector2(R.size.x * 0.35, 12)), Color("3a4a50"))
			ci.draw_rect(Rect2(R.position + Vector2(9, 15), Vector2(12, 6)), Color("a8603a"))
			return true
		"barrier":
			ci.draw_rect(Rect2(R.position + Vector2(8, R.size.y - 12), Vector2(R.size.x - 6, 6)), Pal.SHADOW)
			ci.draw_rect(Rect2(R.position + Vector2(2, 18), Vector2(R.size.x - 4, R.size.y - 27)), Color("5a5a5e"))
			ci.draw_rect(Rect2(R.position + Vector2(2, 9), Vector2(R.size.x - 4, R.size.y - 27)), Color("9a9a9a"))
			for i in int(R.size.x / 12.0):
				if i % 2 == 0:
					ci.draw_rect(Rect2(R.position.x + 6 + i * 12, R.position.y + 9, 9, 6), Color("e76f51"))
			return true
		"sandbags":
			ci.draw_rect(Rect2(R.position + Vector2(8, R.size.y - 12), Vector2(R.size.x - 6, 6)), Pal.SHADOW)
			for row in 2:
				for i in int(R.size.x / 24.0):
					var o := R.position + Vector2(3 + i * 24 + row * 9, R.size.y - 24 - row * 12)
					ci.draw_rect(Rect2(o, Vector2(21, 12)), Color("a89460").darkened(0.12 * row))
					ci.draw_rect(Rect2(o, Vector2(21, 3)), Color("c8b47a"))
			return true
		"slots":
			var sw := R.size.x
			ci.draw_rect(Rect2(R.position + Vector2(4, 2), Vector2(sw - 8, R.size.y - 4)), Color("7a1c24"))
			ci.draw_rect(Rect2(R.position + Vector2(8, 6), Vector2(sw - 16, 14)), Color("1c1c24"))
			for i in 3:
				var on := int(t * 4.0 + i * 2 + R.position.x) % 5 == 0
				ci.draw_rect(Rect2(R.position + Vector2(10 + i * ((sw - 24) / 3.0 + 1), 8), Vector2((sw - 24) / 3.0 - 1, 10)), Color("ffe080") if on else Color("f4ead5"))
			ci.draw_rect(Rect2(R.position + Vector2(sw / 2.0 - 3, 24), Vector2(6, 6)), Color("e9c46a"))
			return true
		"pokertable":
			var c := R.get_center() + Vector2(0, 3)
			ci.draw_circle(c + Vector2(6, 9), R.size.x * 0.46, Pal.SHADOW)
			Pal.pxc(ci, c + Vector2(0, 6), R.size.x * 0.44, Color("3a2210"))
			Pal.pxc(ci, c, R.size.x * 0.44, Color("6a3a1c"))
			Pal.pxc(ci, c, R.size.x * 0.36, Color("2f6b45"))
			for i in 3:
				ci.draw_rect(Rect2(c.x - 12 + i * 9, c.y - 3, 6, 6), [Color("e76f51"), Color("f4ead5"), Color("2a6a8a")][i])
			return true
		"vault":
			ci.draw_rect(Rect2(R.position + Vector2(3, 3), R.size - Vector2(6, 6)), Color("3a3a40"))
			ci.draw_rect(Rect2(R.position + Vector2(9, 9), R.size - Vector2(18, 21)), Color("8a8e94"))
			ci.draw_rect(Rect2(R.position + Vector2(9, 9), Vector2(R.size.x - 18, 5)), Color("b8bcc2"))
			var c := R.get_center() + Vector2(0, -3)
			Pal.pxc(ci, c, 27, Color("5a5e64"))
			Pal.pxc(ci, c, 21, Color("a0a4aa"))
			ci.draw_line(c - Vector2(15, 0), c + Vector2(15, 0), Color("3a3a40"), 5)
			ci.draw_line(c - Vector2(0, 15), c + Vector2(0, 15), Color("3a3a40"), 5)
			ci.draw_circle(c, 6, Color("e9c46a"))
			return true
		"safe":
			ci.draw_rect(Rect2(cx - 18, by - 6, 36, 5), Pal.SHADOW)
			ci.draw_rect(Rect2(cx - 18, by - 39, 36, 36), Color("2a2a2e"))
			ci.draw_rect(Rect2(cx - 15, by - 36, 30, 27), Color("4a4e54"))
			ci.draw_circle(Vector2(cx, by - 24), 7, Color("e9c46a"))
			return true
		"cart":
			ci.draw_rect(Rect2(R.position + Vector2(8, R.size.y - 12), Vector2(R.size.x - 6, 6)), Pal.SHADOW)
			ci.draw_rect(Rect2(R.position + Vector2(3, 21), Vector2(R.size.x - 6, R.size.y - 33)), Color("7a7e84"))
			ci.draw_rect(Rect2(R.position + Vector2(3, 12), Vector2(R.size.x - 6, R.size.y - 33)), Color("c8ccd2"))
			for i in int(R.size.x / 21.0):
				ci.draw_rect(Rect2(R.position.x + 9 + i * 21, R.position.y + 15, 15, 6), Color("e9c46a"))
			ci.draw_circle(R.position + Vector2(9, R.size.y - 9), 4, Color("1c1c20"))
			ci.draw_circle(R.position + Vector2(R.size.x - 9, R.size.y - 9), 4, Color("1c1c20"))
			return true
		"checkpoint":
			ci.draw_rect(Rect2(R.position + Vector2(8, R.size.y - 12), Vector2(R.size.x - 6, 6)), Pal.SHADOW)
			ci.draw_rect(Rect2(R.position + Vector2(3, 24), R.size - Vector2(6, 30)), Color("8a8660"))
			ci.draw_rect(Rect2(R.position + Vector2(3, 6), R.size - Vector2(6, 30)), Color("d8d0a8"))
			ci.draw_rect(Rect2(R.position + Vector2(9, 15), Vector2(R.size.x - 18, 12)), Color("2a4a5a"))
			ci.draw_rect(Rect2(R.position + Vector2(0, 3), Vector2(R.size.x, 6)), Color("c1432a"))
			return true
		"boomgate":
			ci.draw_rect(Rect2(R.position.x, by - 15, 18, 15), Color("5a5a5e"))
			for i in int((R.size.x - 18) / 18.0):
				ci.draw_rect(Rect2(R.position.x + 18 + i * 18, by - 12, 18, 6), Color("e76f51") if i % 2 == 0 else Color("f4ead5"))
			return true
		"bollard":
			ci.draw_rect(Rect2(cx - 8, by - 5, 16, 4), Pal.SHADOW)
			ci.draw_rect(Rect2(cx - 6, by - 21, 12, 17), Color("3a3a3a"))
			ci.draw_rect(Rect2(cx - 6, by - 21, 12, 5), Color("e9c46a"))
			return true
	return false
