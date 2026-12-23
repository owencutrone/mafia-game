class_name CarPhysics
extends RefCounted
## Free driving on the city roads: Owen's drift model (design/tools/driving-sim/vp.gd, the "fixed" variant),
## with collisions against non-road tiles instead of physics bodies. Rules only, no drawing.
## Inputs: throttle/braking 0..1, steer_input -1..1, handbrake. Output: pos, heading, velocity_world, flags.

const TS := 48.0
const RADIUS := 11.0 # roads are one tile (48px) wide

var pos := Vector2.ZERO
var heading := 0.0
var velocity_world := Vector2.ZERO
var angular_velocity := 0.0
var steer_angle := 0.0
var speed := 0.0
var throttle := 0.0
var braking := 0.0
var steer_input := 0.0
var handbrake := false
var is_sliding := false
var is_drifting := false
var drift_angle := 0.0
var last_impact := 0.0 # speed (px/s) of the last wall hit, 0 when none this step
var last_normal := Vector2.ZERO # unit vector pointing away from the wall that was hit this step
var spin := 0.0 # extra yaw from a crash (rad/s): a spin-out; it decays and the tyres lose grip while it lasts

var engine_power := 900.0
var reverse_power := 420.0
var max_speed := 300.0
var max_reverse_speed := 120.0
var brake_force := 1400.0
var handbrake_force := 700.0
var engine_braking := 180.0
var steer_speed := 3.2
var steer_return_speed := 5.0
var max_steer_angle := 0.62
var steer_speed_falloff := 0.55
var lateral_grip := 7.5
var handbrake_lateral_grip := 1.2
var inertia := 1.0
var collision_bounce := 0.3
var collision_speed_loss := 0.45

var is_road: Callable = func(_t: Vector2i) -> bool: return true
var blockers: Array = [] # roundabout island centres (px): a solid disc of ISLAND_R around each
var solid_rect := Callable() # optional (tile) -> Rect2: the part of a non-road tile that is a wall (sidewalk edges are drivable)


## Car personality from the existing Cars tables: top speed from Cars.speed, snappiness from ACCEL,
## floatiness from BRAKE, slide from SKIDDY. `spd` is the final speed multiplier (damage, trouble, lent car).
func setup_for(id: String, game: Node, spd_mult: float) -> void:
	var base_spd := Cars.speed(game, id)
	max_speed = clampf(120.0 + 55.0 * base_spd, 150.0, 340.0) * spd_mult
	var acc := Cars.accel(id, game)
	engine_power = 700.0 * acc + 200.0
	var br := Cars.brake(id, game)
	brake_force = 1400.0 / br
	var sk := Cars.skiddy(id)
	var gr := Cars.grip(id, game)
	lateral_grip = 7.5 * gr / maxf(0.6, sk * 0.5 + 0.5)
	handbrake_lateral_grip = 1.2 / maxf(0.6, sk)
	if Cars.is_moto(id):
		steer_speed = 4.0 # bikes flick through corners
		max_steer_angle = 0.75
	else:
		steer_speed = 3.2
		max_steer_angle = 0.62
	inertia = (1.0 + (br - 1.0) * 0.4) * (0.6 + 0.4 * Cars.weight(id, game))


## A hit from another car or a kick from a wall: change velocity and throw the car into a spin.
func apply_impulse(new_velocity: Vector2, spin_kick: float) -> void:
	velocity_world = new_velocity
	spin = clampf(spin + spin_kick, -6.0, 6.0)
	speed = velocity_world.dot(Vector2.from_angle(heading))


func stop() -> void:
	spin = 0.0
	velocity_world = Vector2.ZERO
	speed = 0.0
	angular_velocity = 0.0
	steer_angle = 0.0
	throttle = 0.0
	braking = 0.0
	handbrake = false
	is_sliding = false
	is_drifting = false


