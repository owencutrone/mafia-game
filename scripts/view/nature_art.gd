class_name NatureArt
## Ground detail for the open country: crops and hedgerows on the farms, tractor ruts on dirt tracks, pine and oak
## woods, mountain ridges along the map edge, beaches and reeds on the shore, and lawns with trees and flower beds
## on the empty suburban lots. Pure drawing into the cached ground layer of CityView: it reads City, never changes it,
## so tile coordinates and collision stay exactly as they were.

const TS := 48.0
const GROVE := Color("2f5a24")
const SAND := Color("cdbb8c")
const RIDGE_ROWS := 2 # tiles of mountain inside the forest margin (the ridge also runs a few tiles outside the map)
const RIDGE_OUT := 5.0 # tiles of ridge outside the map edge
const LAWN_DISTRICTS := ["S", "N", "Q"]
const RURAL_DISTRICTS := ["L", "B"]

static var _cov_city: City
static var _cov := {}


static func h(a: int, b: int, c := 0) -> int:
	var v: int = ((a * 73856093) ^ (b * 19349663) ^ (c * 83492791)) & 0x7fffffff
	v = ((v ^ (v >> 15)) * 2246822519) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 3266489917) & 0x7fffffff
	return v ^ (v >> 16)


static func rnd(a: int, b: int, c := 0) -> float:
	return float(h(a, b, c) % 1000) / 1000.0


static func _snap(p: Vector2) -> Vector2:
	return Vector2(snappedf(p.x, 3.0), snappedf(p.y, 3.0))


## Tiles under a building, so lawn decorations never poke through a house.
static func _covered(city: City) -> Dictionary:
	if _cov_city != city:
		_cov_city = city
		_cov = {}
		for b in city.buildings:
			var r: Rect2i = b.rect
			for yy in range(r.position.y, r.end.y):
				for xx in range(r.position.x, r.end.x):
					_cov[Vector2i(xx, yy)] = true
	return _cov


static func _tile(city: City, x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= City.W or y >= City.H:
		return -1
	return city.tiles[y][x]


# ---------- trees ----------

static func oak(ci: CanvasItem, p: Vector2, rad: float, col := Color("3f6b2a")) -> void:
	Pal.pxc(ci, p + Vector2(rad * 0.35, rad * 0.5), rad, Pal.SHADOW)
	Pal.pxc(ci, p + Vector2(0, 3), rad, Pal.side(col))
	Pal.pxc(ci, p, rad, col)
	Pal.pxc(ci, p + Vector2(-rad * 0.22, -rad * 0.25), rad * 0.5, col.lightened(0.14))
	if rad > 11.0:
		Pal.pxc(ci, p + Vector2(rad * 0.35, rad * 0.15), rad * 0.28, col.darkened(0.12))


## A pine seen from above and a little to the side: three stacked tiers, lit from the left.
static func pine(ci: CanvasItem, p: Vector2, s: float, col := Color("2f5a2c")) -> void:
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 0.2, -s * 1.3) + Vector2(5, 6), p + Vector2(s * 1.0, s * 0.8) + Vector2(5, 6), p + Vector2(-s * 0.7, s * 0.8) + Vector2(5, 6)]), Pal.SHADOW)
	for i in 3:
		var apex := p + Vector2(0, -s * 1.5 + i * s * 0.55)
		var w := s * (0.62 + 0.28 * i)
		var base := apex.y + s * 1.05
		var c := col.darkened(0.18 - i * 0.1)
		ci.draw_colored_polygon(PackedVector2Array([apex, Vector2(apex.x + w, base), Vector2(apex.x - w, base)]), c)
		ci.draw_colored_polygon(PackedVector2Array([apex, Vector2(apex.x, base), Vector2(apex.x - w, base)]), c.lightened(0.13))
	ci.draw_rect(Rect2(p + Vector2(-1.5, s * 0.55), Vector2(3, 5)), Color("4a3524"))


static func bush(ci: CanvasItem, p: Vector2, rad: float, col := Color("4c7a35")) -> void:
	Pal.pxc(ci, p + Vector2(2, 3), rad, Pal.SHADOW)
	Pal.pxc(ci, p, rad, col)
	Pal.pxc(ci, p + Vector2(-rad * 0.25, -rad * 0.3), rad * 0.5, col.lightened(0.15))


