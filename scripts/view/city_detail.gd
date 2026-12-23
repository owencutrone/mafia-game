class_name CityDetail
extends RefCounted
## Street-level detail for the dense districts (downtown and the old city), painted into the cached ground
## layer so it costs nothing per frame: paving joints, manholes and grates, patched asphalt, stop bars and
## zebras on every leg of a crossing, and street furniture on the pavement (meters, news boxes, bike racks,
## planters, phone booths, bus shelters, lamps). Pure decoration: no tile, rect or collision is touched.

const TS := 48.0
const URBAN := ["D", "M", "H", "Y", "J", "U", "O", "C", "F", "X"]
const JOINT := Color(0.0, 0.0, 0.0, 0.1)
const WHITE := Color(1, 1, 1, 0.5)


static func _h(a: int, b: int, c := 0) -> int:
	return posmod(((a * 73856093) ^ (b * 19349663) ^ (c * 83492791)) * 1103515245 + 12345, 0x7fffffff)


## Called at the end of CityView._draw_ground. `lamp` draws one street lamp (it also registers its light).
static func draw(ci: CanvasItem, city: City, vr: Rect2, lamp: Callable) -> void:
	_roads(ci, city, vr)
	for by in City.BH:
		for bx in City.BW:
			var b := Vector2i(bx, by)
			if not city.is_grid_block(b) or not URBAN.has(city.district_key(b)):
				continue
			var o := Vector2(bx * City.BLOCK + City.RDW, by * City.BLOCK + City.RDW) * TS
			var blk := Rect2(o, Vector2(4, 4) * TS)
			if not blk.grow(60).intersects(vr):
				continue
			if b - City.ORG / City.BLOCK in City.PARKS or b in City.NEW_PARKS:
				continue
			_block(ci, city, b, blk, lamp)


static func _roads(ci: CanvasItem, city: City, vr: Rect2) -> void:
	var x0 := clampi(floori(vr.position.x / TS), 1, City.W - 2)
	var x1 := clampi(ceili(vr.end.x / TS), 1, City.W - 2)
	var y0 := clampi(floori(vr.position.y / TS), 1, City.H - 2)
	var y1 := clampi(ceili(vr.end.y / TS), 1, City.H - 2)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if city.tiles[y][x] != City.ROAD or city.is_highway(x, y):
				continue
			var key := city.district_key(Vector2i(x / City.BLOCK, y / City.BLOCK))
			if not URBAN.has(key):
				continue
			var r := Rect2(Vector2(x, y) * TS, Vector2(TS, TS))
			var h := _h(x, y)
			var c := r.get_center()
			# tar seams, patched asphalt, oil stains and manholes
			if h % 5 == 0:
				var px := r.position + Vector2(6 + h % 20, 6 + (h >> 6) % 20)
				ci.draw_rect(Rect2(px, Vector2(10 + (h >> 3) % 10, 7 + (h >> 9) % 6)), Color(0, 0, 0, 0.11))
				ci.draw_rect(Rect2(px, Vector2(10 + (h >> 3) % 10, 1)), Color(1, 1, 1, 0.04))
			if h % 7 == 1:
				var a := r.position + Vector2(4 + h % 30, 4 + (h >> 5) % 30)
				ci.draw_line(a, a + Vector2(9, 5 + (h >> 4) % 6), Color(0, 0, 0, 0.3), 1)
				ci.draw_line(a + Vector2(9, 5), a + Vector2(14, 4 + (h >> 7) % 12), Color(0, 0, 0, 0.3), 1)
			if h % 9 == 2:
				Pal.pxc(ci, c + Vector2(((h >> 3) % 9) - 4, ((h >> 7) % 9) - 4), 5, Color(0, 0, 0, 0.13))
			if h % 17 == 3:
				Pal.pxc(ci, c, 5, Color("2c2824"))
				Pal.pxc(ci, c, 3, Color("3a342e"))
				ci.draw_line(c + Vector2(-3, 0), c + Vector2(3, 0), Color("2c2824"), 1)


