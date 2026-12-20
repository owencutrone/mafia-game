class_name CityAnim
extends RefCounted
## Small animated details on the city map: chimney smoke, street steam, flags, flickering shop signs,
## birds by day, boats and a ferry in the harbor. All culled to the visible rect `vr`.

const TS := 48.0


static func smoke(ci: CanvasItem, p: Vector2, t: float, seed_i: int) -> void:
	for k in 4:
		var age := fposmod(t * 0.3 + k * 0.25 + seed_i * 0.13, 1.0)
		var q := p + Vector2(sin(t * 0.7 + seed_i + k) * 3.0 + age * 14.0, -age * 34.0)
		Pal.pxc(ci, q, 3.0 + age * 5.0, Color(0.9, 0.9, 0.92, (1.0 - age) * 0.5))


static func steam(ci: CanvasItem, p: Vector2, t: float, seed_i: int) -> void:
	Pal.pxc(ci, p, 8, Color("2a2420")) # the grate
	Pal.pxc(ci, p, 5, Color("15110f"))
	for k in 5:
		var age := fposmod(t * 0.45 + k * 0.2 + seed_i * 0.37, 1.0)
		var q := p + Vector2(sin(t + k * 1.7 + seed_i) * 6.0 + age * 10.0, -age * 40.0)
		Pal.pxc(ci, q, 4.0 + age * 7.0, Color(1, 1, 1, (1.0 - age) * 0.4))


static func flag(ci: CanvasItem, base: Vector2, col: Color, t: float) -> void:
	ci.draw_rect(Rect2(base + Vector2(2, 3), Vector2(3, 6)), Pal.SHADOW)
	ci.draw_rect(Rect2(base + Vector2(0, -34), Vector2(3, 36)), Color("c9b79c"))
	for i in 6: # cloth in vertical strips that ripple
		var w := sin(t * 4.5 + i * 0.9 + base.x * 0.1) * 2.5
		ci.draw_rect(Rect2(base + Vector2(3 + i * 4, -33 + w), Vector2(4, 13)), col if i % 2 == 0 else col.lightened(0.12))
	ci.draw_rect(Rect2(base + Vector2(3, -33), Vector2(4, 13)), Color("f4ead5")) # canton


## A shop's neon OPEN sign: steady, with the odd stutter and blackout.
static func open_sign(ci: CanvasItem, r: Rect2, h: float, hash_f: float, t: float, night: float, lights: Array) -> void:
	var p := Vector2(r.position.x + r.size.x * 0.5 - 8, r.end.y + h - 8)
	var on := fposmod(t * 1.1 + hash_f * 9.0, 9.0) > 0.35
	if hash_f > 0.5:
		on = on and fposmod(t * 23.0 + hash_f * 5.0, 1.0) > 0.12 # a tube that buzzes
	var col := Color("ff4a4a") if hash_f < 0.5 else Color("5ad8ff")
	ci.draw_rect(Rect2(p, Vector2(16, 7)), Color(0.08, 0.06, 0.06))
	if on:
		ci.draw_rect(Rect2(p + Vector2(1, 1), Vector2(14, 5)), col.lightened(0.15 * night))
		if night > 0.2:
			lights.append({"p": p + Vector2(8, 4), "r": 34.0})
	else:
		ci.draw_rect(Rect2(p + Vector2(1, 1), Vector2(14, 5)), col.darkened(0.7))


static func birds(ci: CanvasItem, vr: Rect2, t: float, world_w: float) -> void:
	for f in 3:
		var fx := fposmod(t * (48.0 + f * 9.0) + f * 1100.0, world_w + 900.0) - 450.0
		var fy := (6.0 + f * 9.0) * TS + sin(t * 0.3 + f) * 60.0
		if not vr.grow(80).has_point(Vector2(fx, fy)):
			continue
		for k in 5:
			var p := Vector2(fx - k * 20.0, fy + sin(k * 1.7 + f) * 20.0 + k * 5.0)
			var w := sin(t * 11.0 + k * 1.3) * 4.0
			ci.draw_line(p + Vector2(15, 38), p + Vector2(21, 40), Color(0, 0, 0, 0.12), 2) # shadow far below
			ci.draw_line(p, p + Vector2(-7, -3 + w), Color("2a2420"), 2)
			ci.draw_line(p, p + Vector2(7, -3 + w), Color("2a2420"), 2)