static func flowers(ci: CanvasItem, c: Vector2, rx: float, ry: float, seed_a: int, seed_b: int, n := 7) -> void:
	var cols := [Color("e76f51"), Color("f4d35e"), Color("f2e9f0"), Color("e28ab0"), Color("9a7bd0")]
	for i in n:
		var a := rnd(seed_a, seed_b, i * 3 + 1) * TAU
		var d := sqrt(rnd(seed_a, seed_b, i * 3 + 2))
		var q := c + Vector2(cos(a) * rx * d, sin(a) * ry * d)
		ci.draw_rect(Rect2(_snap(q), Vector2(3, 3)), cols[h(seed_a, seed_b, i * 3 + 3) % cols.size()])


# ---------- farm fields and dirt tracks ----------

static func field(ci: CanvasItem, city: City, x: int, y: int, r: Rect2, detail: bool) -> void:
	var px := x / 3
	var py := y / 4
	var kind := h(px, py) % 5
	var base: Color
	match kind:
		0: base = Color("b49d4c") if h(px, py, 2) % 2 == 0 else Color("a8984f") # wheat
		1: base = Color("84a042") # corn
		2: base = Color("8a6b45") # ploughed
		3: base = Color("8fa953") # pasture
		_: base = Color("6f9a44") # market garden
	ci.draw_rect(r, base)
	if not detail:
		return
	match kind:
		0:
			for i in 6:
				ci.draw_rect(Rect2(r.position + Vector2(0, 4 + i * 8), Vector2(TS, 2)), base.darkened(0.1) if i % 2 == 0 else base.lightened(0.07))
			for i in 9: # stalks
				var q := r.position + Vector2(3 + rnd(x, y, i) * 42, 3 + rnd(x, y, i + 20) * 42)
				ci.draw_rect(Rect2(_snap(q), Vector2(2, 5)), base.lightened(0.2))
		1:
			for i in 3:
				var ry := r.position.y + 8 + i * 16
				ci.draw_rect(Rect2(r.position.x, ry + 6, TS, 3), base.darkened(0.2))
				for k in 4:
					var cx := r.position.x + 6 + k * 12 + (i % 2) * 5
					Pal.pxc(ci, Vector2(cx, ry), 5, base.darkened(0.12))
					Pal.pxc(ci, Vector2(cx - 1, ry - 1), 3, base.lightened(0.16))
					ci.draw_rect(Rect2(cx - 1, ry - 7, 2, 4), Color("d6c25a")) # tassel
		2:
			for i in 6:
				ci.draw_rect(Rect2(r.position + Vector2(0, 1 + i * 8), Vector2(TS, 3)), base.darkened(0.2))
				ci.draw_rect(Rect2(r.position + Vector2(0, 4 + i * 8), Vector2(TS, 2)), base.lightened(0.12))
		3:
			for i in 14:
				var q := r.position + Vector2(rnd(x, y, i) * 45, rnd(x, y, i + 30) * 45)
				ci.draw_rect(Rect2(_snap(q), Vector2(3, 3)), base.lightened(0.14) if i % 3 else base.darkened(0.16))
			if h(x, y, 5) % 11 == 0:
				flowers(ci, r.position + Vector2(24, 24), 14, 10, x, y, 6)
		_:
			for i in 3:
				var ry := r.position.y + 8 + i * 16
				for k in 4:
					var cx := r.position.x + 6 + k * 12
					Pal.pxc(ci, Vector2(cx, ry), 4, base.darkened(0.15))
					Pal.pxc(ci, Vector2(cx - 1, ry - 1), 2, Color("a6cf6c"))
	# patch edges: a hedgerow where two crops meet, a fence post line where the field meets track, road or lot
	for d: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		var nt := _tile(city, x + d.x, y + d.y)
		if nt == City.WATER or nt == City.FOREST or nt == City.PIER:
			continue
		var edge: Rect2
		match d:
			Vector2i.RIGHT: edge = Rect2(r.end.x - 5, r.position.y, 5, TS)
			Vector2i.DOWN: edge = Rect2(r.position.x, r.end.y - 5, TS, 5)
			Vector2i.LEFT: edge = Rect2(r.position.x, r.position.y, 5, TS)
			_: edge = Rect2(r.position.x, r.position.y, TS, 5)
		if nt == City.FIELD:
			if d.x < 0 or d.y < 0:
				continue
			if h((x + d.x) / 3, (y + d.y) / 4) == h(px, py):
				continue
			ci.draw_rect(edge, Color("3f6b2a"))
			ci.draw_rect(Rect2(edge.position + (Vector2(0, 0) if d.x > 0 else Vector2(0, 0)), edge.size * Vector2(1.0, 1.0) - (Vector2(3, 0) if d.x > 0 else Vector2(0, 3))), Color("56873a"))
			for k in 5:
				var q := edge.position + (Vector2(0, 4 + k * 10) if d.x > 0 else Vector2(4 + k * 10, 0))
				ci.draw_rect(Rect2(q, Vector2(3, 3)), Color("7aa94c"))
		else:
			var fence_col := Color("d8d0bc")
			var horiz: bool = d.y != 0
			var pos: float = (r.end.y - 3 if d.y > 0 else r.position.y + 1) if horiz else (r.end.x - 3 if d.x > 0 else r.position.x + 1)
			if horiz:
				ci.draw_rect(Rect2(r.position.x, pos, TS, 2), fence_col)
				for k in 5:
					ci.draw_rect(Rect2(r.position.x + 2 + k * 12, pos - 2, 3, 6), Color("8a6a45"))
			else:
				ci.draw_rect(Rect2(pos, r.position.y, 2, TS), fence_col)
				for k in 5:
					ci.draw_rect(Rect2(pos - 2, r.position.y + 2 + k * 12, 6, 3), Color("8a6a45"))


