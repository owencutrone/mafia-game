class_name SceneDraw
extends RefCounted
## Paints the live street scene (scripts/world/world_scenes.gd): tiny animated actors by kind plus a pulsing marker
## ring so you can spot it from the car. Cheap: a handful of rects, only when the scene is on screen.

static func draw(ci: CanvasItem, ws: WorldScenes, ts: float, vr: Rect2, t: float) -> void:
	if ws == null or not ws.is_active():
		return
	var c: Vector2 = (Vector2(ws.active.tile) + Vector2(0.5, 0.5)) * ts
	var kind: String = ws.active.def.kind
	var pulse := 1.0 + 0.12 * sin(t * 5.0)
	var left := 1.0 - float(ws.active.age) / float(ws.active.ttl)
	var mk := Color(1.0, 0.45, 0.2, 0.5 + 0.4 * left)
	if vr.grow(900).has_point(c): # the marker is visible from further out than the actors
		ci.draw_arc(c + Vector2(0, -26), 11.0 * pulse, 0.0, TAU, 20, mk, 3.0)
		ci.draw_circle(c + Vector2(0, -26), 5.0, mk)
	if not vr.grow(80).has_point(c):
		return
	var s := sin(t * 3.0)
	match kind:
		"robbery":
			_person(ci, c + Vector2(-14, 4 * s), Color("2c2c34"), true)
			_person(ci, c + Vector2(2, -4 * s), Color("2c2c34"), true)
			ci.draw_rect(Rect2(c + Vector2(8, 2), Vector2(8, 6)), Color("c9a227")) # the duffel
			_person(ci, c + Vector2(-26, 0), Color("d9d0b0"), false)
		"chase":
			var x := fposmod(t * 90.0, 300.0) - 150.0
			_car(ci, c + Vector2(x, -4), Color("c0392b"))
			_car(ci, c + Vector2(x - 34, -4), Color("1f2430"))
		"mugging":
			_person(ci, c + Vector2(-8, 0), Color("2c2c34"), true)
			_person(ci, c + Vector2(6, 0), Color("c8b27a"), false)
			ci.draw_line(c + Vector2(-2, -3), c + Vector2(2, -4), Color.WHITE, 1.5)
		"drive_by":
			_car(ci, c + Vector2(fposmod(t * 60.0, 220.0) - 110.0, 6), Color("3a2a4a"))
			if fmod(t, 1.0) < 0.2:
				ci.draw_circle(c + Vector2(fposmod(t * 60.0, 220.0) - 100.0, 0), 3.0, Color("ffd24a"))
			_person(ci, c + Vector2(-5, -12), Color("d9d0b0"), false)
		"standoff":
			for i in 6:
				_person(ci, c + Vector2(-30 + i * 11, 12), Color("2f4a8a"), false)
			_person(ci, c + Vector2(-3, -6), Color("2c2c34"), true)
			_person(ci, c + Vector2(3, -6), Color("d9d0b0"), false)
		"fight":
			for i in 8:
				var a := TAU * i / 8.0
				_person(ci, c + Vector2.from_angle(a) * 22.0, Color.from_hsv(0.1 * i, 0.3, 0.7), false)
			_person(ci, c + Vector2(-5 + 2 * s, 0), Color("a04a3a"), false)
			_person(ci, c + Vector2(5 - 2 * s, 0), Color("3a5a8a"), false)
		"crash":
			ci.draw_set_transform(c, 0.4)
			ci.draw_rect(Rect2(-12, -6, 24, 12), Color("6a7a8a"))
			ci.draw_set_transform(Vector2.ZERO, 0.0)
			for i in 3: # smoke
				ci.draw_circle(c + Vector2(4 + i * 3, -14 - fposmod(t * 10.0 + i * 6.0, 18.0)), 3.0 + i, Color(0.3, 0.3, 0.3, 0.5))
		"truck":
			var y := fposmod(t * 45.0, 200.0) - 100.0
			ci.draw_rect(Rect2(c + Vector2(-8, y), Vector2(16, 30)), Color("d8d2c0"))
			ci.draw_rect(Rect2(c + Vector2(-8, y + 24), Vector2(16, 8)), Color("b83a2a"))
		"raid":
			for i in 3:
				_car(ci, c + Vector2(-28, -8 + i * 8), Color("f2f2f2") if i != 1 else Color("2f4a8a"))
			_person(ci, c + Vector2(18 - fposmod(t * 20.0, 36.0), 8), Color("5a4a3a"), false)
		"ride":
			_person(ci, c + Vector2(0, 0), Color("c0392b"), false)
			ci.draw_line(c + Vector2(0, -6), c + Vector2(4, -14 + 3 * s), Color.WHITE, 1.5) # the raised hand
		"wedding":
			for i in 7:
				_person(ci, c + Vector2(-30 + i * 10 + 3 * sin(t * 3.0 + i), 2 * sin(t * 4.0 + i)), Color("e8e0d4") if i == 3 else Color.from_hsv(0.08 * i, 0.4, 0.8), false)
		"parade":
			for i in 8:
				var x2 := fposmod(t * 20.0 + i * 14.0, 112.0) - 56.0
				_person(ci, c + Vector2(x2, 3 * sin(t * 6.0 + i)), Color.from_hsv(0.12 * i, 0.5, 0.85), false)
			ci.draw_rect(Rect2(c + Vector2(-8, -10), Vector2(16, 6)), Color("c9a227"))


static func _person(ci: CanvasItem, p: Vector2, col: Color, mask: bool) -> void:
	ci.draw_rect(Rect2(p + Vector2(-2.5, -3), Vector2(5, 8)), col)
	ci.draw_circle(p + Vector2(0, -5), 2.4, Color("2a2a2a") if mask else Color("d9a87a"))


static func _car(ci: CanvasItem, p: Vector2, col: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-11, -6), Vector2(22, 12)), col)
	ci.draw_rect(Rect2(p + Vector2(-2, -5), Vector2(8, 10)), Color("d9e2ec"))
