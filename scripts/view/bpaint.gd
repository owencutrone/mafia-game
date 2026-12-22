class_name BPaint
extends RefCounted
## A tiny pixel-art brush for buildings. Paints one building into two images, once: `img` is how it looks
## by day, `lit` is everything that shines after dark (windows, neon, lamps). Units are map pixels with
## (0, 0) at the top-left of the building's lot; the canvas ends at the lot's edge, so nothing painted
## here can ever hang over a road. Light comes from the top left.

const S := 2 # image pixels per map pixel: crisp when zoomed in, smooth when zoomed out
const WARM := Color("ffd27a")
const INK := Color("1d1418")
const CREAM := Color("f4ead5")
const GOLD := Color("e2b64c")

var w := 0.0
var h := 0.0
var img: Image
var lit: Image
var rng := RandomNumberGenerator.new()
var glows: Array[Dictionary] = [] # {p, r, c}: soft light pools at night
var anim: Array[Dictionary] = [] # small moving bits, drawn live by Exteriors
var sign_box := Rect2() # where the name goes
var sign_fg := CREAM


func _init(size: Vector2i, seed_value: int) -> void:
	w = size.x
	h = size.y
	img = Image.create(size.x * S, size.y * S, false, Image.FORMAT_RGBA8)
	lit = Image.create(size.x * S, size.y * S, false, Image.FORMAT_RGBA8)
	rng.seed = seed_value


static func _ri(x: float, y: float, ww: float, hh: float) -> Rect2i:
	var a := Vector2i(roundi(x * S), roundi(y * S))
	return Rect2i(a, Vector2i(roundi((x + ww) * S), roundi((y + hh) * S)) - a)


func _put(to: Image, x: float, y: float, ww: float, hh: float, c: Color) -> void:
	var q := _ri(x, y, ww, hh).intersection(Rect2i(Vector2i.ZERO, to.get_size()))
	if q.size.x <= 0 or q.size.y <= 0:
		return
	if c.a >= 0.99:
		to.fill_rect(q, c)
		return
	var s := Image.create(q.size.x, q.size.y, false, Image.FORMAT_RGBA8)
	s.fill(c)
	to.blend_rect(s, Rect2i(Vector2i.ZERO, q.size), q.position)


# ---------- shapes ----------
func r(x: float, y: float, ww: float, hh: float, c: Color) -> void:
	_put(img, x, y, ww, hh, c)


## Shines at night only.
func l(x: float, y: float, ww: float, hh: float, c: Color) -> void:
	_put(lit, x, y, ww, hh, c)


func both(x: float, y: float, ww: float, hh: float, c: Color) -> void:
	r(x, y, ww, hh, c)
	l(x, y, ww, hh, c)


## Hides anything behind that would otherwise shine through a solid shape in front.
func dark(x: float, y: float, ww: float, hh: float) -> void:
	var q := _ri(x, y, ww, hh).intersection(Rect2i(Vector2i.ZERO, lit.get_size()))
	if q.size.x > 0 and q.size.y > 0:
		lit.fill_rect(q, Color(0, 0, 0, 0))


func vg(x: float, y: float, ww: float, hh: float, top: Color, bottom: Color) -> void:
	var n := maxi(1, int(hh / 2.0))
	for i in n:
		r(x, y + hh * i / n, ww, hh / n, top.lerp(bottom, (i + 0.5) / n))


func frame(x: float, y: float, ww: float, hh: float, c: Color, t := 1.0) -> void:
	r(x, y, ww, t, c)
	r(x, y + hh - t, ww, t, c)
	r(x, y, t, hh, c)
	r(x + ww - t, y, t, hh, c)


func shade(x: float, y: float, ww: float, hh: float, a: float) -> void:
	r(x, y, ww, hh, Color(0.07, 0.03, 0.12, a))


