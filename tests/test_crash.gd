extends Node
## Crash realism: momentum exchange, damage from closing speed, spin-outs, injury, damage states.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func _ready() -> void:
	await get_tree().process_frame
	# head-on equal masses: both stop-ish, closing is the sum
	var r := Crash.exchange(Vector2(100, 0), 1.0, Vector2(-100, 0), 1.0, Vector2(-1, 0), 0.0)
	check(is_equal_approx(r.closing, 200.0), "closing speed head-on is 200: %f" % r.closing)
	check(absf(r.va.x) < 0.01 and absf(r.vb.x) < 0.01, "inelastic equal masses stop dead")
	# heavy truck barely slows, light car is thrown back
	var t := Crash.exchange(Vector2(100, 0), 1.0, Vector2.ZERO, 2.4, Vector2(-1, 0), 0.35)
	check(t.va.x < 10.0, "light car is stopped dead by a stationary truck: %f" % t.va.x)
	check(t.vb.x > 0.0 and t.vb.x < 100.0 * 0.5, "truck shoved but less than the car lost: %f" % t.vb.x)
	# moving apart: nothing happens
	var a := Crash.exchange(Vector2(-50, 0), 1.0, Vector2(50, 0), 1.0, Vector2(-1, 0))
	check(a.closing <= 0.0 and a.va == Vector2(-50, 0), "cars moving apart do not collide")
	# damage grows with speed, quadratically, and a tap does nothing
	check(Crash.damage_for(20.0) == 0.0, "a tap does no damage")
	check(Crash.damage_for(240.0) > 3.0 * Crash.damage_for(120.0), "double speed is much worse")
	check(Crash.damage_for(300.0, true) < Crash.damage_for(300.0), "armour helps")
	check(Crash.injury_for(80.0) == 0.0 and Crash.injury_for(280.0) > 20.0, "only hard hits hurt you")
	check(Crash.state(0) == "clean" and Crash.state(20) == "dented" and Crash.state(60) == "smoking" and Crash.state(90) == "wrecked", "damage states")
	# glancing hit spins more than a head-on
	check(absf(Crash.spin_kick(0.0, Vector2(1, 0), 200.0)) < 0.01, "head-on does not spin")
	check(absf(Crash.spin_kick(0.0, Vector2(0.7, 0.7).normalized(), 200.0)) > 1.0, "glancing hit spins")
	# physics: wall at speed gives an impact, a normal, a spin and slows the car
	var c := CarPhysics.new()
	c.is_road = func(tl: Vector2i) -> bool: return tl.y == 0 and tl.x >= 0 and tl.x < 40
	c.pos = Vector2(48 * 2 + 24, 24)
	c.heading = 0.4
	var hit := false
	for i in 400:
		c.throttle = 1.0
		c.step(1.0 / 60.0)
		if c.last_impact > 80.0:
			hit = true
			check(c.last_normal.y < 0.0, "wall normal points back into the road")
			check(absf(c.spin) > 0.05, "angled wall hit spins the car: %f" % c.spin)
			break
	check(hit, "driving at the kerb registers an impact")
	for i in 240:
		c.throttle = 0.0
		c.step(1.0 / 60.0)
	check(absf(c.spin) < 0.05, "spin dies down")
	check(is_finite(c.pos.x) and is_finite(c.heading), "no NaN")
	# injury persists, slows and heals
	Game.facts.erase("injury")
	Crash.injure(Game, 50.0)
	check(Crash.body_mult(Game) < 0.9, "injured people move slower")
	Crash.heal(Game, 100.0)
	check(Crash.body_mult(Game) == 1.0, "injury heals")
	print("test_crash: ", "OK" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails > 0 else 0)
