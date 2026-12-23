class_name DriveEventDraw
extends RefCounted
## Draws a running driving challenge on the city map: the next checkpoint ring (and the one after, faint) and the rival race cars.

static func draw(ci: CanvasItem, ev: DriveEvents, vr: Rect2, t: float) -> void:
	if ev == null or not ev.active():
		return
	for k in range(ev.next, mini(ev.next + 2, ev.points.size())):
		var p: Vector2 = ev.points[k]
		var a := 1.0 if k == ev.next else 0.35
		var pulse := 1.0 + 0.1 * sin(t * 6.0)
		var col := Color(1.0, 0.82, 0.2, a) if ev.id != "getaway" else Color(0.3, 0.9, 0.5, a)
		ci.draw_arc(p, DriveEvents.CP_RADIUS * pulse, 0.0, TAU, 40, col, 4.0)
		ci.draw_circle(p, 8.0, col)
		if ev.id == "street_race" and k == ev.points.size() - 1:
			for i in 6: # chequered flag strip over the finish
				ci.draw_rect(Rect2(p + Vector2(-18 + i * 6, -30), Vector2(6, 6)), Color.WHITE if i % 2 == 0 else Color.BLACK)
	for r in ev.rivals:
		var pos: Vector2 = r.pos
		if not vr.grow(60).has_point(pos):
			continue
		ci.draw_set_transform(pos, float(r.heading))
		ci.draw_rect(Rect2(-11, -6, 22, 12), Color("c0392b") if r.name == "Dutch" else (Color("2980b9") if r.name == "Marisol" else Color("8e44ad")))
		ci.draw_rect(Rect2(-2, -5, 8, 10), Color("d9e2ec"))
		ci.draw_set_transform(Vector2.ZERO, 0.0)