## A farm track: two wheel ruts with grass between, weeds along the verge and the odd puddle.
static func dirt(ci: CanvasItem, city: City, x: int, y: int, r: Rect2, detail: bool) -> void:
	var base := Color("8a6a45")
	ci.draw_rect(r, base)
	if not detail:
		return
	var horizontal := _tile(city, x - 1, y) == City.DIRT or _tile(city, x + 1, y) == City.DIRT
	var vertical := _tile(city, x, y - 1) == City.DIRT or _tile(city, x, y + 1) == City.DIRT
	var along_h := horizontal and not vertical
	for i in 9:
		var q := r.position + Vector2(rnd(x, y, i) * 45, rnd(x, y, i + 40) * 45)
		ci.draw_rect(Rect2(_snap(q), Vector2(3, 3)), base.darkened(0.14) if i % 2 == 0 else base.lightened(0.1))
	if along_h or not horizontal:
		var ruts := [r.position.y + 12, r.position.y + 33] if along_h else [r.position.x + 12, r.position.x + 33]
		for rp in ruts:
			if along_h:
				ci.draw_rect(Rect2(r.position.x, rp, TS, 4), base.darkened(0.3))
				ci.draw_rect(Rect2(r.position.x, rp + 4, TS, 1), base.lightened(0.14))
			else:
				ci.draw_rect(Rect2(rp, r.position.y, 4, TS), base.darkened(0.3))
				ci.draw_rect(Rect2(rp + 4, r.position.y, 1, TS), base.lightened(0.14))
		for k in 3: # grass down the middle
			var q := r.position + (Vector2(4 + k * 15 + rnd(x, y, k) * 8, 21 + rnd(x, y, k + 9) * 4) if along_h else Vector2(21 + rnd(x, y, k) * 4, 4 + k * 15 + rnd(x, y, k + 9) * 8))
			ci.draw_rect(Rect2(_snap(q), Vector2(3, 6)), Color("5f8a3a"))
	if h(x, y, 77) % 9 == 0:
		ci.draw_rect(Rect2(r.position + Vector2(14, 20), Vector2(18, 7)), Color("6d7f86"))
		ci.draw_rect(Rect2(r.position + Vector2(17, 20), Vector2(9, 2)), Color("a9bcc2"))


# ---------- forest, mountains ----------

static func in_ridge(x: int, y: int) -> bool:
	return x < RIDGE_ROWS or y < RIDGE_ROWS or x >= City.W - RIDGE_ROWS