func step(delta: float) -> void:
	last_impact = 0.0
	last_normal = Vector2.ZERO
	delta = minf(delta, 0.25) # a long hitch must not turn into a long jump
	var strongest := 0.0
	var n := ceili(delta / (1.0 / 50.0)) # sub-steps: at most 20 ms each, so a car never tunnels or overshoots top speed
	var normal := Vector2.ZERO
	for i in n:
		_step_once(delta / n)
		if last_impact > strongest:
			strongest = last_impact
			normal = last_normal
	last_impact = strongest
	last_normal = normal


## A car that ended up inside a wall (shoved by traffic, spun by a hit) is moved to the nearest free spot.
func unstick() -> void:
	if not _blocked(pos):
		return
	for r in range(2, 60, 2):
		for k in 16:
			var q := pos + Vector2.from_angle(TAU * k / 16.0) * float(r)
			if not _blocked(q):
				pos = q
				return


## Move by an offset (a traffic shove) without ever ending up inside a wall.
func nudge(off: Vector2) -> void:
	var q := pos + off
	if not _blocked(q):
		pos = q
	elif not _blocked(pos + Vector2(off.x, 0.0)):
		pos += Vector2(off.x, 0.0)
	elif not _blocked(pos + Vector2(0.0, off.y)):
		pos += Vector2(0.0, off.y)


func _step_once(delta: float) -> void:
	unstick()
	_steer(delta)
	_engine(delta)
	_grip(delta)
	_rot(delta)
	_integrate(delta)
	_drift()


func _steer(delta: float) -> void:
	var sf := clampf(absf(speed) / max_speed, 0.0, 1.0)
	var t := steer_input * max_steer_angle * (1.0 - sf * steer_speed_falloff)
	if absf(steer_input) > 0.01:
		steer_angle = move_toward(steer_angle, t, steer_speed * delta)
	else:
		steer_angle = move_toward(steer_angle, 0.0, steer_return_speed * delta)


func _engine(delta: float) -> void:
	var f := 0.0
	if throttle > 0.01:
		f += throttle * engine_power if speed >= -20.0 else throttle * brake_force * 0.8
	if braking > 0.01:
		if speed > 20.0:
			f -= braking * brake_force
		elif speed > -max_reverse_speed:
			f -= braking * reverse_power
	if throttle < 0.01 and braking < 0.01:
		f -= signf(speed) * engine_braking * clampf(absf(speed) / 60.0, 0.0, 1.0)
	if handbrake:
		f -= signf(speed) * handbrake_force
	var fv := Vector2.from_angle(heading)
	velocity_world += fv * f * delta
	var fs := velocity_world.dot(fv)
	if fs > max_speed:
		velocity_world -= fv * (fs - max_speed)
	speed = clampf(velocity_world.dot(fv), -max_reverse_speed, max_speed)


func _grip(delta: float) -> void:
	var fv := Vector2.from_angle(heading)
	var rv := fv.rotated(PI * 0.5)
	var fw := velocity_world.dot(fv)
	var lat := velocity_world.dot(rv)
	var g := handbrake_lateral_grip if handbrake else lateral_grip
	g *= 1.0 - clampf(absf(speed) / max_speed, 0.0, 1.0) * 0.25
	g /= 1.0 + absf(spin) * 0.8 # spinning out: the tyres let go
	lat *= exp(-g * delta)
	velocity_world = fv * fw + rv * lat


func _rot(delta: float) -> void:
	if absf(spin) > 0.01:
		heading = wrapf(heading + spin * delta, -PI, PI)
		spin = move_toward(spin, 0.0, (1.6 + absf(speed) / max_speed * 1.2) * delta)
	if absf(speed) < 12.0:
		angular_velocity = move_toward(angular_velocity, 0.0, 8.0 * delta)
		return
	var sr := clampf(absf(speed) / max_speed, 0.0, 1.0)
	var tav := (steer_angle / max_steer_angle) * steer_speed * (1.0 - sr * 0.45) * signf(speed)
	angular_velocity = clampf(angular_velocity + (tav - angular_velocity) * (6.0 / inertia) * delta, -steer_speed * 1.8, steer_speed * 1.8)
	heading = wrapf(heading + angular_velocity * delta, -PI, PI)


