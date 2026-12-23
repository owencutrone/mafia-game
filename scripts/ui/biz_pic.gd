class_name BizPic
extends Control
## Small drawn pictures for the business screens: product tiles (goods) and property cards (places).
## One bold shape per picture, ink outline, lit from top-left, in the Retro look. No image files needed.
## BizPic.tile("weed", 64) -> a Control to drop in a row; kind is a Business.GOODS id, a Business.STORAGE id,
## a Sites.SITES id, or "lines" (see KINDS).

const INK := Color("14100d")
const OUT := Color("2a1d14")
const TILE_BG := {
	"cigarettes": "6a4a2a", "fakes": "3a4a5a", "booze": "5a3a1a", "stereos": "3a3a44",
	"powder": "4a4a52", "weed": "2f5a34", "guns": "444a52", "pills": "3a4470",
	"trailer": "5a4a3a", "lockup": "4a4a50", "warehouse": "4a3a30", "hidden": "2a2a34",
	"cellar": "3a2e28", "garage": "40444a", "farm": "4a5a34", "penthouse": "2e3a5a"}

var kind := ""
var lit := true # false greys it out (not owned)


static func tile(k: String, px := 64, is_lit := true) -> BizPic:
	var t := BizPic.new()
	t.kind = k
	t.lit = is_lit
	t.custom_minimum_size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _p(x: float, y: float) -> Vector2:
	return Vector2(x, y) * (minf(size.x, size.y) / 64.0)


func _poly(pts: Array, fill: Color) -> void:
	var v := PackedVector2Array()
	for p in pts:
		v.append(_p(p[0], p[1]))
	draw_colored_polygon(v, fill)
	v.append(v[0])
	draw_polyline(v, OUT, maxf(1.5, size.x / 32.0), true)


func _rect(x: float, y: float, w: float, h: float, fill: Color) -> void:
	_poly([[x, y], [x + w, y], [x + w, y + h], [x, y + h]], fill)


func _disc(x: float, y: float, r: float, fill: Color) -> void:
	var k := minf(size.x, size.y) / 64.0
	draw_circle(_p(x, y), r * k, fill)
	draw_arc(_p(x, y), r * k, 0, TAU, 24, OUT, maxf(1.5, size.x / 32.0), true)