static func _block(ci: CanvasItem, city: City, b: Vector2i, blk: Rect2, lamp: Callable) -> void:
	var dk := city.district_key(b)
	var downtown := dk == "D"
	# paving joints along the 10 px pavement ring
	var inner := City.CURB
	var n := int(blk.size.x / 12.0)
	for i in n:
		var d := 6.0 + i * 12.0
		ci.draw_rect(Rect2(blk.position.x + d, blk.position.y, 1, inner), JOINT)
		ci.draw_rect(Rect2(blk.position.x + d, blk.end.y - inner, 1, inner), JOINT)
		ci.draw_rect(Rect2(blk.position.x, blk.position.y + d, inner, 1), JOINT)
		ci.draw_rect(Rect2(blk.end.x - inner, blk.position.y + d, inner, 1), JOINT)
	# drain grates in the gutter at the corners
	for cx in [blk.position.x, blk.end.x]:
		for cy in [blk.position.y, blk.end.y]:
			var g := Vector2(cx, cy) + Vector2(-1 if cx > blk.position.x else 1, 0) * 14.0
			ci.draw_rect(Rect2(g + Vector2(-4, -1), Vector2(8, 3)), Color("2a2622"))
			ci.draw_rect(Rect2(g + Vector2(-3, 0), Vector2(6, 1)), Color("4a443c"))
	# street furniture, 2 to 4 pieces per side, never on the same spots twice
	for side in 4:
		var pieces := 2 + _h(b.x, b.y, side) % 3
		for k in pieces:
			var h := _h(b.x * 7 + k, b.y * 5 + side, 11)
			var t := 0.12 + 0.76 * ((k + (h % 100) / 100.0 * 0.7) / float(pieces))
			var p: Vector2
			var inward: Vector2
			match side:
				0: p = Vector2(blk.position.x + t * blk.size.x, blk.position.y + 5); inward = Vector2(0, 1)
				1: p = Vector2(blk.position.x + t * blk.size.x, blk.end.y - 5); inward = Vector2(0, -1)
				2: p = Vector2(blk.position.x + 5, blk.position.y + t * blk.size.y); inward = Vector2(1, 0)
				_: p = Vector2(blk.end.x - 5, blk.position.y + t * blk.size.y); inward = Vector2(-1, 0)
			if (p - blk.position).length() < 22 or (p - blk.end).length() < 22 or (p - Vector2(blk.end.x, blk.position.y)).length() < 22 or (p - Vector2(blk.position.x, blk.end.y)).length() < 22:
				continue # corners keep their lamp and crossing clear
			_piece(ci, p, inward, (h >> 4) % (9 if downtown else 8), lamp, downtown)


static func _piece(ci: CanvasItem, p: Vector2, inward: Vector2, kind: int, lamp: Callable, downtown: bool) -> void:
	var sh := Color(0, 0, 0, 0.22)
	match kind:
		0, 1: # parking meter
			ci.draw_rect(Rect2(p + Vector2(-1, 2), Vector2(4, 2)), sh)
			ci.draw_rect(Rect2(p + Vector2(0, -2), Vector2(1.5, 6)), Color("4a4e52"))
			ci.draw_rect(Rect2(p + Vector2(-1.5, -5), Vector2(4.5, 4)), Color("6a6e72"))
			ci.draw_rect(Rect2(p + Vector2(-0.5, -4), Vector2(2.5, 1.5)), Color("9ad0e8"))
		2: # newspaper boxes
			ci.draw_rect(Rect2(p + Vector2(-5, 0), Vector2(12, 3)), sh)
			ci.draw_rect(Rect2(p + Vector2(-5, -4), Vector2(5, 6)), Color("b8352a"))
			ci.draw_rect(Rect2(p + Vector2(-5, -4), Vector2(5, 1.5)), Color("e8e0c8"))
			ci.draw_rect(Rect2(p + Vector2(1, -4), Vector2(5, 6)), Color("2a5a9a"))
			ci.draw_rect(Rect2(p + Vector2(1, -4), Vector2(5, 1.5)), Color("e8e0c8"))
		3: # bike rack with a bike
			ci.draw_rect(Rect2(p + Vector2(-8, 1), Vector2(16, 2)), sh)
			for i in 4:
				ci.draw_rect(Rect2(p + Vector2(-7 + i * 4.5, -3), Vector2(1, 5)), Color("8a8e92"))
			ci.draw_rect(Rect2(p + Vector2(-6, -1), Vector2(12, 1)), Color("c8402a"))
			Pal.pxc(ci, p + Vector2(-6, 1), 2.2, Color("1a1a1e"))
			Pal.pxc(ci, p + Vector2(6, 1), 2.2, Color("1a1a1e"))
		4: # planter with a shrub
			ci.draw_rect(Rect2(p + Vector2(-5, 0), Vector2(11, 4)), sh)
			ci.draw_rect(Rect2(p + Vector2(-5, -2), Vector2(10, 5)), Color("8a7a66"))
			ci.draw_rect(Rect2(p + Vector2(-5, -2), Vector2(10, 1.5)), Color("b0a08a"))
			Pal.pxc(ci, p + Vector2(0, -4), 5, Color("3f7a34"))
			Pal.pxc(ci, p + Vector2(-1, -5), 2.5, Color("5a9a48"))
		5: # phone booth
			ci.draw_rect(Rect2(p + Vector2(-3, 1), Vector2(8, 3)), sh)
			ci.draw_rect(Rect2(p + Vector2(-3, -5), Vector2(7, 8)), Color("a8301f"))
			ci.draw_rect(Rect2(p + Vector2(-2, -4), Vector2(5, 5)), Color("8ac0d0"))
			ci.draw_rect(Rect2(p + Vector2(-3, -5), Vector2(7, 1.5)), Color("d8d0b8"))
		6: # bench with a bin
			ci.draw_rect(Rect2(p + Vector2(-8, 1), Vector2(17, 3)), sh)
			ci.draw_rect(Rect2(p + Vector2(-8, -2), Vector2(14, 3)), Color("a8774a"))
			ci.draw_rect(Rect2(p + Vector2(-8, -4), Vector2(14, 1.5)), Color("8a5a30"))
			ci.draw_rect(Rect2(p + Vector2(8, -3), Vector2(4, 6)), Color("4a5a4a"))
		7: # street lamp
			lamp.call(p)
		_: # downtown: kiosk with a striped awning
			ci.draw_rect(Rect2(p + Vector2(-7, 1), Vector2(16, 3)), sh)
			ci.draw_rect(Rect2(p + Vector2(-6, -3), Vector2(12, 6)), Color("d8cfb4"))
			for i in 4:
				ci.draw_rect(Rect2(p + Vector2(-7 + i * 3.7, -6), Vector2(3.7, 4)), Color("c8402a") if i % 2 == 0 else Color("f0e8d0"))


