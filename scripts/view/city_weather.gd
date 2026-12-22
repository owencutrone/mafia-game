class_name CityWeather
extends RefCounted
## Drawing for weather and day events on the city map (rules in scripts/world/weather.gd).
## Everything takes the canvas item to draw on and the visible rect, and skips what is off screen.

const TS := 48.0
const PARADE_ROW := 10 + City.OYB * City.BLOCK # tile row of the street the parade uses (old-city row 10)
const PARADE_X0 := 3 + City.OXB * City.BLOCK # tiles
const PARADE_LEN := 52 # tiles
const MARKET_BLOCK := Vector2i(9 + City.OXB, 1 + City.OYB) # the Old Town park
const UNIFORMS := ["c0392b", "2a6fd6", "e9c46a", "2a9d8f"]
const FLOATS := ["e76f51", "f4a261", "2a9d8f", "c070ff", "ffd24a"]


## Cracks, patches and potholes: rougher districts have more of them.
static func road_wear(ci: CanvasItem, r: Rect2, x: int, y: int, wear: float) -> void:
	var h: int = ((x * 73856093) ^ (y * 19349663) ^ 0x5bd1) & 0xffff
	if float(h) / 65535.0 > wear:
		return
	var o := r.position + Vector2(6 + (h % 24), 6 + ((h >> 4) % 24))
	var dark := Color(0.12, 0.1, 0.09, 0.8)
	match h % 3:
		0: # crack
			ci.draw_line(o, o + Vector2(14, 5), dark, 2)
			ci.draw_line(o + Vector2(14, 5), o + Vector2(20, 14), dark, 2)
			ci.draw_line(o + Vector2(8, 2), o + Vector2(4, 12), dark, 1)
		1: # patched square of newer asphalt
			ci.draw_rect(Rect2(o, Vector2(15, 9)), Color(0.22, 0.2, 0.19, 0.9))
			ci.draw_rect(Rect2(o, Vector2(15, 9)), Color(0, 0, 0, 0.35), false, 1.0)
		_: # pothole
			Pal.pxc(ci, o + Vector2(6, 4), 6, dark)
			Pal.pxc(ci, o + Vector2(5, 3), 3, Color(0.05, 0.04, 0.04, 0.9))


static func puddles(ci: CanvasItem, r: Rect2, x: int, y: int, rain: float) -> void:
	ci.draw_rect(r, Color(0.16, 0.24, 0.36, 0.28 * rain)) # wet asphalt
	var h: int = ((x * 83492791) ^ (y * 2654435761)) & 0xffff
	if float(h) / 65535.0 < 0.3 * rain:
		var p := r.position + Vector2(6 + (h % 20), 8 + ((h >> 5) % 20))
		ci.draw_rect(Rect2(p, Vector2(18, 7)), Color(0.45, 0.6, 0.75, 0.45))
		ci.draw_rect(Rect2(p + Vector2(3, 1), Vector2(8, 2)), Color(0.85, 0.92, 1.0, 0.5))


## Lights smeared down the wet road.
static func reflection(ci: CanvasItem, p: Vector2, rain: float, night: float) -> void:
	for k in 4:
		ci.draw_rect(Rect2(p + Vector2(-2, 6 + k * 9), Vector2(4, 7)), Color(1, 0.85, 0.5, (0.22 - k * 0.045) * rain * night))


static func rain(ci: CanvasItem, vr: Rect2, t: float, zoom: float, amount: float) -> void:
	var n := int(220.0 * amount)
	var wdt := maxf(1.5, 1.5 / zoom)
	var len := 16.0 / zoom
	for i in n:
		var bx := fposmod(float(i) * 0.61803 * vr.size.x * 7.0, vr.size.x)
		var by := fposmod(float(i) * 0.41421 * vr.size.y * 11.0 + t * 700.0, vr.size.y)
		var p := vr.position + Vector2(bx, by)
		ci.draw_line(p, p + Vector2(-0.25, 1.0) * len, Color(0.78, 0.88, 1.0, 0.38), wdt)


