class_name StreetProps
## Smashable street props (cones, bins, barriers) along straight stretches of road. Drive into one and it
## flies off, rattles the car a little and makes a noise; it comes back 90 s later. Pure data + draw, no audio.
## props: [{pos, kind, rot, state: 0 standing | 1 flying | 2 gone, vel, t, spin}]

const TS := 48.0
const RADIUS := 13.0
const RESPAWN := 90.0
const KINDS := ["cone", "cone", "bin", "fence"]


static func build(city: City) -> Array:
	var out: Array = []
	for y in range(1, City.H - 1):
		for x in range(1, City.W - 1):
			var p := Vector2i(x, y)
			if not city.is_road(p):
				continue
			var h := (x * 73856093) ^ (y * 19349663)
			if posmod(h, 100) >= 7:
				continue
			var horiz := city.is_road(p + Vector2i(1, 0)) and city.is_road(p - Vector2i(1, 0))
			var vert := city.is_road(p + Vector2i(0, 1)) and city.is_road(p - Vector2i(0, 1))
			if horiz == vert:
				continue # corner, junction or dead end: keep clear
			var c := (Vector2(p) + Vector2(0.5, 0.5)) * TS
			var side := 1.0 if posmod(h >> 8, 2) == 0 else -1.0
			var off := Vector2(0, side * 16.0) if horiz else Vector2(side * 16.0, 0)
			out.append({"pos": c + off, "home": c + off, "kind": KINDS[posmod(h >> 4, KINDS.size())], "rot": 0.0, "state": 0, "vel": Vector2.ZERO, "t": 0.0, "spin": 0.0})
	return out


## The car at `pos` moving at `vel` hits a standing prop: knock it away, return it ({} when nothing was hit).
static func smash(props: Array, pos: Vector2, vel: Vector2) -> Dictionary:
	for pr in props:
		if pr.state == 0 and pr.pos.distance_to(pos) < RADIUS + 8.0:
			pr.state = 1
			pr.t = 0.0
			var dir := vel.normalized() if vel.length() > 1.0 else Vector2.RIGHT
			pr.vel = dir * (vel.length() * 0.9 + 60.0) + dir.orthogonal() * (pr.pos - pos).dot(dir.orthogonal()) * 6.0
			pr.spin = 12.0 if pr.pos.x > pos.x else -12.0
			return pr
	return {}


## Speed kept after hitting a prop: cones barely slow you, a bin or barrier a bit more.
static func drag(kind: String) -> float:
	return {"cone": 0.97, "bin": 0.9, "fence": 0.93}.get(kind, 0.95)


static func update(props: Array, delta: float) -> void:
	for pr in props:
		if pr.state == 0:
			continue
		pr.t += delta
		if pr.state == 1:
			pr.pos += pr.vel * delta
			pr.vel *= maxf(0.0, 1.0 - 2.5 * delta)
			pr.rot += pr.spin * delta
			if pr.t > 1.2:
				pr.state = 2
		elif pr.t > RESPAWN + 1.2:
			pr.state = 0
			pr.rot = 0.0
			pr.pos = pr.get("home", pr.pos)


static func draw(ci: CanvasItem, props: Array, vr: Rect2) -> void:
	for pr in props:
		if pr.state == 2 or not vr.grow(40.0).has_point(pr.pos):
			continue
		var a: float = 1.0 if pr.state == 0 else clampf(1.2 - pr.t, 0.0, 1.0)
		ci.draw_set_transform(pr.pos, pr.rot)
		match pr.kind:
			"cone":
				ci.draw_colored_polygon(PackedVector2Array([Vector2(0, -7), Vector2(-5, 5), Vector2(5, 5)]), Color(0.95, 0.45, 0.1, a))
				ci.draw_rect(Rect2(-3, -1, 6, 2), Color(1, 1, 1, a))
				ci.draw_rect(Rect2(-6, 5, 12, 2), Color(0.15, 0.15, 0.15, a))
			"bin":
				ci.draw_rect(Rect2(-5, -6, 10, 12), Color(0.35, 0.4, 0.38, a))
				ci.draw_rect(Rect2(-6, -8, 12, 3), Color(0.25, 0.28, 0.27, a))
			_:
				ci.draw_rect(Rect2(-9, -3, 18, 5), Color(0.9, 0.9, 0.9, a))
				for i in 3:
					ci.draw_rect(Rect2(-9 + i * 7, -3, 4, 5), Color(0.85, 0.15, 0.1, a))
				ci.draw_rect(Rect2(-8, 2, 2, 5), Color(0.3, 0.3, 0.3, a))
				ci.draw_rect(Rect2(6, 2, 2, 5), Color(0.3, 0.3, 0.3, a))
		ci.draw_set_transform(Vector2.ZERO)