## The moving part of the downtown detail, drawn every frame (cheap: only what is on screen).
## Traffic lights that really cycle, steam from the painted manholes, flags and blinking aviation lamps on towers.
static func animated(ci: CanvasItem, city: City, vr: Rect2, t: float, night: float) -> void:
	var gx0 := maxi(0, floori(vr.position.x / TS / City.BLOCK))
	var gx1 := mini(City.BW - 1, floori(vr.end.x / TS / City.BLOCK))
	var gy0 := maxi(0, floori(vr.position.y / TS / City.BLOCK))
	var gy1 := mini(City.BH - 1, floori(vr.end.y / TS / City.BLOCK))
	for by in range(gy0, gy1 + 1):
		for bx in range(gx0, gx1 + 1):
			if not URBAN.has(city.district_key(Vector2i(bx, by))):
				continue
			var tx := bx * City.BLOCK
			var ty := by * City.BLOCK
			if ty + 2 < City.H and tx + 2 < City.W and city.tiles[ty][tx] == City.ROAD and city.tiles[ty + 1][tx + 1] == City.ROAD and not city.is_highway(tx, ty):
				_signal(ci, Vector2(tx, ty) * TS, t, bx * 31 + by)
			# manhole steam (same tiles the ground layer marked)
			for y in range(ty, ty + City.BLOCK):
				for x in range(tx, tx + City.BLOCK):
					if x >= City.W or y >= City.H or city.tiles[y][x] != City.ROAD or city.is_highway(x, y):
						continue
					if _h(x, y) % 17 == 3 and _h(x, y) % 2 == 0:
						var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * TS
						if vr.has_point(p):
							CityAnim.steam(ci, p, t, x * 5 + y)
	_gateways(ci, city, vr, t, night, gy0, gy1, gx0, gx1)
	var n := 0
	for b in city.buildings:
		n += 1
		if b.style != "tower":
			continue
		var r := Rect2(Vector2(b.rect.position) * TS, Vector2(b.rect.size) * TS)
		if not r.intersects(vr):
			continue
		if n % 9 == 4: # an iconic tower: gold crown and a spire with a lamp
			var cp := r.get_center()
			Pal.pxc(ci, cp + Vector2(3, 4), 15, Color(0, 0, 0, 0.25))
			Pal.pxc(ci, cp, 15, Color("b8962e"))
			Pal.pxc(ci, cp, 11, Color("e8c85a"))
			Pal.pxc(ci, cp, 6, Color("fff0b0"))
			ci.draw_rect(Rect2(cp + Vector2(-1, -22), Vector2(2, 22)), Color("d8d0b8"))
			if fposmod(t * 1.2 + n, 2.0) < 1.0 or night < 0.2:
				Pal.pxc(ci, cp + Vector2(0, -22), 2.5, Color(1, 0.3, 0.2, 0.95))
			if night > 0.2:
				Pal.pxc(ci, cp, 30, Color(1.0, 0.85, 0.4, 0.2 * night))
		elif n % 6 == 0:
			CityAnim.flag(ci, r.position + Vector2(r.size.x - 14, 34), [Color("b8352a"), Color("2a5a9a"), Color("2a7a4a")][n % 3], t)
		elif n % 3 == 0:
			var on := fposmod(t * 0.8 + n * 0.37, 2.0) < 0.35 # slow red blink
			if on:
				var p := r.position + Vector2(r.size.x * 0.5, 14)
				Pal.pxc(ci, p, 3, Color(1, 0.15, 0.1, 0.95))
				if night > 0.2:
					Pal.pxc(ci, p, 9, Color(1, 0.15, 0.1, 0.22 * night))


