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
static func walls(ci: CanvasItem, room: Dictionary, t: float) -> void:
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
	# wall props: [tile_x, kind]
	for wp in room.get("wall_props", []):
		_wall_prop(ci, float(wp[0]) * TS, wp[1], wc, t)


static func _wall_prop(ci: CanvasItem, x: float, kind: String, wc: Color, t: float) -> void:
	match kind:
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
			ci.draw_circle(Vector2(x + 24, 21), 12, Color("f4ead5"))
			ci.draw_line(Vector2(x + 24, 21), Vector2(x + 24, 12), Color("1c1410"), 2)
			ci.draw_line(Vector2(x + 24, 21), Vector2(x + 31, 24), Color("1c1410"), 2)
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
static func lighting(ci: CanvasItem, room: Dictionary, t: float) -> void:
	var size: Vector2i = room.size
	var W := Vector2(size) * TS
	for L in room.get("lights", []):
		var p: Vector2 = (Vector2(L[0]) + Vector2(0.5, 0.5)) * TS
		var rad: float = L[1] * TS
		var col := Color(L[2])
		var flick := 1.0 + 0.04 * sin(t * 7.0 + p.x)
		for i in 7:
			var k := float(i) / 7.0
			ci.draw_circle(p, rad * (1.0 - k) * flick, Color(col.r, col.g, col.b, 0.045))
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
