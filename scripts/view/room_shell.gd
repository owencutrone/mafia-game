class_name RoomShell
extends Node2D
## The shell of a walkable room: textured floor, tall wall faces seen in 3/4 view, wall caps and
## contact shadows. Painted once and cached (it only repaints when the room or the hour changes),
## so it can be detailed without costing anything per frame. Also owns the room's real 2D lights.
## Optional room keys: "wall_style" (brick, damask, tile, panel, plaster, stone, concrete, boards, stands),
## "floor_style" (tile, planks, parquet, marble, stone, concrete, carpet, club, pitch), "wall2" (second wall colour),
## "head" (extra wall height in px above row 0), "ambient" (darkness between lamps, 0..1).

const TS := 48.0
const HEAD := 54.0
const CAP := 12.0

const FLOOR_OF := {"tile": "tile", "concrete": "concrete", "carpet": "carpet", "club": "club", "stone": "stone",
	"wood": "parquet", "planks": "planks", "cobble": "cobble"}
const WALL_OF := {"tile": "tile", "concrete": "concrete", "carpet": "damask", "club": "damask", "stone": "stone",
	"wood": "panel", "planks": "panel", "cobble": "brick"}

static var _light_tex: GradientTexture2D

var room: Dictionary = {}
var night := 0.0
var _painted_night := -1.0
var _lights: Array[PointLight2D] = []
var _dark := CanvasModulate.new()


func _init() -> void:
	show_behind_parent = true
	add_child(_dark)


static func head(r: Dictionary) -> float:
	return 0.0 if r.get("outdoor", false) else float(r.get("head", HEAD))


func set_room(r: Dictionary) -> void:
	room = r
	_build_lights()
	queue_redraw()


## Called every frame by the view: cheap unless the light outside changed noticeably.
func tick(t: float, outside: Color, night_now: float) -> void:
	night = night_now
	if absf(night - _painted_night) > 0.04:
		_painted_night = night
		queue_redraw()
	var outdoor: bool = room.get("outdoor", false)
	if outdoor:
		_dark.color = Color.WHITE.lerp(outside, 0.95)
	else:
		var a: float = float(room.get("ambient", 0.66))
		var day := Color(a * 1.02, a, a * 0.98)
		var eve := Color(a * 0.74, a * 0.68, a * 0.84)
		_dark.color = day.lerp(eve, night)
	for i in _lights.size():
		var l: PointLight2D = _lights[i]
		var base: float = l.get_meta("e")
		var flick: float = l.get_meta("flick")
		l.energy = base * (lerpf(0.0, 1.0, night) if outdoor else lerpf(0.72, 1.0, night)) * (1.0 + flick * sin(t * 9.0 + i * 2.1) * sin(t * 5.3 + i))


func _build_lights() -> void:
	for l in _lights:
		l.queue_free()
	_lights.clear()
	if _light_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1), Color(0.72, 0.72, 0.72), Color(0.24, 0.24, 0.24), Color(0, 0, 0)])
		_light_tex = GradientTexture2D.new()
		_light_tex.gradient = g
		_light_tex.fill = GradientTexture2D.FILL_RADIAL
		_light_tex.fill_from = Vector2(0.5, 0.5)
		_light_tex.fill_to = Vector2(1.0, 0.5)
		_light_tex.width = 128
		_light_tex.height = 128
	for e in room.get("lights", []):
		if _lights.size() >= 14: # the renderer lights one canvas item with at most 16
			break
		var l := PointLight2D.new()
		l.texture = _light_tex
		var at: Vector2 = Vector2(e[0])
		l.position = (at + Vector2(0.5, 0.5)) * TS
		l.texture_scale = float(e[1]) * TS * 1.25 / 64.0
		l.color = Color(str(e[2]))
		l.set_meta("e", float(e[3]) if (e as Array).size() > 3 else 0.62)
		l.set_meta("flick", float(e[4]) if (e as Array).size() > 4 else 0.02)
		add_child(l)
		_lights.append(l)