## One traffic light on each corner of a 2x2 crossing at `o` (pixel position of its top-left tile). The two
## directions alternate: green 6 s, amber 1 s, red 7 s.
static func _signal(ci: CanvasItem, o: Vector2, t: float, seed_i: int) -> void:
	var ph := fposmod(t + seed_i * 1.7, 14.0)
	var ns := 0 if ph < 6.0 else (1 if ph < 7.0 else 2) # 0 green 1 amber 2 red for the north-south street
	var ew := 2 if ph < 7.0 else (0 if ph < 13.0 else 1)
	var s := 2.0 * TS
	for k in 4:
		var corner := Vector2(0 if k % 2 == 0 else s, 0 if k < 2 else s)
		var pos := o + corner + Vector2(-5 if k % 2 == 0 else 5, -5 if k < 2 else 5)
		var st := ns if k % 2 == 0 else ew
		ci.draw_rect(Rect2(pos + Vector2(-2, -4), Vector2(5, 10)), Color(0, 0, 0, 0.2))
		ci.draw_rect(Rect2(pos + Vector2(-2, -5), Vector2(4, 9)), Color("1d1a18"))
		var cols := [Color("2ad070"), Color("f0c030"), Color("e03a2a")] # indexed by state: 0 green 1 amber 2 red
		for i in 3:
			var c: Color = cols[[2, 1, 0][i]]
			var on: bool = st == [2, 1, 0][i]
			ci.draw_rect(Rect2(pos + Vector2(-1, -4 + i * 3), Vector2(2, 2)), c if on else c.darkened(0.8))
			if on:
				Pal.pxc(ci, pos + Vector2(0, -3 + i * 3), 5, Color(c, 0.18))


static var _font: Font


## Arches over the main streets where one district ends and the next begins, with the district name in neon.
static func _gateways(ci: CanvasItem, city: City, vr: Rect2, t: float, night: float, gy0: int, gy1: int, gx0: int, gx1: int) -> void:
	if _font == null:
		_font = load("res://assets/fonts/BebasNeue.ttf")
	for by in range(maxi(gy0, 1), gy1 + 1):
		for bx in range(gx0, gx1 + 1):
			var k := city.district_key(Vector2i(bx, by))
			if k == city.district_key(Vector2i(bx, by - 1)) or not URBAN.has(k) or not City.DISTRICTS.has(k):
				continue
			if not city.is_grid_block(Vector2i(bx, by)):
				continue
			var tx := bx * City.BLOCK
			var ty := by * City.BLOCK
			if ty + 1 >= City.H or tx + 1 >= City.W or not city.is_road(Vector2i(tx, ty - 1)) or not city.is_road(Vector2i(tx + 1, ty + 2)) or city.is_highway(tx, ty):
				continue
			var c := Vector2(tx + 1, ty + 1.7) * TS # lower edge of the crossing street, centred over the side street
			if not Rect2(c - Vector2(80, 40), Vector2(160, 80)).intersects(vr):
				continue
			var col := Color("ff4f9a") if k in ["C", "D"] else (Color("49d8ff") if k in ["U", "M"] else Color("ffb347"))
			var nm: String = City.DISTRICTS[k].name.to_upper()
			var flick := 1.0 if fposmod(t * 0.9 + bx * 1.3 + by, 9.0) > 0.25 else 0.45
			for sx in [-46.0, 46.0]:
				ci.draw_rect(Rect2(c + Vector2(sx - 2, -3), Vector2(5, 8)), Color(0, 0, 0, 0.3))
				ci.draw_rect(Rect2(c + Vector2(sx - 2, -6), Vector2(4, 9)), Color("3a3430"))
			ci.draw_rect(Rect2(c + Vector2(-50, -13), Vector2(100, 11)), Color("1d1a18"))
			ci.draw_rect(Rect2(c + Vector2(-48, -11), Vector2(96, 7)), Color("2a2622"))
			var w := _font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			ci.draw_string(_font, c + Vector2(-w / 2, -4), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(col, flick))
			ci.draw_rect(Rect2(c + Vector2(-50, -13), Vector2(100, 1)), Color(col, 0.7 * flick))
			if night > 0.2:
				ci.draw_rect(Rect2(c + Vector2(-56, -18), Vector2(112, 22)), Color(col, 0.12 * night * flick))