static func fog(ci: CanvasItem, vr: Rect2, t: float, amount: float) -> void:
	ci.draw_rect(vr, Color(0.82, 0.76, 0.82, 0.32 * amount))
	for k in 6: # drifting banks
		var bw := vr.size.x * 0.7
		var x := vr.position.x + fposmod(float(k) * vr.size.x * 0.37 + t * 14.0, vr.size.x + bw) - bw
		var y := vr.position.y + (float(k) + 0.5) / 6.0 * vr.size.y
		ci.draw_rect(Rect2(x, y - vr.size.y * 0.05, bw, vr.size.y * 0.1), Color(0.95, 0.9, 0.95, 0.12 * amount))


## A building under construction: scaffold, a tower crane, cones and a barrier, a crew on weekdays.
static func construction(ci: CanvasItem, r: Rect2, t: float, working: bool, idx: int) -> void:
	var fence := Color("e9a23b")
	ci.draw_rect(r.grow(5), Color(0.1, 0.1, 0.1, 0.25))
	ci.draw_rect(r.grow(4), fence, false, 3.0)
	var x := r.position.x
	while x < r.end.x:
		ci.draw_line(Vector2(x, r.position.y), Vector2(x + 14, r.end.y), fence.darkened(0.2), 2)
		x += 28
	ci.draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, 6)), Color(0.55, 0.4, 0.22, 0.9)) # planks
	# crane: mast, boom, swinging hook
	var m := r.position + Vector2(r.size.x - 10, 10)
	Pal.box(ci, Rect2(m - Vector2(4, 4), Vector2(8, 8)), Color("e9a23b"), 52, false)
	var boom_y := m.y - 40.0
	ci.draw_rect(Rect2(m.x - 70, boom_y, 90, 5), Color("c0392b"))
	var hook := Vector2(m.x - 56 + sin(t * 0.8 + idx) * 10.0, boom_y + 5)
	ci.draw_line(hook, hook + Vector2(0, 30), Color(0.2, 0.2, 0.2), 1)
	ci.draw_rect(Rect2(hook + Vector2(-6, 30), Vector2(12, 8)), Color("2a9d8f"))
	# barrier and cones along the front
	var by := r.end.y + 20.0
	var bx := r.position.x
	var k := 0
	while bx < r.end.x - 8:
		ci.draw_rect(Rect2(bx, by, 14, 5), Color("f4ead5") if k % 2 == 0 else Color("e76f51"))
		bx += 14
		k += 1
	for cx in [r.position.x - 6, r.end.x + 2]:
		ci.draw_rect(Rect2(cx, by - 4, 6, 8), Color("ff7a2a"))
		ci.draw_rect(Rect2(cx, by - 1, 6, 2), Color.WHITE)
	if working:
		for w in 3:
			var wp := Vector2(r.position.x + 20 + w * 28 + sin(t * 1.5 + w) * 4.0, r.end.y - 14)
			Pal.pxc(ci, wp + Vector2(2, 3), 5, Pal.SHADOW)
			Pal.pxc(ci, wp, 5, Color("ff9a3c"))
			Pal.pxc(ci, wp + Vector2(0, -4), 3, Color("ffd24a")) # hard hat


static func parade_active_row_y() -> float:
	return PARADE_ROW * TS + TS / 2


