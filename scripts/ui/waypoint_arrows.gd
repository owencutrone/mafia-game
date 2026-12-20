class_name WaypointArrows
extends Control
## Edge-of-screen arrows toward off-screen targets, with the distance. Works on the city map and in
## buildings: the scene gives it a provider returning [{world: Vector2, color: Color, label: String}].
## Ignores the mouse, so it never blocks a click.

var provider := Callable()
var inset := Rect2(46, 150, 0, 0) # left, top margins; right and bottom are set from the screen size


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	queue_redraw()


## Where an arrow for this screen point sits, or Vector2.INF when the point is already on screen.
static func edge_point(sp: Vector2, vp: Vector2, margin: Rect2) -> Vector2:
	var area := Rect2(margin.position, vp - margin.position - Vector2(margin.position.x, 70.0))
	if area.grow(-4).has_point(sp):
		return Vector2.INF
	var c := area.get_center()
	var d := sp - c
	if d.length() < 1.0:
		return Vector2.INF
	var k := minf(area.size.x / 2.0 / maxf(absf(d.x), 0.001), area.size.y / 2.0 / maxf(absf(d.y), 0.001))
	return c + d * k


func _draw() -> void:
	if not provider.is_valid():
		return
	var vp := get_viewport_rect().size
	var xf := get_viewport().get_canvas_transform()
	var f := ThemeDB.fallback_font
	for t in provider.call():
		var sp: Vector2 = xf * (t.world as Vector2)
		var ep := edge_point(sp, vp, inset)
		if ep == Vector2.INF:
			continue
		var col: Color = t.color
		var dir := (sp - vp / 2.0).normalized()
		var side := Vector2(-dir.y, dir.x)
		var bob := 3.0 * sin(Time.get_ticks_msec() / 160.0)
		var tip := ep + dir * (16.0 + bob)
		var tri := PackedVector2Array([tip, ep - dir * 12.0 + side * 15.0, ep - dir * 12.0 - side * 15.0])
		var sh := PackedVector2Array()
		for q in tri:
			sh.append(q + Vector2(2, 3))
		draw_colored_polygon(sh, Color(0, 0, 0, 0.5))
		draw_colored_polygon(tri, col)
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Retro.INK, 3.0)
		var txt: String = t.label
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var lp := ep - dir * 34.0 - Vector2(w / 2.0, -5.0)
		lp.x = clampf(lp.x, 6.0, vp.x - w - 6.0)
		draw_rect(Rect2(lp + Vector2(-6, -17), Vector2(w + 12, 24)), Color(Retro.INK.r, Retro.INK.g, Retro.INK.b, 0.85))
		draw_string(f, lp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
