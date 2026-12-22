class_name CityGlow
extends Node2D
## Soft additive light pools: lamps, shop fronts, headlights. A radial gradient drawn with ADD
## blending, so overlapping lights brighten each other instead of banding into flat circles.

static var _tex: GradientTexture2D

var pools: Array = [] # [{p: Vector2, r: float, c: Color}]
var cones: Array = [] # headlight beams: [{p: Vector2, d: Vector2, len: float, c: Color}]
var streaks: Array = [] # wet-road reflections under lamps: [{p: Vector2, c: Color}]


func _init() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	z_index = 3
	if _tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.38), Color(1, 1, 1, 0.08), Color(1, 1, 1, 0)])
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1.0, 0.5)
		_tex.width = 128
		_tex.height = 128


func _draw() -> void:
	for k in cones:
		var d: Vector2 = k.d
		var n := Vector2(-d.y, d.x)
		var base: Vector2 = k.p
		var tip: Vector2 = base + d * k.len
		var c: Color = k.c
		var fade := Color(c.r, c.g, c.b, 0.0)
		draw_polygon(PackedVector2Array([base - n * 3.0, base + n * 3.0, tip + n * k.len * 0.32, tip - n * k.len * 0.32]), PackedColorArray([c, c, fade, fade]))
	for st in streaks:
		var q: Vector2 = st.p
		draw_texture_rect(_tex, Rect2(q + Vector2(-5, 4), Vector2(10, 46)), false, st.c)
	for l in pools:
		draw_texture_rect(_tex, Rect2(l.p - Vector2(l.r, l.r), Vector2(l.r, l.r) * 2.0), false, l.c)
