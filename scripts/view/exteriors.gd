class_name Exteriors
extends RefCounted
## Hand-painted outsides for every building you can use. Each is painted once, the first time it comes on
## screen, with BPaint, then drawn as a single picture: a day layer, plus a lights layer over the night tint.
## The picture is exactly the size of the building's lot, so it scales with city.places[id].rect and can't
## cover a road. To add a building: give its id a painter in one of the ext_*.gd files.

const TS := 48.0
const BAKE_MS := 10 # painting time allowed per frame; anything left waits for the next frame
const FIRST_MS := 400 # the very first frame of the map paints everything in view before you see it

static var _cache := {}
static var _frame := -1
static var _spent := 0
static var _first := -1
static var _warmed := 0 # buildings.size() once everything is painted; reset by CityView.set_city


## Every place has painted art; one nobody has designed yet gets a made-up shop (ExtShops._made_up).
static func has(pid: String) -> bool:
	return pid != ""


static func paint(pid: String, size: Vector2i) -> BPaint:
	var b := BPaint.new(size, hash(pid))
	if pid.begins_with("fill/"):
		ExtFiller.paint(pid, b)
	elif pid in ExtCivic.IDS:
		ExtCivic.paint(pid, b)
	elif pid in ExtNight.IDS:
		ExtNight.paint(pid, b)
	elif pid in ExtEstates.IDS:
		ExtEstates.paint(pid, b)
	elif pid in ExtIndustry.IDS:
		ExtIndustry.paint(pid, b)
	else:
		ExtShops.paint(pid, b)
	return b


static func _baked(pid: String, size: Vector2i) -> Dictionary:
	var key := "%s_%d_%d" % [pid, size.x, size.y]
	if _cache.has(key):
		return _cache[key]
	var f := Engine.get_process_frames()
	if f != _frame:
		_frame = f
		_spent = 0
	if _first < 0:
		_first = f
	if _spent >= (FIRST_MS if f == _first else BAKE_MS):
		return {}
	var t0 := Time.get_ticks_msec()
	var b := paint(pid, size)
	b.lit.fix_alpha_edges()
	_cache[key] = {"tex": b.tex(b.img), "lit": b.tex(b.lit), "glows": b.glows, "anim": b.anim, "sign": b.sign_box, "fg": b.sign_fg}
	_spent += Time.get_ticks_msec() - t0
	return _cache[key]


static func restart_warm() -> void:
	_warmed = 0


## Paints one building nobody has looked at yet. Called every frame, so within a couple of seconds of the
## map opening everything is ready and nothing pops in while you drive. Returns true while there is work left.
static func warm(buildings: Array) -> bool:
	while _warmed < buildings.size():
		var b: Dictionary = buildings[_warmed]
		var id := id_of(b)
		var size: Vector2i = b.rect.size * int(TS)
		if not _cache.has("%s_%d_%d" % [id, size.x, size.y]):
			_baked(id, size)
			return true
		_warmed += 1
	return false


## Which picture a building uses: its own, or one of the shared ones for ordinary buildings.
static func id_of(b: Dictionary) -> String:
	return b.place if b.place != "" else ExtFiller.key(b)


static func _px(rect: Rect2i) -> Rect2:
	return Rect2(Vector2(rect.position) * TS, Vector2(rect.size) * TS)


## The day layer. Adds this building's lamps to `pools` when it is dark.
static func draw(ci: CanvasItem, pid: String, rect: Rect2i, night: float, hover: bool, pools: Array) -> void:
	var q := _px(rect)
	var e := _baked(pid, Vector2i(q.size))
	if e.is_empty():
		ci.draw_rect(q.grow(-6), Color("6b5a4a"))
		return
	ci.draw_texture_rect(e.tex, q, false, Color(1.14, 1.14, 1.1) if hover else Color.WHITE)
	if night > 0.05:
		for g: Dictionary in e.glows:
			pools.append({"p": q.position + g.p, "r": g.r * 1.5, "c": Color(g.c, 0.17 * night)})


## Lit windows, neon and moving parts, over the night tint.
static func draw_lit(ci: CanvasItem, pid: String, rect: Rect2i, t: float, night: float) -> void:
	var q := _px(rect)
	var e := _baked(pid, Vector2i(q.size))
	if e.is_empty():
		return
	if night > 0.02:
		ci.draw_texture_rect(e.lit, q, false, Color(1, 1, 1, minf(1.0, night * 1.25)))
	for a: Dictionary in e.anim:
		_animate(ci, q.position, a, t, night)


