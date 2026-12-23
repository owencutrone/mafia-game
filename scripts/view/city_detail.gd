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
			var o := Vector2(bx * City.BLOCK + 1, by * City.BLOCK + 1) * TS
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
			var rl: bool = city.tiles[y][x - 1] == City.ROAD
			var rr: bool = city.tiles[y][x + 1] == City.ROAD
			var ru: bool = city.tiles[y - 1][x] == City.ROAD
			var rd: bool = city.tiles[y + 1][x] == City.ROAD
			var horiz := rl and rr and not ru and not rd
			var vert := ru and rd and not rl and not rr
			var c := r.get_center()
			# tar seams and patched asphalt
			if h % 5 == 0:
				var px := r.position + Vector2(6 + h % 20, 6 + (h >> 6) % 20)
				ci.draw_rect(Rect2(px, Vector2(10 + (h >> 3) % 10, 7 + (h >> 9) % 6)), Color(0, 0, 0, 0.11))
				ci.draw_rect(Rect2(px, Vector2(10 + (h >> 3) % 10, 1)), Color(1, 1, 1, 0.04))
			if h % 7 == 1:
				var a := r.position + Vector2(4 + h % 30, 4 + (h >> 5) % 30)
				ci.draw_line(a, a + Vector2(9, 5 + (h >> 4) % 6), Color(0, 0, 0, 0.3), 1)
				ci.draw_line(a + Vector2(9, 5), a + Vector2(14, 4 + (h >> 7) % 12), Color(0, 0, 0, 0.3), 1)
			if h % 9 == 2 and (horiz or vert): # oil stain in the lane
				var off := Vector2(0, 8) if horiz else Vector2(8, 0)
				Pal.pxc(ci, c + off * (1.0 if h % 2 == 0 else -1.0), 5, Color(0, 0, 0, 0.13))
			# manholes
			if h % 11 == 3 and (horiz or vert):
				Pal.pxc(ci, c + (Vector2(0, -9) if horiz else Vector2(-9, 0)), 5, Color("2c2824"))
				Pal.pxc(ci, c + (Vector2(0, -9) if horiz else Vector2(-9, 0)), 3, Color("3a342e"))
				ci.draw_line(c + (Vector2(-3, -9) if horiz else Vector2(-9, -3)), c + (Vector2(3, -9) if horiz else Vector2(-9, 3)), Color("2c2824"), 1)
			# stop bars and the other zebras next to a crossing (the four-way tile is a road with 3+ road neighbours)
			if horiz or vert:
				var nx := Vector2i(x + (1 if horiz else 0), y + (0 if horiz else 1))
				var pv := Vector2i(x - (1 if horiz else 0), y - (0 if horiz else 1))
				var cross_n := _junction(city, nx)
				var cross_p := _junction(city, pv)
				if cross_n:
					_stop(ci, r, horiz, true)
				if cross_p:
					_stop(ci, r, horiz, false)
					_zebra(ci, r, horiz, false)


static func _junction(city: City, p: Vector2i) -> bool:
	if not city.is_road(p):
		return false
	var n := 0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if city.is_road(p + d):
			n += 1
	return n >= 3


## White stop bar across the lane on the side that meets a crossing.
static func _stop(ci: CanvasItem, r: Rect2, horiz: bool, at_end: bool) -> void:
	if horiz:
		var x := r.end.x - 9.0 if at_end else r.position.x + 5.0
		ci.draw_rect(Rect2(x, r.position.y + (24.0 if at_end else 4.0), 3, 20), WHITE)
	else:
		var y := r.end.y - 9.0 if at_end else r.position.y + 5.0
		ci.draw_rect(Rect2(r.position.x + (24.0 if not at_end else 4.0), y, 20, 3), WHITE)


## Zebra on the far leg (the near legs are drawn by CityView).
static func _zebra(ci: CanvasItem, r: Rect2, horiz: bool, _e: bool) -> void:
	for k in 4:
		if horiz:
			ci.draw_rect(Rect2(r.end.x - 11, r.position.y + 6 + k * 10, 6, 5), WHITE)
		else:
			ci.draw_rect(Rect2(r.position.x + 6 + k * 10, r.end.y - 11, 5, 6), WHITE)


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
