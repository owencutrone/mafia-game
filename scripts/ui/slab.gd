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


func _init(bg := Color("14100d"), outline := Color("f2e8d0"), slant := 14.0, pad := 12, drop := 6.0) -> void:
	shadow = Vector2(drop, drop)
	fill = bg
	edge = outline
	skew = slant
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = pad + skew
	sb.content_margin_right = pad + skew + shadow.x
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad + shadow.y
	add_theme_stylebox_override("panel", sb)


func _poly(off := Vector2.ZERO, inset := 0.0) -> PackedVector2Array:
	var w := size.x - shadow.x
	var h := size.y - shadow.y
	return PackedVector2Array([
		Vector2(skew + inset, inset) + off, Vector2(w - inset, inset) + off,
		Vector2(w - skew - inset, h - inset) + off, Vector2(inset, h - inset) + off])


func _draw() -> void:
	draw_colored_polygon(_poly(shadow), shadow_color)
	draw_colored_polygon(_poly(), fill)
	if accent.a > 0.0:
		var h := size.y - shadow.y
		draw_colored_polygon(PackedVector2Array([Vector2(skew, 0), Vector2(skew + 10, 0), Vector2(10, h), Vector2(0, h)]), accent)
	var p := _poly()
	p.append(p[0])
	draw_polyline(p, edge, edge_width, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