func ell(cx: float, cy: float, rx: float, ry: float, c: Color, on_lit := false) -> void:
	var y := -ry
	while y < ry:
		var k := (y + 0.25) / ry
		var hw := rx * sqrt(maxf(1.0 - k * k, 0.0))
		_put(lit if on_lit else img, cx - hw, cy + y, hw * 2.0, 0.5, c)
		y += 0.5


func poly(pts: Array[Vector2], c: Color, on_lit := false) -> void:
	var y0 := INF
	var y1 := -INF
	for p in pts:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	var y := snappedf(y0, 0.5)
	while y < y1:
		var xs: Array[float] = []
		var yy := y + 0.25
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			if (a.y <= yy) != (b.y <= yy):
				xs.append(a.x + (yy - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		for i in range(0, xs.size() - 1, 2):
			_put(lit if on_lit else img, xs[i], y, xs[i + 1] - xs[i], 0.5, c)
		y += 0.5


func line(a: Vector2, b: Vector2, t: float, c: Color, on_lit := false) -> void:
	var n := (b - a).normalized().orthogonal() * t * 0.5
	poly([a + n, b + n, b - n, a - n] as Array[Vector2], c, on_lit)


# ---------- materials ----------
func speck(x: float, y: float, ww: float, hh: float, c: Color, density := 0.05) -> void:
	for i in int(ww * hh * density):
		r(x + floorf(rng.randf() * (ww - 1.0)), y + floorf(rng.randf() * (hh - 1.0)), 1, 1, c)


func brick(x: float, y: float, ww: float, hh: float, c: Color, bw := 6.0, bh := 3.0) -> void:
	r(x, y, ww, hh, c.darkened(0.2))
	var row := 0
	var yy := y
	while yy < y + hh:
		var xx := x - (bw * 0.5 if row % 2 == 1 else 0.0)
		while xx < x + ww:
			var a := maxf(xx, x)
			var e := minf(xx + bw - 0.5, x + ww)
			if e > a:
				var v := rng.randf_range(-0.07, 0.07)
				r(a, yy, e - a, minf(bh - 0.5, y + hh - yy), c.lightened(v) if v > 0 else c.darkened(-v))
			xx += bw
		yy += bh
		row += 1


func planks(x: float, y: float, ww: float, hh: float, c: Color, step := 3.0) -> void:
	r(x, y, ww, hh, c)
	var yy := y
	while yy < y + hh:
		r(x, yy, ww, 0.5, c.lightened(0.18))
		r(x, minf(yy + step - 0.5, y + hh - 0.5), ww, 0.5, c.darkened(0.25))
		yy += step


func ribs(x: float, y: float, ww: float, hh: float, c: Color, step := 4.0) -> void:
	r(x, y, ww, hh, c)
	var xx := x
	while xx < x + ww:
		r(xx, y, minf(1.0, x + ww - xx), hh, c.lightened(0.16))
		if xx + step - 1 < x + ww:
			r(xx + step - 1, y, 1, hh, c.darkened(0.2))
		xx += step


func shingles(x: float, y: float, ww: float, hh: float, c: Color) -> void:
	r(x, y, ww, hh, c)
	var row := 0
	var yy := y
	while yy < y + hh:
		r(x, yy + 2.5, ww, minf(0.5, maxf(0.0, y + hh - yy - 2.5)), c.darkened(0.28))
		var xx := x + (2.0 if row % 2 == 0 else 4.0)
		while xx < x + ww:
			r(xx, yy, 0.5, minf(2.5, y + hh - yy), c.darkened(0.18))
			if rng.randf() < 0.14:
				r(xx + 0.5, yy, minf(3.5, x + ww - xx - 0.5), minf(2.5, y + hh - yy), c.lightened(0.09))
			xx += 4.0
		yy += 3.0
		row += 1


func pavers(x: float, y: float, ww: float, hh: float, c: Color, step := 8.0) -> void:
	r(x, y, ww, hh, c)
	var xx := x
	while xx < x + ww:
		var yy := y
		while yy < y + hh:
			if rng.randf() < 0.3:
				r(xx, yy, minf(step, x + ww - xx), minf(step, y + hh - yy), c.lightened(0.05) if rng.randf() < 0.5 else c.darkened(0.05))
			yy += step
		r(xx, y, 0.5, hh, c.darkened(0.14))
		xx += step
	var y2 := y
	while y2 < y + hh:
		r(x, y2, ww, 0.5, c.darkened(0.14))
		y2 += step


func lawn(x: float, y: float, ww: float, hh: float, c := Color("6d8f3c")) -> void:
	r(x, y, ww, hh, c)
	speck(x, y, ww, hh, c.lightened(0.12), 0.03)
	speck(x, y, ww, hh, c.darkened(0.14), 0.03)


## Grass tufts only: the district's own ground shows through, so the lot has no visible edge.
func meadow() -> void:
	speck(2, 2, w - 4, h - 4, Color(0.85, 0.95, 0.5, 0.3), 0.012)
	speck(2, 2, w - 4, h - 4, Color(0.1, 0.25, 0.05, 0.3), 0.012)


# ---------- building parts ----------
## A flat roof seen from above: gravel, a raised parapet that catches the light, and an inner shadow.
func roof(x: float, y: float, ww: float, hh: float, c: Color, rim: Color) -> void:
	r(x, y, ww, hh, INK)
	r(x + 1, y + 1, ww - 2, hh - 2, rim)
	r(x + 1, y + 1, ww - 2, 1, rim.lightened(0.3))
	r(x + 1, y + 1, 1, hh - 2, rim.lightened(0.2))
	r(x + ww - 2, y + 1, 1, hh - 2, rim.darkened(0.2))
	r(x + 4, y + 4, ww - 8, hh - 7, c)
	speck(x + 4, y + 4, ww - 8, hh - 7, c.lightened(0.1), 0.03)
	speck(x + 4, y + 4, ww - 8, hh - 7, c.darkened(0.12), 0.03)
	shade(x + 4, y + 4, ww - 8, 2, 0.28)
	shade(x + 4, y + 6, 2, hh - 9, 0.2)


## The finishing pass on a front wall: outline, sunlit left edge, shaded right edge, shadow under the
## eaves and grime at the pavement. Paint the wall material first.
func wall_finish(x: float, y: float, ww: float, hh: float, eaves := 3.0) -> void:
	shade(x, y, ww, eaves, 0.34)
	shade(x, y + eaves, ww, eaves * 0.7, 0.14)
	r(x + 1, y, 1, hh, Color(1, 0.95, 0.8, 0.2))
	shade(x + ww - 3, y, 2, hh, 0.2)
	shade(x, y + hh - 3, ww, 2, 0.16)
	r(x, y, 1, hh, INK)
	r(x + ww - 1, y, 1, hh, INK)
	r(x, y + hh - 1, ww, 1, INK)


func cornice(x: float, y: float, ww: float, c: Color, dentils := true) -> void:
	r(x, y, ww, 4, c)
	r(x, y, ww, 1, c.lightened(0.35))
	r(x, y + 3, ww, 1, c.darkened(0.35))
	if dentils:
		var xx := x + 1
		while xx < x + ww - 2:
			r(xx, y + 4, 2, 1.5, c.darkened(0.08))
			xx += 4
	shade(x, y + 4, ww, 2, 0.22)


## One window. p_lit = chance somebody left the light on.
func win(x: float, y: float, ww: float, hh: float, trim: Color, p_lit := 0.5, mull := 1, glass := Color("33475a")) -> void:
	r(x - 1, y - 1, ww + 2, hh + 2, trim)
	r(x - 1, y - 1, ww + 2, 0.5, trim.lightened(0.3))
	vg(x, y, ww, hh, glass.lightened(0.24), glass.darkened(0.2))
	r(x, y, ww, 0.5, INK.lerp(glass, 0.3))
	if ww >= 4:
		poly([Vector2(x + ww * 0.55, y), Vector2(x + ww * 0.85, y), Vector2(x + ww * 0.35, y + hh), Vector2(x + ww * 0.05, y + hh)] as Array[Vector2], Color(1, 1, 1, 0.16))
	dark(x - 1, y - 1, ww + 2, hh + 2)
	if rng.randf() < p_lit:
		var c := WARM.lerp(Color("ffb45a"), rng.randf()) if rng.randf() < 0.85 else Color("a8dcff")
		l(x, y, ww, hh, c)
		if hh >= 5 and rng.randf() < 0.45: # a half-drawn blind
			l(x, y, ww, hh * 0.35, c.darkened(0.35))
		if ww >= 6 and rng.randf() < 0.3: # somebody is home
			l(x + ww * 0.55, y + hh * 0.4, 2, hh * 0.6, c.darkened(0.6))
	for i in mull:
		var mx := x + ww * (i + 1) / (mull + 1.0) - 0.25
		r(mx, y, 0.5, hh, trim)
		dark(mx, y, 0.5, hh)
	r(x - 1.5, y + hh + 0.5, ww + 3, 1, trim.lightened(0.15))
	shade(x - 1, y + hh + 1.5, ww + 2, 1, 0.22)


func win_grid(x: float, y: float, ww: float, hh: float, cols: int, rows: int, sz: Vector2, trim: Color, p_lit := 0.5, mull := 1) -> void:
	for j in rows:
		for i in cols:
			var cx := x + ww * (i + 0.5) / cols
			var cy := y + hh * (j + 0.5) / rows
			win(roundf(cx - sz.x / 2), roundf(cy - sz.y / 2), sz.x, sz.y, trim, p_lit, mull)


## Big plate-glass shop window with something on show and a warm interior.
func shopfront(x: float, y: float, ww: float, hh: float, trim: Color, goods: Array, glow := WARM) -> void:
	r(x - 1, y - 1, ww + 2, hh + 2, trim)
	r(x - 1, y - 1, ww + 2, 0.5, trim.lightened(0.35))
	var inside := Color("5a4030").lerp(glow, 0.22)
	vg(x, y, ww, hh, inside.darkened(0.25), inside)
	dark(x - 1, y - 1, ww + 2, hh + 2)
	l(x, y, ww, hh, glow.darkened(0.3))
	l(x, y, ww, 1.5, glow)
	var gx := x + 1.5
	var i := 0
	while goods.size() > 0 and gx < x + ww - 2:
		var c: Color = goods[i % goods.size()]
		var gw := 2.0 + (i * 7 % 3)
		var gh := minf(hh * 0.55, 2.5 + (i * 5 % 4))
		if gx + gw > x + ww - 1:
			break
		r(gx, y + hh - gh, gw, gh, c)
		r(gx, y + hh - gh, gw, 0.5, c.lightened(0.3))
		l(gx, y + hh - gh, gw, gh, c.lerp(glow, 0.35))
		gx += gw + 1.0
		i += 1
	poly([Vector2(x + ww * 0.2, y), Vector2(x + ww * 0.32, y), Vector2(x + ww * 0.18, y + hh), Vector2(x + ww * 0.06, y + hh)] as Array[Vector2], Color(1, 1, 1, 0.2))
	poly([Vector2(x + ww * 0.75, y), Vector2(x + ww * 0.8, y), Vector2(x + ww * 0.66, y + hh), Vector2(x + ww * 0.61, y + hh)] as Array[Vector2], Color(1, 1, 1, 0.16))
	glows.append({"p": Vector2(x + ww / 2, y + hh + 3), "r": clampf(ww * 0.5, 14.0, 30.0), "c": glow})


func door(x: float, y: float, ww: float, hh: float, c: Color, trim: Color, glass := true) -> void:
	r(x - 1.5, y - 1.5, ww + 3, hh + 1.5, trim)
	r(x - 1.5, y - 1.5, ww + 3, 0.5, trim.lightened(0.35))
	r(x, y, ww, hh, c)
	r(x, y, 0.5, hh, c.lightened(0.25))
	dark(x - 1.5, y - 1.5, ww + 3, hh + 1.5)
	var leaves := 2 if ww >= 9 else 1
	var lw := ww / leaves
	for i in leaves:
		var dx := x + i * lw
		if glass:
			r(dx + 1.5, y + 1.5, lw - 3, hh * 0.5, Color("c98a3a"))
			l(dx + 1.5, y + 1.5, lw - 3, hh * 0.5, WARM)
		else:
			frame(dx + 1.5, y + 1.5, lw - 3, hh * 0.4, c.darkened(0.3), 0.5)
			frame(dx + 1.5, y + hh * 0.55, lw - 3, hh * 0.35, c.darkened(0.3), 0.5)
		r(dx + (lw - 1.5 if i == 0 else 1.0), y + hh * 0.6, 0.5, 1.5, GOLD)
	if leaves == 2:
		r(x + lw - 0.25, y, 0.5, hh, c.darkened(0.45))
	glows.append({"p": Vector2(x + ww / 2, y + hh), "r": 18.0, "c": WARM})


## A cloth awning: slanted stripes, bright top, scalloped hem and the shadow it throws on the wall.
func awning(x: float, y: float, ww: float, hh: float, c1: Color, c2: Color, stripe := 5.0) -> void:
	shade(x, y + hh, ww, 4, 0.3)
	dark(x - 1, y - 1, ww + 2, hh + 2)
	r(x - 1, y - 1, ww + 2, hh + 1, INK)
	var n := maxi(2, roundi(ww / stripe))
	var sw := ww / n
	for i in n:
		var c := c1 if i % 2 == 0 else c2
		vg(x + i * sw, y, sw, hh, c.lightened(0.14), c.darkened(0.12))
		r(x + i * sw, y + hh - 0.5, sw, 1.5, c.darkened(0.22))
		r(x + i * sw + 0.5, y + hh + 1, sw - 1, 0.5, c.darkened(0.3))
	r(x, y, ww, 0.5, Color(1, 1, 1, 0.45))


func column(x: float, y: float, ww: float, hh: float, c := CREAM) -> void:
	dark(x - 1, y, ww + 2, hh)
	shade(x + ww, y + 2, 2, hh - 2, 0.3)
	r(x, y, ww, hh, c)
	r(x, y, 1, hh, c.lightened(0.4))
	r(x + ww - 1.5, y, 1.5, hh, c.darkened(0.26))
	r(x + ww * 0.45, y + 2, 0.5, hh - 4, c.darkened(0.14))
	r(x - 1, y, ww + 2, 2, c.lightened(0.15))
	r(x - 1, y + 2, ww + 2, 0.5, c.darkened(0.3))
	r(x - 1, y + hh - 2, ww + 2, 2, c.darkened(0.1))


func pediment(cx: float, y: float, ww: float, hh: float, c := CREAM) -> void:
	poly([Vector2(cx - ww / 2 - 2, y + hh), Vector2(cx, y - 1), Vector2(cx + ww / 2 + 2, y + hh)] as Array[Vector2], INK)
	poly([Vector2(cx - ww / 2, y + hh), Vector2(cx, y + 0.5), Vector2(cx + ww / 2, y + hh)] as Array[Vector2], c)
	poly([Vector2(cx - ww / 2 + 7, y + hh - 1), Vector2(cx, y + 4), Vector2(cx + ww / 2 - 7, y + hh - 1)] as Array[Vector2], c.darkened(0.2))
	line(Vector2(cx - ww / 2, y + hh), Vector2(cx, y + 0.5), 1, c.lightened(0.35))


func steps(x: float, y: float, ww: float, n: int, c := Color("cfc3a8"), d := 2.0) -> void:
	for i in n:
		r(x - i * 1.5, y + i * d, ww + i * 3.0, d, c.darkened(0.04 * i))
		r(x - i * 1.5, y + i * d, ww + i * 3.0, 0.5, c.lightened(0.3))
		r(x - i * 1.5, y + i * d + d - 0.5, ww + i * 3.0, 0.5, c.darkened(0.3))


func sconce(x: float, y: float, c := WARM) -> void:
	r(x - 1, y - 1, 2, 3, INK)
	both(x - 1, y - 0.5, 2, 2, c)
	glows.append({"p": Vector2(x, y), "r": 11.0, "c": c})


func neon(x: float, y: float, ww: float, hh: float, c: Color) -> void:
	r(x, y, ww, hh, c.darkened(0.12))
	r(x, y, ww, maxf(0.5, hh * 0.4), c.lightened(0.4))
	l(x - 1, y - 1, ww + 2, hh + 2, Color(c, 0.35))
	l(x, y, ww, hh, c.lightened(0.45))


func neon_line(a: Vector2, b: Vector2, t: float, c: Color) -> void:
	line(a, b, t, c.darkened(0.05))
	line(a, b, t + 2.0, Color(c, 0.35), true)
	line(a, b, t, c.lightened(0.45), true)


## The board the building's name is written on. Text is drawn live on top (see Exteriors).
func board(x: float, y: float, ww: float, hh: float, bg: Color, rim: Color, fg := CREAM) -> void:
	shade(x + 2, y + 3, ww, hh, 0.35)
	dark(x - 1, y - 1, ww + 2, hh + 2)
	r(x - 1, y - 1, ww + 2, hh + 2, INK)
	r(x, y, ww, hh, rim)
	r(x, y, ww, 0.5, rim.lightened(0.4))
	vg(x + 1.5, y + 1.5, ww - 3, hh - 3, bg.lightened(0.08), bg.darkened(0.12))
	sign_box = Rect2(x + 2, y + 1.5, ww - 4, hh - 3)
	sign_fg = fg


func bulbs(a: Vector2, b: Vector2, n: int, c := Color("fff1a8")) -> void:
	anim.append({"k": "bulbs", "a": a, "b": b, "n": n, "c": c})


# ---------- roof and street furniture ----------
func hvac(x: float, y: float, ww := 10.0, hh := 7.0) -> void:
	var c := Color("b9b8b0")
	shade(x + 2, y + 3, ww, hh + 2, 0.3)
	r(x, y, ww, hh + 3, c.darkened(0.42))
	r(x, y, ww, hh, c)
	r(x, y, ww, 0.5, c.lightened(0.4))
	ell(x + ww / 2, y + hh / 2, hh * 0.36, hh * 0.36, c.darkened(0.45))
	r(x + ww / 2 - hh * 0.3, y + hh / 2 - 0.25, hh * 0.6, 0.5, c)
	r(x + ww / 2 - 0.25, y + hh / 2 - hh * 0.3, 0.5, hh * 0.6, c)


func vent(x: float, y: float) -> void:
	shade(x + 1, y + 2, 4, 4, 0.3)
	r(x, y, 4, 5, Color("6a6a70"))
	r(x, y, 4, 2.5, Color("a8a8ac"))
	r(x + 0.5, y + 0.5, 3, 1.5, Color("3a3a40"))


func tank(x: float, y: float, rad := 8.0) -> void:
	var c := Color("8a6242")
	ell(x + 3, y + 7, rad, rad * 0.8, Color(0.07, 0.03, 0.12, 0.3))
	r(x - rad, y - 1, rad * 2, rad * 0.9, c.darkened(0.3))
	for i in int(rad):
		r(x - rad + i * 2, y - 1, 0.5, rad * 0.9, c.darkened(0.5))
	ell(x, y + rad * 0.8, rad, rad * 0.4, c.darkened(0.3))
	r(x - rad, y + 2, rad * 2, 0.5, INK)
	ell(x, y - 1, rad, rad * 0.62, c.darkened(0.05))
	poly([Vector2(x - rad, y - 1), Vector2(x, y - rad * 0.8), Vector2(x + 1, y + rad * 0.5)] as Array[Vector2], c.lightened(0.22))
	r(x - 0.5, y - rad * 0.8, 1, 1.5, INK)


func skylight(x: float, y: float, ww: float, hh: float) -> void:
	r(x, y, ww, hh, Color("4a4a50"))
	vg(x + 1, y + 1, ww - 2, hh - 2, Color("9cc4cc"), Color("4f7f8c"))
	l(x + 1, y + 1, ww - 2, hh - 2, Color(1.0, 0.82, 0.48, 0.75))
	var xx := x + 4
	while xx < x + ww - 2:
		r(xx, y, 0.5, hh, Color("4a4a50"))
		xx += 4
	r(x, y + hh / 2, ww, 0.5, Color("4a4a50"))


func stair_hut(x: float, y: float, c: Color) -> void:
	shade(x + 3, y + 4, 12, 12, 0.3)
	r(x, y, 12, 13, INK)
	r(x + 0.5, y + 0.5, 11, 6, c.lightened(0.15))
	r(x + 0.5, y + 6.5, 11, 6, c.darkened(0.25))
	r(x + 4, y + 8, 4, 4.5, Color("4a3428"))


func bush(x: float, y: float, rad: float, c := Color("4c7a35")) -> void:
	ell(x + 1.5, y + 2, rad, rad * 0.8, Color(0.07, 0.03, 0.12, 0.28))
	ell(x, y, rad, rad * 0.9, c.darkened(0.32))
	ell(x - rad * 0.12, y - rad * 0.18, rad * 0.82, rad * 0.7, c)
	ell(x - rad * 0.3, y - rad * 0.38, rad * 0.42, rad * 0.34, c.lightened(0.22))


func hedge(x: float, y: float, ww: float, hh: float, c := Color("44702f")) -> void:
	shade(x + 1, y + 2, ww, hh, 0.25)
	r(x, y, ww, hh, c.darkened(0.35))
	r(x, y, ww, hh * 0.65, c)
	speck(x, y, ww, hh * 0.65, c.lightened(0.25), 0.12)


func planter(x: float, y: float, ww: float, flower: Color) -> void:
	r(x, y + 2, ww, 3, Color("7a4a34"))
	r(x, y + 2, ww, 0.5, Color("a8694a"))
	r(x, y, ww, 2.5, Color("4c7a35"))
	var xx := x + 0.5
	while xx < x + ww - 0.5:
		r(xx, y + rng.randi_range(0, 1), 1, 1, flower)
		xx += 2


## A parked car from above, nose up (or right when `side` is true).
func car(x: float, y: float, c: Color, side := false) -> void:
	if side:
		shade(x + 1, y + 2, 22, 11, 0.3)
		r(x, y, 22, 11, INK)
		r(x + 0.5, y + 0.5, 21, 10, c)
		r(x + 0.5, y + 0.5, 21, 1, c.lightened(0.35))
		r(x + 5, y + 1.5, 11, 8, Color("2c3a48"))
		r(x + 7, y + 2, 6, 7, c.lightened(0.1))
		r(x + 20.5, y + 1.5, 1, 2, WARM)
		r(x + 20.5, y + 7.5, 1, 2, WARM)
		r(x + 0.5, y + 1.5, 1, 2, Color("c8382c"))
		r(x + 0.5, y + 7.5, 1, 2, Color("c8382c"))
	else:
		shade(x + 1, y + 2, 11, 22, 0.3)
		r(x, y, 11, 22, INK)
		r(x + 0.5, y + 0.5, 10, 21, c)
		r(x + 0.5, y + 0.5, 1, 21, c.lightened(0.35))
		r(x + 1.5, y + 6, 8, 11, Color("2c3a48"))
		r(x + 2, y + 8, 7, 6, c.lightened(0.1))
		r(x + 1.5, y + 0.5, 2, 1, WARM)
		r(x + 7.5, y + 0.5, 2, 1, WARM)


func tex(which: Image) -> ImageTexture:
	which.generate_mipmaps()
	return ImageTexture.create_from_image(which)