func _blocked(p: Vector2) -> bool:
	for b in blockers:
		if (b as Vector2).distance_squared_to(p) < (30.0 + RADIUS) * (30.0 + RADIUS):
			return true
	var x0 := int(floor((p.x - RADIUS) / TS))
	var x1 := int(floor((p.x + RADIUS) / TS))
	var y0 := int(floor((p.y - RADIUS) / TS))
	var y1 := int(floor((p.y + RADIUS) / TS))
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			if is_road.call(Vector2i(tx, ty)):
				continue
			var wall := Rect2(tx * TS, ty * TS, TS, TS)
			if solid_rect.is_valid():
				wall = solid_rect.call(Vector2i(tx, ty))
			var cx := clampf(p.x, wall.position.x, wall.end.x)
			var cy := clampf(p.y, wall.position.y, wall.end.y)
			if Vector2(cx, cy).distance_squared_to(p) < RADIUS * RADIUS:
				return true
	return false


## Move axis by axis so the car slides along walls instead of sticking; a hit bounces and bleeds speed.
func _integrate(delta: float) -> void:
	var fv := Vector2.from_angle(heading)
	var rv := fv.rotated(PI * 0.5)
	var move := velocity_world * delta
	var hit := false
	var impact := 0.0
	var normal := Vector2.ZERO
	var nx := pos + Vector2(move.x, 0.0)
	if _blocked(nx):
		impact = maxf(impact, absf(velocity_world.x))
		normal.x = -signf(velocity_world.x)
		velocity_world.x *= -collision_bounce
		hit = true
	else:
		pos = nx
	var ny := pos + Vector2(0.0, move.y)
	if _blocked(ny):
		impact = maxf(impact, absf(velocity_world.y))
		normal.y = -signf(velocity_world.y)
		velocity_world.y *= -collision_bounce
		hit = true
	else:
		pos = ny
	if hit:
		last_impact = impact
		last_normal = normal.normalized() if normal != Vector2.ZERO else Vector2.ZERO
		if last_normal != Vector2.ZERO and impact > 80.0:
			spin = clampf(spin + Crash.spin_kick(heading, last_normal, impact) * 0.6, -6.0, 6.0)
		velocity_world *= 1.0 - collision_speed_loss * clampf(impact / max_speed, 0.1, 1.0)
		angular_velocity *= 0.5
		for i in 6: # a car pinned inside a wall by rotation is pushed back out
			if not _blocked(pos):
				break
			pos -= velocity_world.normalized() * 1.5 if velocity_world.length() > 1.0 else Vector2.ZERO
	speed = velocity_world.dot(fv)


func _drift() -> void:
	if absf(speed) < 8.0:
		drift_angle = 0.0
		is_sliding = false
		is_drifting = false
		return
	var fv := Vector2.from_angle(heading)
	var rv := fv.rotated(PI * 0.5)
	drift_angle = atan2(velocity_world.dot(rv), absf(velocity_world.dot(fv)) + 0.001)
	is_sliding = absf(drift_angle) > 0.18
	is_drifting = absf(drift_angle) > 0.55


## On foot: straight movement along the roads, no drift, no bounce.
func walk(dir: Vector2, spd: float, delta: float) -> void:
	last_impact = 0.0
	velocity_world = dir.normalized() * spd if dir != Vector2.ZERO else Vector2.ZERO
	speed = 0.0
	is_sliding = false
	is_drifting = false
	var nx := pos + Vector2(velocity_world.x * delta, 0.0)
	if not _blocked(nx):
		pos = nx
	var ny := pos + Vector2(0.0, velocity_world.y * delta)
	if not _blocked(ny):
		pos = ny
