class_name PursuitDraw
extends RefCounted
## Draws Pursuit's free-roaming cop cars and roadblocks on the city map (rotated bodies, siren flash, smoke on wrecks).

static func draw(ci: CanvasItem, pu: Pursuit, vr: Rect2, t: float, lights: Array) -> void:
	for tr in pu.tracers:
		ci.draw_line(tr.from, tr.to, Color(1.0, 0.9, 0.5, 0.9), 2.0)
		ci.draw_circle(tr.from, 3.0, Color(1.0, 0.8, 0.3, 0.8))
	for b in pu.blocks:
		if not vr.grow(60).has_point(b.pos):
			continue
		var i := 0
		for p in b.cars:
			_car(ci, p, (b.across as Vector2).angle(), t + i * 0.3, true, true, lights)
			i += 1
		ci.draw_rect(Rect2(b.pos - Vector2(3, 3), Vector2(6, 6)), Color("e76f51")) # cone between the cruisers
	for c in pu.cops:
		var car: CarPhysics = c.car
		if not vr.grow(60).has_point(car.pos):
			continue
		if c.stun > 0.0:
			_car(ci, car.pos, car.heading, t, false, false, lights, 36.0, c.kind)
			for k in 3:
				ci.draw_circle(car.pos + Vector2(sin(t * 2.0 + k) * 5.0, -8.0 - k * 7.0 - fmod(t * 14.0, 7.0)), 4.0 - k, Color(0.3, 0.3, 0.3, 0.45))
			continue
		_car(ci, car.pos, car.heading, t, true, pu.phase != "search", lights, (float(3 if c.kind == "suv" else 2) - float(c.hp)) * 18.0, c.kind)


static func _car(ci: CanvasItem, p: Vector2, ang: float, t: float, siren: bool, on: bool, lights: Array, dmg := 0.0, kind := "sedan") -> void:
	ci.draw_rect(Rect2(p + Vector2(3, 4) - Vector2(12, 6), Vector2(24, 12)), Pal.SHADOW)
	ci.draw_set_transform(p, ang)
	CityLife.body(ci, "suv" if kind == "suv" else "cop", Color("20242e"), 0.0, on, dmg, false)
	var red := int(t * 6.0) % 2 == 0
	if siren:
		var a := Color("ff2a2a") if (red or not on) else Color("2a6aff")
		var b := Color("2a6aff") if (red or not on) else Color("ff2a2a")
		ci.draw_rect(Rect2(-1, -5, 4, 4), a)
		ci.draw_rect(Rect2(-1, 1, 4, 4), b)
	ci.draw_set_transform(Vector2.ZERO, 0.0)
	if siren and on:
		ci.draw_circle(p, 18.0, Color(1.0, 0.2, 0.2, 0.10) if red else Color(0.2, 0.4, 1.0, 0.10))
		lights.append({"p": p, "r": 40.0})