static func forest_floor(ci: CanvasItem, x: int, y: int, r: Rect2, detail: bool) -> void:
	var base := GROVE.darkened(0.5)
	ci.draw_rect(r, base)
	if not detail:
		return
	for i in 6:
		var q := r.position + Vector2(rnd(x, y, i) * 45, rnd(x, y, i + 50) * 45)
		ci.draw_rect(Rect2(_snap(q), Vector2(3, 3)), base.lightened(0.2) if i % 2 == 0 else base.darkened(0.25))
	if h(x, y, 8) % 13 == 0: # a sunny clearing patch with ferns
		Pal.pxc(ci, r.position + Vector2(24, 26), 14, base.lightened(0.12))
	if h(x, y, 9) % 17 == 0:
		ci.draw_rect(Rect2(r.position + Vector2(18, 28), Vector2(3, 3)), Color("e8dfcf")) # mushroom
		ci.draw_rect(Rect2(r.position + Vector2(18, 25), Vector2(3, 3)), Color("c0392b"))


## Trees, drawn after every tile so a crown can overlap the next tile instead of being cut off by it.
static func canopy(ci: CanvasItem, city: City, tx0: int, tx1: int, ty0: int, ty1: int, detail: bool) -> void:
	for y in range(ty0, ty1 + 1):
		for x in range(tx0, tx1 + 1):
			if city.tiles[y][x] != City.FOREST:
				continue
			if not detail: # zoomed far out: one round crown per tile
				var cp := Vector2(x, y) * TS + Vector2(6 + rnd(x, y, 1) * 36, 6 + rnd(x, y, 2) * 36)
				ci.draw_circle(cp, 17.0 + rnd(x, y, 3) * 9.0, GROVE.lightened(rnd(x, y, 4) * 0.12 - 0.04))
				continue
			var ridge := in_ridge(x, y)
			var open := [_tile(city, x - 1, y) != City.FOREST, _tile(city, x + 1, y) != City.FOREST, _tile(city, x, y - 1) != City.FOREST, _tile(city, x, y + 1) != City.FOREST]
			var grove := rnd(x / 4, y / 4, 3) # groves of pine and groves of oak
			for i in (1 if ridge else 2):
				var p := Vector2(x, y) * TS + Vector2(8 + rnd(x, y, i * 7) * 32, 10 + rnd(x, y, i * 7 + 1) * 30)
				if open[0]: p.x = maxf(p.x, x * TS + 14)
				if open[1]: p.x = minf(p.x, x * TS + 34)
				if open[2]: p.y = maxf(p.y, y * TS + 18)
				if open[3]: p.y = minf(p.y, y * TS + 30)
				p = _snap(p)
				var big := i == 0
				if (grove + rnd(x, y, i + 90) * 0.5) > 0.62:
					oak(ci, p, (14.0 if big else 9.0) + rnd(x, y, i + 11) * 3.0, Color("3f6b2a") if big else Color("4c7a35"))
				else:
					pine(ci, p, (13.0 if big else 9.0) + rnd(x, y, i + 12) * 3.0, Color("2f5a2c") if (x + y) % 3 else Color("3a6a3a"))
			if not ridge and open.has(true) and h(x, y, 41) % 3 == 0: # undergrowth on the edge of the woods
				bush(ci, Vector2(x, y) * TS + Vector2(10 + rnd(x, y, 5) * 28, 10 + rnd(x, y, 6) * 28), 7, Color("4f7d3a"))


static func _peak(ci: CanvasItem, base: Vector2, w: float, ht: float, tone: float, seed_i: int) -> void:
	var rock := Color("7c7a78").darkened(tone * 0.35)
	ci.draw_rect(Rect2(base + Vector2(-w * 0.5 - 6, -4), Vector2(w + 12, 14)), GROVE.darkened(0.5)) # the forest at its foot
	var apex := base + Vector2(rnd(seed_i, 1) * w * 0.25 - w * 0.12, -ht)
	var l := base + Vector2(-w * 0.5, 0)
	var rr := base + Vector2(w * 0.5, 0)
	var mid := base + Vector2(rnd(seed_i, 2) * w * 0.2 - w * 0.1, 0)
	ci.draw_colored_polygon(PackedVector2Array([apex + Vector2(8, 10), rr + Vector2(14, 8), l + Vector2(8, 8)]), Pal.SHADOW)
	ci.draw_colored_polygon(PackedVector2Array([apex, mid, l]), rock.lightened(0.16))
	ci.draw_colored_polygon(PackedVector2Array([apex, rr, mid]), rock.darkened(0.2))
	for k in 2: # gullies running down the faces
		var gx := lerpf(-0.25, 0.3, k) * w
		ci.draw_line(apex + Vector2(0, ht * 0.25), base + Vector2(gx, 0), rock.darkened(0.3), 2.0)
	if ht > 62.0: # snow cap with a ragged edge
		var f := 0.34
		var sa := apex
		var sl := apex.lerp(l, f)
		var sr := apex.lerp(rr, f)
		var sm := apex.lerp(mid, f + 0.1)
		ci.draw_colored_polygon(PackedVector2Array([sa, sm, sl + Vector2(0, 3)]), Color("f4f1ea"))
		ci.draw_colored_polygon(PackedVector2Array([sa, sr + Vector2(0, 2), sm]), Color("c6d2dc"))
		ci.draw_colored_polygon(PackedVector2Array([sl + Vector2(0, 3), sm, sl.lerp(sm, 0.5) + Vector2(0, 9)]), Color("f4f1ea"))