static func _animate(ci: CanvasItem, o: Vector2, a: Dictionary, t: float, night: float) -> void:
	match a.k:
		"bulbs": # chasing marquee bulbs
			for i: int in a.n:
				var p: Vector2 = o + a.a.lerp(a.b, i / maxf(1.0, a.n - 1.0))
				var on := (i + int(t * 6.0)) % 3 != 0
				ci.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), a.c if on else Color(a.c).darkened(0.6))
		"beacon": # red and blue police light
			var p: Vector2 = o + a.p
			var f := int(t * 4.0) % 2 == 0
			ci.draw_rect(Rect2(p, Vector2(4, 3)), Color("ff3a3a") if f else Color("5a1a1a"))
			ci.draw_rect(Rect2(p + Vector2(5, 0), Vector2(4, 3)), Color("3a6aff") if not f else Color("1a2a5a"))
		"flag":
			var p: Vector2 = o + a.p
			var c: Color = Color(a.c).darkened(0.45 * night)
			ci.draw_rect(Rect2(p, Vector2(1, a.h)), Color("d8d2c0").darkened(0.45 * night))
			for i in 6:
				var dy := sin(t * 4.0 - i * 0.9) * (0.3 + i * 0.22)
				ci.draw_rect(Rect2(p + Vector2(1 + i * 2, 1 + dy), Vector2(2, 6)), c.lightened(0.1 * sin(t * 4.0 - i * 0.9)))
		"smoke":
			for i in 4:
				var up := fmod(t * 5.0 + i * 4.0, 16.0)
				ci.draw_circle(o + a.p + Vector2(sin(t + i) * 1.5, -up), 1.5 + up * 0.15, Color(0.85, 0.83, 0.8, 0.32 * (1.0 - up / 16.0)))
		"blink": # a neon tube that switches on and off
			if fmod(t * a.get("rate", 1.0) + a.get("off", 0.0), 1.0) < 0.6:
				ci.draw_rect(Rect2(o + a.r.position, a.r.size), a.c)
			else:
				ci.draw_rect(Rect2(o + a.r.position, a.r.size), Color(a.c).darkened(0.65))
		"ticker": # stock prices scrolling by
			var rr := Rect2(o + a.r.position, a.r.size)
			ci.draw_rect(rr, Color("120c08"))
			var x := -fmod(t * 14.0, 8.0)
			var n := int(t * 14.0 / 8.0)
			while x < rr.size.x:
				var up := hash(n) % 3 != 0
				var x0 := maxf(x, 0.0)
				var x1 := minf(x + 2.0 + absi(hash(n)) % 4, rr.size.x)
				if x1 > x0:
					ci.draw_rect(Rect2(rr.position + Vector2(x0, 1), Vector2(x1 - x0, rr.size.y - 2)), Color("6ae07a") if up else Color("ff6a4a"))
				x += 8.0
				n += 1
		"beams": # searchlights, only worth switching on after dark
			if night > 0.3:
				var p: Vector2 = o + a.p
				var s := sin(t * 0.8 + p.x) * 0.5
				ci.draw_colored_polygon(PackedVector2Array([p, p + Vector2(sin(s) * a.len - 5, -a.len), p + Vector2(sin(s) * a.len + 5, -a.len)]), Color(1, 0.94, 0.7, 0.16 * night))


## The building's name, lettered on its own sign board. Returns false if this building has no painted board.
static func draw_sign(ci: CanvasItem, pid: String, rect: Rect2i, text: String, font: Font) -> bool:
	if not has(pid):
		return false
	var q := _px(rect)
	var e := _baked(pid, Vector2i(q.size))
	if e.is_empty() or e.sign.size.x <= 0.0:
		return not e.is_empty()
	var s: Rect2 = e.sign
	var best: Array = [text]
	var fs := _fit([text], font, s.size)
	var words := text.split(" ")
	for cut in range(1, words.size()): # two lines if that lets the letters be bigger
		var two := [" ".join(words.slice(0, cut)), " ".join(words.slice(cut))]
		var f := _fit(two, font, s.size)
		if f > fs:
			fs = f
			best = two
	var lh := fs * 0.86
	var y: float = q.position.y + s.get_center().y - best.size() * lh / 2.0 + fs * 0.78
	for ln: String in best:
		var lw := font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2(q.position.x + s.get_center().x - lw / 2.0, y)
		ci.draw_string(font, p + Vector2(0, 1), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6))
		ci.draw_string(font, p, ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, e.fg)
		y += lh
	return true


## Biggest letter size (up to 20) at which these lines fit the board.
static func _fit(lines: Array, font: Font, room: Vector2) -> int:
	var widest := 1.0
	for ln: String in lines:
		widest = maxf(widest, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x / 40.0)
	return clampi(int(minf(room.x / widest, room.y / (lines.size() * 0.86))), 5, 20)
