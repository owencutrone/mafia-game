class_name Slab
extends PanelContainer
## The game's signature UI shape: a slanted slab (parallelogram, like a 70s film title card) with a
## hard offset shadow and a cream outline. Everything on screen is built from these so the HUD,
## menus, dialogue and phone share one look.

var fill := Color("14100d")
var edge := Color("f2e8d0")
var skew := 14.0
var shadow := Vector2(6, 6)
var shadow_color := Color(0, 0, 0, 0.55)
var edge_width := 2.0
var accent := Color(0, 0, 0, 0) # optional colour block on the left edge
var radius := 14.0
## Modern look: rounded corners, no slant, soft layered shadow. Set false to bring the old 70s slant back.
const MODERN := true


func _init(bg := Color("14100d"), outline := Color("f2e8d0"), slant := 14.0, pad := 12, drop := 6.0) -> void:
	shadow = Vector2(drop, drop) * (0.6 if MODERN else 1.0)
	fill = bg
	edge = outline
	skew = 0.0 if MODERN else slant
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = pad + skew
	sb.content_margin_right = pad + skew + shadow.x
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad + shadow.y
	add_theme_stylebox_override("panel", sb)


func _poly(off := Vector2.ZERO, inset := 0.0) -> PackedVector2Array:
	var w := size.x - shadow.x
	var h := size.y - shadow.y
	if not MODERN:
		return PackedVector2Array([
			Vector2(skew + inset, inset) + off, Vector2(w - inset, inset) + off,
			Vector2(w - skew - inset, h - inset) + off, Vector2(inset, h - inset) + off])
	var r := minf(radius, minf(w, h) / 2.0) - inset
	var pts := PackedVector2Array()
	for i in 4:
		var c := Vector2(w - r - inset if i == 1 or i == 2 else r + inset, h - r - inset if i >= 2 else r + inset)
		for j in 7:
			var a := PI + (i * 90.0 + j * 15.0) * PI / 180.0
			pts.append(c + Vector2(cos(a), sin(a)) * r + off)
	return pts


func _draw() -> void:
	if MODERN:
		for k in 4: # soft shadow: stacked translucent copies
			draw_colored_polygon(_poly(shadow * (0.4 + k * 0.35)), Color(0, 0, 0, shadow_color.a * 0.22))
	else:
		draw_colored_polygon(_poly(shadow), shadow_color)
	draw_colored_polygon(_poly(), fill)
	if accent.a > 0.0:
		var h := size.y - shadow.y
		if MODERN:
			draw_colored_polygon(PackedVector2Array([Vector2(0, radius), Vector2(5, radius), Vector2(5, h - radius), Vector2(0, h - radius)]), accent)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(skew, 0), Vector2(skew + 10, 0), Vector2(10, h), Vector2(0, h)]), accent)
	var p := _poly()
	p.append(p[0])
	draw_polyline(p, Color(edge, edge.a * 0.55) if MODERN else edge, 1.5 if MODERN else edge_width, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