## The mountains along the north, west and east edges: two rows of peaks behind the forest margin, running a few
## tiles beyond the map so zooming out never shows a bare edge. The harbor side stays open water.
static func ridge(ci: CanvasItem, city: City, vr: Rect2) -> void:
	var wmax := City.W * TS
	var hmax := (City.BH * City.BLOCK) * TS
	var out := RIDGE_OUT * TS
	var peaks: Array = []
	# north: along x, west: along y, east: along y
	for side in 3:
		var span: float = wmax + out * 2.0 if side == 0 else hmax + out
		var s := -out
		var i := 0
		while s < span - (out if side == 0 else 0.0):
			for row in 2:
				var sd := side * 1000 + i * 2 + row
				var along := s + rnd(sd, 5) * 40.0 + row * 28.0
				var depth := (-out + 20.0 + rnd(sd, 6) * 20.0 if row == 0 else (RIDGE_ROWS * TS - 6.0 + rnd(sd, 7) * 6.0))
				var base: Vector2
				match side:
					0: base = Vector2(along, depth)
					1: base = Vector2(depth - TS * 0.2 - (0 if row == 0 else 0.0), along)
					_: base = Vector2(wmax + out - 20.0 - rnd(sd, 6) * 20.0 if row == 0 else wmax - RIDGE_ROWS * TS + 6.0 - rnd(sd, 7) * 6.0, along)
				if side == 1 and row == 0:
					base.x = -out + 20.0 + rnd(sd, 6) * 20.0
				var ht := (70.0 if row == 0 else 52.0) + pow(rnd(sd, 8), 1.6) * (90.0 if row == 0 else 60.0)
				if side != 0:
					base.x += (rnd(sd, 10) - 0.5) * 36.0
				var wd := (110.0 if row == 0 else 80.0) + rnd(sd, 9) * 70.0 + (40.0 if side != 0 else 0.0)
				var bb := Rect2(base - Vector2(wd * 0.6, ht + 10), Vector2(wd * 1.2, ht + 30))
				if not bb.intersects(vr):
					continue
				# only where the map beside it is forest (the west edge turns into water near Westport)
				var cx := clampi(floori(base.x / TS), 0, City.W - 1)
				var cy := clampi(floori(base.y / TS), 0, City.H - 1)
				if side != 0:
					cy = clampi(floori(base.y / TS), 0, City.H - 1)
				if _tile(city, cx, clampi(cy, 0, City.H - 1)) != City.FOREST and not (side == 0 and base.y < 0.0):
					if base.y > hmax - TS * 2.0 or _tile(city, cx, cy) == City.WATER:
						continue
				peaks.append({"b": base, "w": wd, "h": ht, "t": float(row), "s": sd})
			s += 56.0 if side == 0 else 78.0
			i += 1
	peaks.sort_custom(func(a, b): return a.b.y < b.b.y)
	for pk in peaks:
		_peak(ci, pk.b, pk.w, pk.h, pk.t, pk.s)
		var b: Vector2 = pk.b
		for k in 4: # pines at the foot
			pine(ci, _snap(b + Vector2(-pk.w * 0.45 + k * pk.w * 0.3 + rnd(pk.s, k) * 10, 6 + rnd(pk.s, k + 4) * 6)), 8.0 + rnd(pk.s, k + 8) * 3.0, Color("2f5a2c").darkened(0.15))


# ---------- shore ----------

