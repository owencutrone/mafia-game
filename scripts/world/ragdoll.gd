class_name Ragdoll
extends RefCounted
## Top-down "ragdoll-lite": no joints, just a body with momentum that tumbles, slides under friction and settles.
## Loose bodies (people thrown by cars, riders thrown off bikes, ejected drivers) live in an instance; shot reactions on
## fighters are stateless offsets (kick + age), so a fight costs nothing extra. Drawing uses PixelPerson.draw_ragdoll.

const FRICTION := 3.2        # 1/s: speed decays like exp(-FRICTION * t)
const SPIN_DRAG := 2.4
const BOUNCE := 0.4          # share of speed kept (reflected) after hitting a wall
const SETTLE_SPEED := 22.0   # px/s below which the body lies still
const LIE_TIME := 5.0        # seconds a settled body stays before it is gone
const MAX_BODIES := 10
const MAX_SPEED := 520.0
const EJECT_CLOSING := 300.0 # px/s of closing speed at which a car crash throws the driver through the screen
const WALK_HIT_SPEED := 70.0 # a car this fast knocks a walker down

var bodies: Array = []       # {pos, vel, ang, spin, t, settle, look, hide, kind}
var solid: Callable = Callable()  # (Vector2) -> bool, true if a body cannot be there


func clear() -> void:
	bodies.clear()


## Throw a person. Returns the body (callers read .pos / .settle). Oldest body goes when the cap is hit.
func launch(pos: Vector2, vel: Vector2, look: Dictionary, kind := "thrown", spin := 0.0) -> Dictionary:
	if vel.length() > MAX_SPEED:
		vel = vel.normalized() * MAX_SPEED
	var sp := spin if spin != 0.0 else clampf(vel.length() / 45.0, 2.0, 11.0) * (1.0 if (int(pos.x + pos.y) % 2 == 0) else -1.0)
	var b := {"pos": pos, "vel": vel, "ang": vel.angle(), "spin": sp, "t": 0.0, "settle": 0.0, "look": look, "kind": kind, "lying": 0.0}
	bodies.append(b)
	while bodies.size() > MAX_BODIES:
		bodies.pop_front()
	return b


func step(delta: float) -> void:
	var keep: Array = []
	for b in bodies:
		b.t += delta
		var sp: float = (b.vel as Vector2).length()
		if sp > SETTLE_SPEED:
			var np: Vector2 = b.pos + b.vel * delta
			if solid.is_valid() and solid.call(np) and not solid.call(b.pos):
				# reflect off whichever axis is blocked; a wall costs most of the speed
				var vx: Vector2 = b.vel
				if not solid.call(b.pos + Vector2(vx.x, 0) * delta):
					b.vel = Vector2(vx.x, -vx.y) * BOUNCE
				elif not solid.call(b.pos + Vector2(0, vx.y) * delta):
					b.vel = Vector2(-vx.x, vx.y) * BOUNCE
				else:
					b.vel = -vx * BOUNCE
				b.spin = -float(b.spin) * 0.5
			else:
				b.pos = np
			b.vel = (b.vel as Vector2) * exp(-FRICTION * delta)
			b.ang += float(b.spin) * delta
			b.spin = float(b.spin) * exp(-SPIN_DRAG * delta)
			b.settle = clampf(1.0 - sp / 160.0, 0.0, 0.7)
		else:
			b.vel = Vector2.ZERO
			b.spin = float(b.spin) * exp(-8.0 * delta)
			b.ang += float(b.spin) * delta
			b.settle = minf(1.0, float(b.settle) + delta * 3.0)
			b.lying += delta
		if float(b.lying) < LIE_TIME:
			keep.append(b)
	bodies = keep


## True while some body is still moving (callers can skip redraws when nothing is).
func moving() -> bool:
	for b in bodies:
		if (b.vel as Vector2).length() > SETTLE_SPEED:
			return true
	return false


func draw(ci: CanvasItem, vr: Rect2, scale := 0.6) -> void:
	for b in bodies:
		if b.get("hide", false) or not vr.grow(30).has_point(b.pos):
			continue
		PixelPerson.draw_ragdoll(ci, b.pos, b.look, b.ang, b.t, b.settle, scale)


## Launch velocity for a walker hit by a car: along the car's travel, a bit sideways away from its centreline.
static func car_hit_velocity(car_vel: Vector2, car_pos: Vector2, walker_pos: Vector2, car_mass := 1.0) -> Vector2:
	var away := (walker_pos - car_pos).normalized()
	var dir := (car_vel.normalized() * 0.8 + away * 0.35).normalized()
	return dir * clampf(car_vel.length() * (0.7 + 0.3 * car_mass), 90.0, MAX_SPEED)


## Does a car hit at this speed knock a walker over?
static func walker_hit(car_speed: float) -> bool:
	return absf(car_speed) >= WALK_HIT_SPEED


## Does a crash at `closing` fling the person in the car out? Bikes and scooters throw their rider early, armour holds on.
static func thrown(game: Node, vehicle: String, closing: float) -> bool:
	if Cars.is_moto(vehicle):
		return Cars.crash_throw(game, vehicle, closing) # light bikes throw sooner
	if is_bike(vehicle):
		return closing >= (90.0 if vehicle == "scooter" else 110.0)
	return closing >= EJECT_CLOSING * (1.45 if Cars.has_mod(game, vehicle, "armor") else 1.0)


## Two wheels: the rider has nothing round him.
static func is_bike(vehicle: String) -> bool:
	return Cars.is_moto(vehicle) or vehicle in ["bike", "scooter"] or str(Cars.CARS.get(vehicle, {}).get("class", "")) == "moto"


## Extra injury (0..100) for being thrown at this speed; helmets are not modelled, bikes are less forgiving than cars.
static func thrown_injury(speed: float, bike := false) -> float:
	return clampf(speed / 9.0, 4.0, 40.0) * (1.25 if bike else 1.0)


## Shot reactions for fighters: power is px of initial shove. Pistol shoves a little, shotgun a lot.
static func kick_for(weapon_class: String) -> float:
	return {"shotgun": 190.0, "rifle": 130.0, "smg": 80.0, "revolver": 110.0}.get(weapon_class, 85.0)


## Where a shot fighter is drawn relative to where he stands. A live one flinches (jolts, then recovers);
## a dead one skids away along the bullet and stays there.
static func shot_offset(kick: Vector2, age: float, dead: bool) -> Vector2:
	if kick == Vector2.ZERO:
		return Vector2.ZERO
	if dead:
		return kick * (1.0 - exp(-FRICTION * age)) / FRICTION
	var a := clampf(age / 0.22, 0.0, 1.0)
	return kick * 0.1 * sin(a * PI)