# ---------- helpers ----------
static func hsh(x: int, y: int, salt := 0) -> float:
	var n: int = (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	return float(absi(n ^ (n >> 16)) % 1000) / 1000.0


func _b(x: float, y: float, w: float, h: float, c: Color) -> void:
	if w > 0.0 and h > 0.0:
		draw_rect(Rect2(x, y, w, h), c)


func _draw() -> void:
	if room.is_empty():
		return
	if room.get("outdoor", false):
		InteriorStyle.walls(self, room, 0.0)
		InteriorStyle.floor(self, room)
		return
	var sz: Vector2i = room.size
	var kind: String = room.get("kind", "planks")
	_floor(str(room.get("floor_style", FLOOR_OF.get(kind, "planks"))), sz)
	_contact_shadows(sz)
	_walls(str(room.get("wall_style", WALL_OF.get(kind, "panel"))), sz)
	for wp in room.get("wall_props", []):
		var x: float = float(wp[0]) * TS
		if room.get("art", "") == "home" and HomeWall.wall(self, str(wp[1]), x, room, night):
			continue
		draw_set_transform(Vector2(0, -24.0 * head(room) / HEAD))
		InteriorStyle._wall_prop(self, x, wp[1], Color(str(room.get("wall", "5a3a28"))), 0.0)
		draw_set_transform(Vector2.ZERO)
	_caps(sz)


# ---------- floors ----------
func _floor(style: String, sz: Vector2i) -> void:
	var fc := Color(str(room.floor))
	var x0 := TS
	var y0 := TS
	var x1 := (sz.x - 1) * TS
	var y1 := (sz.y - 1) * TS
	var salt: int = absi(String(room.name).hash()) % 997
	_b(x0, y0, x1 - x0, y1 - y0, fc)
	match style:
		"tile":
			var fc2 := Color(str(room.floor2)) if room.has("floor2") else fc.darkened(0.2 if room.get("checker", false) else 0.05)
			for j in int((y1 - y0) / 24.0):
				for i in int((x1 - x0) / 24.0):
					var o := Vector2(x0 + i * 24.0, y0 + j * 24.0)
					var v := hsh(i, j, salt)
					var c := (fc if (i + j) % 2 == 0 else fc2).lightened((v - 0.5) * 0.07)
					_b(o.x, o.y, 24, 24, c)
					_b(o.x, o.y, 24, 1.5, c.lightened(0.16))
					_b(o.x, o.y, 1.5, 24, c.lightened(0.1))
					_b(o.x, o.y + 22.5, 24, 1.5, c.darkened(0.25))
					_b(o.x + 22.5, o.y, 1.5, 24, c.darkened(0.2))
					if v > 0.93:
						_b(o.x + 6, o.y + 9, 9, 1.5, c.darkened(0.22))
						_b(o.x + 13.5, o.y + 10.5, 1.5, 6, c.darkened(0.22))
		"marble":
			var fc2 := Color(str(room.get("floor2", "2c2a33")))
			for j in int((y1 - y0) / TS):
				for i in int((x1 - x0) / TS):
					var o := Vector2(x0 + i * TS, y0 + j * TS)
					var v := hsh(i, j, salt)
					var c := (fc if (i + j) % 2 == 0 else fc.darkened(0.07)).lightened((v - 0.5) * 0.05)
					_b(o.x, o.y, TS, TS, c)
					var vx := o.x + v * 30.0
					for k in 9: # a wandering vein
						_b(vx, o.y + 3 + k * 4.5, 1.5 if k % 3 else 3.0, 4.5, c.darkened(0.1 + 0.05 * hsh(k, i, j)))
						vx = clampf(vx + (hsh(i * 9 + k, j, salt) - 0.45) * 9.0, o.x + 2, o.x + TS - 5)
					_b(o.x, o.y, TS, 1.5, c.lightened(0.35))
					_b(o.x + 6, o.y + 6, 12, 3, Color(1, 1, 1, 0.16))
					_b(o.x, o.y + TS - 1.5, TS, 1.5, c.darkened(0.2))
			for j in range(1, int((y1 - y0) / TS)):
				for i in range(1, int((x1 - x0) / TS)):
					var p := Vector2(x0 + i * TS, y0 + j * TS)
					for k in 4:
						_b(p.x - 6 + k * 1.5, p.y - 1.5 - k * 1.5, 12 - k * 3, 3 + k * 3, fc2)
		"parquet":
			for j in int((y1 - y0) / 24.0):
				for i in int((x1 - x0) / 24.0):
					var o := Vector2(x0 + i * 24.0, y0 + j * 24.0)
					for k in 4:
						var c := fc.lightened((hsh(i * 4 + k, j, salt) - 0.5) * 0.2)
						if (i + j) % 2 == 0:
							_b(o.x, o.y + k * 6, 24, 6, c)
							_b(o.x, o.y + k * 6 + 5, 24, 1, c.darkened(0.25))
						else:
							_b(o.x + k * 6, o.y, 6, 24, c.darkened(0.05))
							_b(o.x + k * 6 + 5, o.y, 1, 24, c.darkened(0.28))
		"stone", "cobble":
			var rh := 24.0 if style == "stone" else 15.0
			var y := y0
			var j := 0
			while y < y1:
				var x := x0
				var i := 0
				while x < x1:
					var v := hsh(i, j, salt)
					var w := minf((24.0 + floorf(v * 4.0) * 9.0) if style == "stone" else (15.0 + floorf(v * 3.0) * 4.5), x1 - x)
					var h := minf(rh, y1 - y)
					var c := fc.lightened((hsh(i, j, salt + 5) - 0.5) * 0.17)
					_b(x, y, w, h, fc.darkened(0.4))
					_b(x + 1.5, y + 1.5, w - 3, h - 3, c)
					_b(x + 1.5, y + 1.5, w - 3, 1.5, c.lightened(0.17))
					_b(x + 1.5, y + h - 4.5, w - 3, 3, c.darkened(0.12))
					if v > 0.6:
						_b(x + 6, y + 7.5, 6, 1.5, c.darkened(0.14))
					x += w
					i += 1
				y += rh
				j += 1
		"concrete":
			for j in int((y1 - y0) / 12.0):
				for i in int((x1 - x0) / 12.0):
					var v := hsh(i, j, salt)
					_b(x0 + i * 12, y0 + j * 12, 12, 12, fc.lightened((hsh(i / 3, j / 3, salt + 2) - 0.5) * 0.08 + (v - 0.5) * 0.04))
					if v > 0.9:
						_b(x0 + i * 12 + 3, y0 + j * 12 + 6, 3, 1.5, fc.darkened(0.2))
			for i in range(1, sz.x - 1, 3):
				_b(i * TS, y0, 3, y1 - y0, fc.darkened(0.28))
				_b(i * TS + 3, y0, 1.5, y1 - y0, fc.lightened(0.1))
			for j in range(1, sz.y - 1, 3):
				_b(x0, j * TS, x1 - x0, 3, fc.darkened(0.28))
				_b(x0, j * TS + 3, x1 - x0, 1.5, fc.lightened(0.1))
			for k in int(sz.x * sz.y / 22.0): # oil stains and cracks
				var p := Vector2(x0 + 24 + hsh(k, 3, salt) * (x1 - x0 - 96), y0 + 30 + hsh(k, 7, salt) * (y1 - y0 - 80))
				if k % 2 == 0:
					for q in 6:
						_b(p.x + q * 6 - (6 if q > 3 else 0), p.y + hsh(q, k, 1) * 15, 12, 6 + hsh(q, k, 2) * 9, Color(0.05, 0.04, 0.03, 0.13))
				else:
					for q in 7:
						_b(p.x + q * 4.5, p.y + floorf(hsh(q, k, 4) * 4) * 3, 4.5, 1.5, fc.darkened(0.35))
		"carpet", "club":
			for j in int((y1 - y0) / 6.0):
				for i in int((x1 - x0) / 24.0):
					_b(x0 + i * 24 + (12 if j % 2 else 0), y0 + j * 6, 12, 3, fc.lightened(0.035))
			for j in range(0, int((y1 - y0) / 24.0)):
				for i in range(0, int((x1 - x0) / 24.0)):
					if (i + j) % 2 == 1:
						continue
					var p := Vector2(x0 + i * 24 + 12, y0 + j * 24 + 12)
					var c := fc.lightened(0.16)
					_b(p.x - 1.5, p.y - 6, 3, 12, c)
					_b(p.x - 6, p.y - 1.5, 12, 3, c)
					_b(p.x - 3, p.y - 3, 6, 6, fc.lightened(0.26) if style == "club" else fc.darkened(0.22))
			var bc := Color("c79a4a")
			for q in [[9.0, 3.0, bc.darkened(0.15)], [15.0, 1.5, bc.darkened(0.4)]]:
				var m: float = q[0]
				var w: float = q[1]
				_b(x0 + m, y0 + m, x1 - x0 - 2 * m, w, q[2])
				_b(x0 + m, y1 - m - w, x1 - x0 - 2 * m, w, q[2])
				_b(x0 + m, y0 + m, w, y1 - y0 - 2 * m, q[2])
				_b(x1 - m - w, y0 + m, w, y1 - y0 - 2 * m, q[2])
		"pitch":
			HomeWall.pitch(self, Rect2(x0, y0, x1 - x0, y1 - y0), fc)
		_: # planks
			for j in int(ceilf((y1 - y0) / 12.0)):
				var x := x0 - floorf(hsh(j, 1, salt) * 9.0) * 12.0
				var i := 0
				while x < x1:
					var w := 84.0 + floorf(hsh(i, j, salt) * 5.0) * 15.0
					var a := maxf(x, x0)
					var e := minf(x + w, x1)
					var c := fc.lightened((hsh(i, j, salt + 3) - 0.5) * 0.17)
					var y := y0 + j * 12
					_b(a, y, e - a, 12, c)
					_b(a, y, e - a, 1.5, c.lightened(0.12))
					_b(a, y + 10.5, e - a, 1.5, c.darkened(0.34))
					if e > a + 30:
						var g := a + 9 + hsh(i, j, 8) * (e - a - 30)
						_b(g, y + 4.5, minf(24, e - g), 1.5, c.darkened(0.13))
						_b(g - 6, y + 7.5, 12, 1.5, c.darkened(0.09))
					_b(e - 1.5, y, 1.5, 12, c.darkened(0.42))
					x += w
					i += 1


func _contact_shadows(sz: Vector2i) -> void:
	var W := sz.x * TS
	var H := sz.y * TS
	for i in 7:
		var a := 0.055
		_b(TS, TS, W - 2 * TS, 5.0 * (i + 1), Color(0.03, 0.01, 0.03, a))
		_b(TS, TS, 4.0 * (i + 1), H - 2 * TS, Color(0.03, 0.01, 0.03, a))
		_b(W - TS - 3.0 * (i + 1), TS, 3.0 * (i + 1), H - 2 * TS, Color(0.03, 0.01, 0.03, a * 0.7))
		_b(TS, H - TS - 3.0 * (i + 1), W - 2 * TS, 3.0 * (i + 1), Color(0.03, 0.01, 0.03, a * 0.6))


# ---------- walls ----------
func _walls(style: String, sz: Vector2i) -> void:
	var wc := Color(str(room.get("wall", "5a3a28")))
	var wood := Color(str(room.get("wall2", wc.darkened(0.38).to_html(false))))
	var top := -head(room)
	var x0 := TS
	var W := (sz.x - 2) * TS
	var H := TS - top
	var n := int(W / 24.0)
	_b(x0, top, W, H, wc)
	match style:
		"brick":
			for j in int(ceilf(H / 9.0)):
				for i in range(-1, n + 1):
					var x := x0 + i * 24.0 + (12.0 if j % 2 else 0.0)
					var a := maxf(x, x0)
					var e := minf(x + 24, x0 + W)
					var c := wc.lightened((hsh(i, j, 5) - 0.5) * 0.2)
					var y := top + j * 9
					_b(a, y, e - a, minf(9, TS - y), wc.darkened(0.38))
					_b(a + 1.5, y + 1.5, e - a - 1.5, minf(7.5, TS - y), c)
					_b(a + 1.5, y + 1.5, e - a - 1.5, 1.5, c.lightened(0.13))
		"concrete":
			for i in int(ceilf(W / 96.0)):
				var x := x0 + i * 96.0
				var w := minf(96.0, x0 + W - x)
				_b(x, top, w, H, wc.lightened((hsh(i, 2, 5) - 0.5) * 0.07))
				_b(x, top, 1.5, H, wc.darkened(0.3))
				_b(x + 1.5, top, 1.5, H, wc.lightened(0.1))
				for q in 4:
					_b(x + (15 if q % 2 else 78), top + (15 if q < 2 else int(H) - 36), 3, 3, wc.darkened(0.28))
				for q in 3:
					_b(x + hsh(i, q, 9) * 80, top + 9, 4.5, 15 + hsh(q, i, 3) * 40, wc.darkened(0.08))
			_b(x0, TS - 30, W, 24, wood)
			_b(x0, TS - 31.5, W, 1.5, wood.lightened(0.2))
		"stone":
			for j in int(ceilf(H / 18.0)):
				var x := x0
				var i := 0
				while x < x0 + W:
					var w := minf(36.0 + floorf(hsh(i, j, 7) * 3) * 12.0, x0 + W - x)
					var y := top + j * 18
					var h := minf(18, TS - y)
					var c := wc.lightened((hsh(i, j, 3) - 0.5) * 0.13)
					_b(x, y, w, h, wc.darkened(0.3))
					_b(x + 1.5, y + 1.5, w - 1.5, h - 1.5, c)
					_b(x + 1.5, y + 1.5, w - 1.5, 1.5, c.lightened(0.15))
					x += w
					i += 1
		"boards":
			for i in int(ceilf(W / 15.0)):
				var c := wc.lightened((hsh(i, 1, 2) - 0.5) * 0.12)
				var x := x0 + i * 15.0
				_b(x, top, minf(15, x0 + W - x), H, c)
				_b(x, top, 1.5, H, wc.darkened(0.3))
				_b(x + 1.5, top, 1.5, H, c.lightened(0.1))
		"stands":
			HomeWall.stands(self, x0, top, W, H, wc)
		_:
			if style == "damask":
				for j in range(0, int((H - 42) / 18.0) + 1):
					for i in n:
						if (i + j) % 2 == 0:
							var p := Vector2(x0 + i * 24 + 12, top + 9 + j * 18)
							var c := wc.lightened(0.13)
							_b(p.x - 1.5, p.y - 6, 3, 12, c)
							_b(p.x - 4.5, p.y - 3, 9, 6, c)
							_b(p.x - 1.5, p.y - 1.5, 3, 3, wc)
			elif style == "panel":
				for i in n * 2:
					if i % 2 == 0:
						_b(x0 + i * 12, top, 6, H, wc.lightened(0.07))
			else: # plaster and the top of a tiled wall
				for j in int(H / 12.0):
					for i in n:
						var v := hsh(i, j, 13)
						if v > 0.55:
							_b(x0 + i * 24 + v * 9, top + j * 12, 12, 3, wc.lightened(0.05) if v > 0.8 else wc.darkened(0.04))
			if style == "tile":
				var tc := Color(str(room.get("wall2", "e8e0cc")))
				for j in 4:
					for i in int(W / 12.0):
						var c := tc.darkened(hsh(i, j, 4) * 0.09)
						_b(x0 + i * 12, 0 + j * 12, 12, 12, tc.darkened(0.3))
						_b(x0 + i * 12 + 1, j * 12 + 1, 11, 11, c)
						_b(x0 + i * 12 + 1, j * 12 + 1, 11, 1.5, c.lightened(0.5))
				_b(x0, -4.5, W, 4.5, tc.darkened(0.45))
				_b(x0, -4.5, W, 1.5, tc.darkened(0.2))
			elif style != "plaster": # wooden wainscot
				var wy := TS - 39
				_b(x0, wy, W, 39, wood)
				_b(x0, wy - 4.5, W, 4.5, wood.lightened(0.22))
				_b(x0, wy, W, 1.5, wood.darkened(0.4))
				for i in n / 2 + 1:
					var x := x0 + i * 48.0 + 6
					var w := minf(36, x0 + W - x)
					_b(x, wy + 7.5, w, 21, wood.darkened(0.3))
					_b(x + 1.5, wy + 9, w - 3, 18, wood.lightened(0.05))
					_b(x + 1.5, wy + 25.5, w - 3, 1.5, wood.lightened(0.18))
	if style != "stands":
		var bb := wood.darkened(0.15)
		_b(x0, TS - 7.5, W, 7.5, bb)
		_b(x0, TS - 7.5, W, 1.5, bb.lightened(0.25))
		_b(x0, top, W, 6, wood.lightened(0.1))
		_b(x0, top + 6, W, 1.5, wood.darkened(0.3))
		for i in 6: # the wall darkens toward the ceiling and the corners
			_b(x0, top, W, 5.0 * (i + 1), Color(0, 0, 0, 0.045))
			_b(x0, top, 6.0 * (i + 1), H, Color(0, 0, 0, 0.04))
			_b(x0 + W - 6.0 * (i + 1), top, 6.0 * (i + 1), H, Color(0, 0, 0, 0.04))


## The cut tops of the walls all around, like a dollhouse, and the doorway at the bottom.
func _caps(sz: Vector2i) -> void:
	var wc := Color(str(room.get("wall", "5a3a28")))
	var c := wc.darkened(0.62)
	var hi := wc.darkened(0.3)
	var top := -head(room)
	var W := sz.x * TS
	var yb := (sz.y - 1) * TS
	var xl := TS - CAP
	var xr := W - TS
	_b(xl, top - CAP, xr - xl + CAP, CAP, c)
	_b(xl, top - 1.5, xr - xl + CAP, 1.5, hi)
	_b(xl, top - CAP, CAP, yb - top + CAP * 2, c)
	_b(TS - 1.5, top, 1.5, yb - top, hi)
	_b(xr, top - CAP, CAP, yb - top + CAP * 2, c)
	_b(xr, top, 1.5, yb - top, hi.darkened(0.2))
	_b(xl, yb, xr - xl + CAP, CAP, c)
	_b(xl, yb, xr - xl + CAP, 1.5, hi.darkened(0.25))
	_b(xl, yb + CAP, xr - xl + CAP, 18, c.darkened(0.35)) # the outside face of the near wall
	var ex: Vector2i = room.exit
	var o := Vector2(ex) * TS
	var fc := Color(str(room.floor))
	_b(o.x, o.y, TS, 30, fc.darkened(0.3))
	_b(o.x, o.y + 21, TS, 9, fc.darkened(0.5))
	_b(o.x - 4.5, o.y - 1.5, 4.5, 31.5, Color("8a6238"))
	_b(o.x + TS, o.y - 1.5, 4.5, 31.5, Color("8a6238"))
	_b(o.x + 4.5, o.y - 21, TS - 9, 27, Color("6e2420")) # doormat
	_b(o.x + 7.5, o.y - 18, TS - 15, 21, Color("a8402e"))
	_b(o.x + 12, o.y - 9, TS - 24, 3, Color("e9c46a"))
	for i in 7:
		_b(o.x + 6 + i * 5.4, o.y + 6, 1.5, 3, Color("d8b878"))