static func water(ci: CanvasItem, city: City, x: int, y: int, r: Rect2, detail: bool) -> void:
	if not detail:
		return
	var deep := Pal.WATER.darkened(0.14)
	if h(x, y, 3) % 5 == 0:
		ci.draw_rect(Rect2(r.position + Vector2(6, 8), Vector2(36, 30)), Color(deep, 0.35))
	for i in 2:
		var wob := rnd(x, y, 20 + i) * 20.0
		ci.draw_rect(Rect2(r.position + Vector2(4 + wob, 12 + i * 22), Vector2(14, 2)), Pal.WATER.lightened(0.18))
	# the beach: sand where land meets water, foam on the lapping edge
	var dirs := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for d: Vector2i in dirs:
		var nt := _tile(city, x + d.x, y + d.y)
		if nt == City.WATER or nt == City.PIER or nt == -1:
			continue
		var horiz: bool = d.y != 0
		var strip: Rect2
		var foam: Rect2
		if horiz:
			strip = Rect2(r.position.x, r.position.y if d.y < 0 else r.end.y - 9, TS, 9)
			foam = Rect2(r.position.x, strip.position.y + (11 if d.y < 0 else -3), TS, 2)
		else:
			strip = Rect2(r.position.x if d.x < 0 else r.end.x - 9, r.position.y, 9, TS)
			foam = Rect2(strip.position.x + (11 if d.x < 0 else -3), r.position.y, 2, TS)
		var wet := nt == City.FOREST or nt == City.FIELD
		ci.draw_rect(strip, Color("8a7a55") if wet else SAND)
		ci.draw_rect(foam.grow(1.0), Color(Pal.WATER.lightened(0.28), 0.5))
		var k := 0
		while k < 4:
			var seg := Rect2(foam.position + (Vector2(k * 12 + rnd(x, y, k) * 4, 0) if horiz else Vector2(0, k * 12 + rnd(x, y, k) * 4)), Vector2(8, 2) if horiz else Vector2(2, 8))
			ci.draw_rect(seg, Color(1, 1, 1, 0.55))
			k += 1
		var edge_dir := Vector2(d)
		var on_land := strip.get_center() + edge_dir * 3.0
		if h(x, y, 31 + d.x * 3 + d.y * 7) % 3 == 0: # rocks
			ci.draw_rect(Rect2(_snap(on_land + (Vector2(rnd(x, y, 3) * 20 - 10, 0) if horiz else Vector2(0, rnd(x, y, 3) * 20 - 10))), Vector2(6, 4)), Color("7d7f80"))
		if wet and h(x, y, 61 + d.x + d.y * 5) % 2 == 0: # reeds
			for q in 3:
				var rp := strip.position + (Vector2(6 + q * 12, 0) if horiz else Vector2(0, 6 + q * 12))
				ci.draw_rect(Rect2(rp + (Vector2(0, 1) if horiz else Vector2(1, 0)), Vector2(2, 8) if horiz else Vector2(8, 2)), Color("5a8a3a"))
				ci.draw_rect(Rect2(rp + (Vector2(0, 0) if horiz else Vector2(-1, 0)), Vector2(3, 3)), Color("6b4a2a"))


# ---------- suburban lots ----------

## An empty lot in the suburbs: mown lawn, a shade tree, shrubs or a flower bed. Rural lots get long grass, wild flowers
## and the odd hay bale. Nothing is drawn near the winding streets or under a building.
static func lot(ci: CanvasItem, city: City, x: int, y: int, r: Rect2, detail: bool) -> void:
	if not detail:
		return
	var key := city.district_key(Vector2i(x / City.BLOCK, y / City.BLOCK))
	var lawn_d := key in LAWN_DISTRICTS
	if not lawn_d and not (key in RURAL_DISTRICTS):
		return
	if _covered(city).has(Vector2i(x, y)):
		return
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var nt := _tile(city, x + dx, y + dy)
			if nt == City.CURVE:
				return
	if lawn_d:
		for k in 2: # mowing stripes, continuous from tile to tile
			var sx := r.position.x + (k * 2 + (x % 2)) * 12.0
			ci.draw_rect(Rect2(sx - (x % 2) * 24.0 + 0.0, r.position.y, 12, TS), Color(1, 1, 0.75, 0.05))
	else:
		for i in 5:
			var q := r.position + Vector2(rnd(x, y, i) * 44, rnd(x, y, i + 60) * 40)
			ci.draw_rect(Rect2(_snap(q), Vector2(3, 7)), Color("6a8a38"))
			ci.draw_rect(Rect2(_snap(q) + Vector2(3, 3), Vector2(3, 5)), Color("a8b45a"))
	var roll := h(x, y, 100) % 100
	var c := r.position + Vector2(12 + rnd(x, y, 101) * 24, 14 + rnd(x, y, 102) * 22)
	if roll < 20:
		oak(ci, _snap(c), 11.0 + rnd(x, y, 103) * 5.0, Color("4a7a30") if lawn_d else Color("557f35"))
	elif roll < 28:
		pine(ci, _snap(c), 11.0, Color("2f5a2c"))
	elif roll < 38:
		bush(ci, _snap(c), 6.0)
		bush(ci, _snap(c + Vector2(10, 4)), 5.0, Color("56873a"))
		bush(ci, _snap(c + Vector2(-8, 6)), 5.0, Color("447035"))
	elif roll < 46 and lawn_d:
		Pal.pxc(ci, c, 8, Color("6b4f34"))
		flowers(ci, c, 7, 6, x, y, 6)
	elif roll < 52 and not lawn_d:
		Pal.pxc(ci, c + Vector2(3, 5), 9, Pal.SHADOW) # round hay bale
		Pal.pxc(ci, c, 9, Color("d4b655"))
		Pal.pxc(ci, c, 4, Color("b8993f"))
	elif roll < 58 and not lawn_d:
		flowers(ci, c, 12, 9, x, y, 6)