func _draw() -> void:
	var k := minf(size.x, size.y)
	var bg := Color(TILE_BG.get(kind, "3a332c"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg if lit else bg.darkened(0.5)
	sb.border_color = Color(Retro.EDGE, 0.7 if lit else 0.25)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(k * 0.16))
	sb.anti_aliasing = true
	draw_style_box(sb, Rect2(Vector2.ZERO, Vector2(k, k)))
	draw_rect(Rect2(3, 3, k - 6, k * 0.18), Color(1, 1, 1, 0.07)) # soft top light
	match kind:
		"cigarettes":
			for i in 3:
				_rect(18 + i * 9, 10, 6, 16, Color("f2e8d0"))
				_rect(18 + i * 9, 21, 6, 5, Color("d08a3a"))
			_rect(14, 24, 36, 30, Color("c8352c"))
			_rect(14, 24, 36, 9, Color("f2e8d0"))
		"fakes":
			_rect(26, 6, 12, 52, Color("5a3a22"))
			_disc(32, 32, 17, Color("e0b03a"))
			_disc(32, 32, 12, Color("f2e8d0"))
			draw_line(_p(32, 32), _p(32, 24), OUT, 2.0)
			draw_line(_p(32, 32), _p(38, 34), OUT, 2.0)
		"booze":
			_poly([[27, 6], [37, 6], [37, 22], [44, 32], [44, 56], [20, 56], [20, 32], [27, 22]], Color("a8641c"))
			_rect(22, 36, 20, 14, Color("f2e8d0"))
			_rect(27, 3, 10, 6, Color("2a1d14"))
		"stereos":
			_rect(8, 18, 48, 28, Color("2a2c34"))
			_rect(13, 23, 20, 9, Color("7bd88f"))
			_disc(42, 32, 6, Color("b8aa90"))
			_disc(20, 40, 3, Color("b8aa90"))
			_rect(12, 46, 40, 4, Color("e0a526"))
		"powder":
			_poly([[18, 16], [46, 16], [50, 54], [14, 54]], Color("f2f0ea"))
			_rect(16, 12, 32, 7, Color("c9c6bd"))
			_disc(32, 38, 6, Color("d0ccc0"))
		"weed":
			for a in [-60, -30, 0, 30, 60]:
				var r := deg_to_rad(a)
				var tip := Vector2(32 + sin(r) * 24, 40 - cos(r) * 30)
				_poly([[32, 42], [32 + sin(r - 0.3) * 8, 40 - cos(r - 0.3) * 9], [tip.x, tip.y], [32 + sin(r + 0.3) * 8, 40 - cos(r + 0.3) * 9]], Color("58b85a"))
			_rect(30, 42, 4, 14, Color("3a6a2a"))
		"guns":
			_poly([[8, 18], [54, 18], [54, 30], [34, 30], [36, 54], [22, 54], [22, 30], [8, 30]], Color("8a8e98"))
			_rect(36, 24, 12, 3, Color("2a2c34"))
		"pills":
			_poly([[10, 40], [40, 10], [54, 24], [24, 54]], Color("e8e8e0"))
			_poly([[10, 40], [25, 25], [39, 39], [24, 54]], Color("c8352c"))
			_disc(46, 46, 7, Color("8aa0e8"))
		"trailer":
			_rect(8, 24, 48, 24, Color("c8b08a"))
			_rect(14, 30, 12, 8, Color("8ad0e8"))
			_disc(20, 52, 5, Color("2a2c34"))
			_disc(44, 52, 5, Color("2a2c34"))
		"lockup":
			_poly([[8, 28], [32, 12], [56, 28], [56, 54], [8, 54]], Color("9a9aa4"))
			_rect(18, 34, 28, 20, Color("e0a526"))
			for i in 3:
				draw_line(_p(18, 38 + i * 6), _p(46, 38 + i * 6), OUT, 1.5)
		"warehouse":
			_poly([[6, 24], [32, 10], [58, 24], [58, 54], [6, 54]], Color("a8705a"))
			_rect(20, 32, 24, 22, Color("5a3a22"))
			draw_line(_p(32, 32), _p(32, 54), OUT, 1.5)
			_rect(8, 17, 48, 4, Color("c8352c"))
		"hidden":
			_poly([[6, 20], [32, 8], [58, 20], [58, 34], [6, 34]], Color("a8705a"))
			_rect(6, 34, 52, 22, Color("1a1a22"))
			_rect(12, 40, 14, 10, Color("e0a526")) # stash under the floor
			_rect(32, 40, 14, 10, Color("7bd88f"))
		"cellar":
			_rect(6, 8, 52, 18, Color("c8a070"))
			_rect(6, 26, 52, 30, Color("20180f"))
			_poly([[26, 26], [38, 26], [42, 50], [22, 50]], Color("5a3a22"))
			_disc(32, 14, 4, Color("f2e8d0"))
		"garage":
			_rect(8, 14, 48, 40, Color("707682"))
			_rect(14, 24, 36, 30, Color("e0a526"))
			for i in 4:
				draw_line(_p(14, 29 + i * 6), _p(50, 29 + i * 6), OUT, 1.5)
		"farm":
			_poly([[10, 28], [32, 8], [54, 28], [54, 54], [10, 54]], Color("c8352c"))
			_rect(26, 36, 12, 18, Color("f2e8d0"))
			_rect(8, 54, 48, 4, Color("58b85a"))
		"penthouse":
			_rect(14, 6, 36, 52, Color("5a6a8a"))
			for r in 4:
				for c in 2:
					_rect(19 + c * 15, 12 + r * 10, 9, 6, Color("f6e08a") if (r + c) % 2 == 0 else Color("2a3040"))
			_rect(10, 6, 44, 5, Color("e0a526"))
		"lines":
			for i in 3:
				_rect(10, 12 + i * 15, 44, 11, Color("8a8e98"))
				_disc(18, 17 + i * 15, 3, Color("e0a526"))
		_:
			_disc(32, 32, 14, Color("e0a526"))
	if not lit:
		draw_rect(Rect2(Vector2.ZERO, Vector2(k, k)), Color(0, 0, 0, 0.45))
