class_name CityGlow
extends Node2D
## Soft additive light pools: lamps, shop fronts, headlights. A radial gradient drawn with ADD
## blending, so overlapping lights brighten each other instead of banding into flat circles.

static var _tex: GradientTexture2D

var pools: Array = [] # [{p: Vector2, r: float, c: Color}]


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
	for l in pools:
		draw_texture_rect(_tex, Rect2(l.p - Vector2(l.r, l.r), Vector2(l.r, l.r) * 2.0), false, l.c)