# ---------- gates ----------

## A road that ends in the woods: a boom gate across the lane, concrete blocks and cones beside it, a closed sign.
static func gate(ci: CanvasItem, city: City, g: Vector2i, vertical: bool, hwy: bool, font: Font) -> void:
	var r := Rect2(Vector2(g) * TS, Vector2(TS, TS))
	# gravel and verge beyond the boom
	var beyond := Rect2(r.position + (Vector2(0, -10) if vertical else Vector2(-10, 0)), Vector2(TS, 10) if vertical else Vector2(10, TS))
	ci.draw_rect(beyond, Color("6e6454"))
	for k in 4:
		ci.draw_rect(Rect2(beyond.position + (Vector2(4 + k * 11, 3 + (k % 2) * 3) if vertical else Vector2(3 + (k % 2) * 3, 4 + k * 11)), Vector2(3, 3)), Color("8c8272"))
	# concrete blocks at the lane edges
	var along := r.position.y + TS * 0.5 if vertical else r.position.x + TS * 0.5
	if vertical:
		ci.draw_rect(Rect2(r.position.x, along - 4, 7, 12), Color("a8a49a"))
		ci.draw_rect(Rect2(r.position.x, along - 4, 7, 3), Color("c8c4ba"))
		ci.draw_rect(Rect2(r.end.x - 7, along - 4, 7, 12), Color("a8a49a"))
		ci.draw_rect(Rect2(r.end.x - 7, along - 4, 7, 3), Color("c8c4ba"))
	else:
		ci.draw_rect(Rect2(along - 4, r.position.y, 12, 7), Color("a8a49a"))
		ci.draw_rect(Rect2(along - 4, r.position.y, 12, 3), Color("c8c4ba"))
		ci.draw_rect(Rect2(along - 4, r.end.y - 7, 12, 7), Color("a8a49a"))
		ci.draw_rect(Rect2(along - 4, r.end.y - 7, 12, 3), Color("c8c4ba"))
	# a cone and a warning sign on alternate tiles
	if (g.x + g.y) % 2 == 0:
		var cp := r.position + (Vector2(TS * 0.5, TS * 0.8) if vertical else Vector2(TS * 0.8, TS * 0.5))
		ci.draw_colored_polygon(PackedVector2Array([cp + Vector2(0, -7), cp + Vector2(5, 3), cp + Vector2(-5, 3)]), Color("ee6a1f"))
		ci.draw_rect(Rect2(cp + Vector2(-2, -2), Vector2(4, 2)), Color("f4ead5"))
	if not hwy:
		var sp := r.position + (Vector2(10, 4) if vertical else Vector2(4, 10))
		ci.draw_rect(Rect2(sp + Vector2(2, 2), Vector2(26, 12)), Pal.SHADOW)
		ci.draw_rect(Rect2(sp, Vector2(26, 12)), Color("c0392b"))
		ci.draw_rect(Rect2(sp, Vector2(26, 12)), Color("f4ead5"), false, 1.5)
		ci.draw_string(font, sp + Vector2(3, 10), "ROAD", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("f4ead5"))