## Where a boat in lane `d` sits at time `t`. Lanes inside the map's two harbor rows (y < land+3 tiles)
## ping-pong between the map's own water edges so they never sail over the meadow either side; the
## deeper lanes lie beyond the map, in open sea, and may cross the whole width.
static func boat_pos(d: Dictionary, t: float, world_w: float, land_h: float) -> Vector2:
	var y: float = d.y * TS + sin(t * 1.1 + d.off) * 3.0
	if d.y < land_h + 3.0:
		var lo := 60.0
		var len := world_w - 120.0
		var u := fposmod(absf(d.v) * t + d.off, len * 2.0)
		var x := lo + (u if u < len else len * 2.0 - u)
		return Vector2(x, y)
	return Vector2(fposmod(t * d.v + d.off, world_w + 700.0) - 350.0, y)


static func boat_dir(d: Dictionary, t: float, world_w: float, land_h: float) -> float:
	if d.y < land_h + 3.0:
		var len := world_w - 120.0
		var u := fposmod(absf(d.v) * t + d.off, len * 2.0)
		return 1.0 if (u < len) == (d.v > 0) else -1.0
	return 1.0 if d.v > 0 else -1.0


static func lanes(land_h: float) -> Array:
	return [
		{"kind": "ferry", "y": land_h + 1.5, "v": 26.0, "off": 200.0},
		{"kind": "tug", "y": land_h + 2.2, "v": -20.0, "off": 1800.0},
		{"kind": "sail", "y": land_h + 5.0, "v": 14.0, "off": 900.0},
		{"kind": "ferry", "y": land_h + 8.5, "v": -17.0, "off": 3000.0},
		{"kind": "sail", "y": land_h + 11.0, "v": -11.0, "off": 500.0},
	]


## Moving boats on the bay: a ferry, a tug and a sailboat, each with a wake.
static func boats(ci: CanvasItem, vr: Rect2, t: float, world_w: float, land_h: float) -> void:
	for d in lanes(land_h):
		var p := boat_pos(d, t, world_w, land_h)
		if not vr.grow(120).has_point(p):
			continue
		var dir := boat_dir(d, t, world_w, land_h)
		for k in 4: # wake
			ci.draw_rect(Rect2(p + Vector2(-dir * (26 + k * 14), -3 + k * 1.5 * (1 if k % 2 == 0 else -1)), Vector2(10, 2)), Color(1, 1, 1, 0.45 - k * 0.1))
		match d.kind:
			"ferry":
				ci.draw_rect(Rect2(p + Vector2(-30 + 4, -8 + 6), Vector2(66, 18)), Color(0, 0, 0, 0.17))
				ci.draw_rect(Rect2(p + Vector2(-32, -9 + 4), Vector2(66, 18)), Color("264653"))
				ci.draw_rect(Rect2(p + Vector2(-32, -9), Vector2(66, 18)), Color("f4ead5"))
				ci.draw_rect(Rect2(p + Vector2(-26, -5), Vector2(40, 8)), Color("2a9d8f"))
				Pal.box(ci, Rect2(p + Vector2(-8, -6), Vector2(20, 10)), Color("e9c46a"), 5, false)
				ci.draw_rect(Rect2(p + Vector2(dir * 22 - 3, -4), Vector2(6, 8)), Color("e76f51"))
			"tug":
				ci.draw_rect(Rect2(p + Vector2(-17, -4), Vector2(36, 14)), Color(0, 0, 0, 0.17))
				ci.draw_rect(Rect2(p + Vector2(-18, -7 + 3), Vector2(34, 14)), Color("5a1d14"))
				ci.draw_rect(Rect2(p + Vector2(-18, -7), Vector2(34, 14)), Color("c0392b"))
				Pal.box(ci, Rect2(p + Vector2(-5, -5), Vector2(11, 9)), Color("f4ead5"), 5, false)
				Pal.pxc(ci, p + Vector2(-dir * 8, -12 - fposmod(t * 8.0, 10.0)), 3, Color(0.6, 0.6, 0.6, 0.4))
			_:
				ci.draw_rect(Rect2(p + Vector2(-14, -3), Vector2(30, 10)), Color(0, 0, 0, 0.17))
				ci.draw_rect(Rect2(p + Vector2(-15, -5 + 3), Vector2(30, 10)), Color("6a4528"))
				ci.draw_rect(Rect2(p + Vector2(-15, -5), Vector2(30, 10)), Color("c9b79c"))
				ci.draw_rect(Rect2(p + Vector2(-1, -16), Vector2(2, 16)), Color("3b2417"))
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(2, -16), p + Vector2(2, -2), p + Vector2(dir * 14 + 2, -4)]), Color("f4ead5"))