static func parade(ci: CanvasItem, vr: Rect2, t: float) -> void:
	var y := parade_active_row_y()
	var x0 := PARADE_X0 * TS
	var length := PARADE_LEN * TS
	if not Rect2(x0 - 100, y - 90, length + 200, 180).intersects(vr):
		return
	# spectators on both curbs
	var xs := x0
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	while xs < x0 + length:
		for side in [-1.0, 1.0]:
			var p := Vector2(xs + rng.randf() * 10.0, y + side * (TS / 2 + 6.0))
			if vr.has_point(p) and rng.randf() < 0.8:
				var c := Color.from_hsv(rng.randf(), 0.55, 0.9)
				Pal.pxc(ci, p + Vector2(2, 3), 5, Pal.SHADOW)
				Pal.pxc(ci, p, 5, c)
				Pal.pxc(ci, p + Vector2(0, -4), 3, Color("e8c4a0"))
		xs += 19.0
	# the procession moves east along the street and loops back to the start
	var items := 6
	for i in items:
		var along := fposmod(float(i) * length / items + t * 34.0, length)
		var p := Vector2(x0 + along, y)
		if not vr.grow(90).has_point(p):
			continue
		var fade := clampf(minf(along, length - along) / 140.0, 0.0, 1.0)
		if i % 2 == 0: # marching band: 3 rows of 3
			for gx in 3:
				for gy in 3:
					var q := p + Vector2(gx * -14, (gy - 1) * 12)
					var bob := sin(t * 6.0 + gx + gy) * 1.5
					var u := Color(UNIFORMS[i % UNIFORMS.size()])
					Pal.pxc(ci, q + Vector2(2, 3 + bob), 5, Color(0, 0, 0, 0.17 * fade))
					Pal.pxc(ci, q + Vector2(0, bob), 5, Color(u, fade))
					Pal.pxc(ci, q + Vector2(0, -3 + bob), 3, Color("f4ead5", fade))
		else: # a float with balloons
			var col := Color(FLOATS[i % FLOATS.size()])
			var fr := Rect2(p - Vector2(40, 14), Vector2(80, 28))
			ci.draw_rect(Rect2(fr.position + Vector2(5, 14), fr.size), Color(0, 0, 0, 0.17 * fade))
			Pal.box(ci, fr, Color(col, fade), 8, false)
			ci.draw_rect(Rect2(fr.position + Vector2(8, 6), Vector2(64, 5)), Color("f4ead5", fade))
			for b in 3:
				var bp := fr.position + Vector2(14 + b * 26, -16 + sin(t * 2.0 + b) * 3.0)
				ci.draw_line(bp + Vector2(0, 6), fr.position + Vector2(14 + b * 26, 4), Color(1, 1, 1, 0.5 * fade), 1)
				Pal.pxc(ci, bp, 6, Color(Color.from_hsv(float(b) / 3.0 + 0.05, 0.7, 0.95), fade))


static func market(ci: CanvasItem, vr: Rect2, t: float) -> void:
	var o := Vector2(MARKET_BLOCK.x * City.BLOCK + 1, MARKET_BLOCK.y * City.BLOCK + 1) * TS
	if not Rect2(o - Vector2(20, 20), Vector2(4, 4) * TS + Vector2(40, 40)).intersects(vr):
		return
	var cols := ["e76f51", "2a9d8f", "e9c46a", "c070ff", "f4a261", "d4527e"]
	for i in 6:
		var sx := o.x + 20 + (i % 3) * 56
		var sy := o.y + 24 + (i / 3) * 90
		var rc := Rect2(sx, sy, 44, 24)
		ci.draw_rect(Rect2(rc.position + Vector2(5, 7), rc.size), Pal.SHADOW)
		ci.draw_rect(Rect2(rc.position + Vector2(0, 8), rc.size), Pal.side(Color(cols[i])))
		for k in 5: # striped awning
			ci.draw_rect(Rect2(rc.position.x + k * 9, rc.position.y, 9, 12), Color(cols[i]) if k % 2 == 0 else Color("f4ead5"))
		for k in 4: # crates of produce
			ci.draw_rect(Rect2(rc.position.x + 4 + k * 10, rc.position.y + 14, 8, 6), Color(["c0392b", "e9a23b", "6a9a3a", "8a4a8a"][(i + k) % 4]))
	for s in 9: # shoppers drifting between the stalls
		var p := o + Vector2(24 + fposmod(float(s) * 41.0 + t * (6.0 + s), 150.0), 52 + (s % 3) * 40 + sin(t + s) * 5.0)
		Pal.pxc(ci, p + Vector2(2, 3), 4, Pal.SHADOW)
		Pal.pxc(ci, p, 4, Color.from_hsv(float(s) * 0.13, 0.5, 0.85))
		Pal.pxc(ci, p + Vector2(0, -4), 3, Color("e8c4a0"))
