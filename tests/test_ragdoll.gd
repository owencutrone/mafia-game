extends Node
## Ragdoll-lite: bodies slide under friction and settle, walls stop them, shots shove fighters, bikes throw riders early.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func _ready() -> void:
	await get_tree().process_frame
	var rg := Ragdoll.new()
	var look := PixelPerson.look_for("sal")
	var b := rg.launch(Vector2(100, 100), Vector2(300, 0), look)
	for i in 600:
		rg.step(1.0 / 60.0)
	check(b.pos.x > 150.0 and b.pos.x < 100.0 + 300.0 / Ragdoll.FRICTION + 2.0, "slides about v/friction and stops: %f" % b.pos.x)
	check(b.settle >= 0.99 and b.vel == Vector2.ZERO, "body settles")
	check(not rg.moving(), "nothing moving once settled")
	for i in 600:
		rg.step(1.0 / 60.0)
	check(rg.bodies.is_empty(), "lying bodies are cleaned up")
	# wall: stops it short and bounces back
	rg.solid = func(p: Vector2) -> bool: return p.x > 160.0
	var w := rg.launch(Vector2(100, 100), Vector2(400, 0), look)
	for i in 300:
		rg.step(1.0 / 60.0)
	check(w.pos.x <= 160.0, "wall stops the body: %f" % w.pos.x)
	# cap
	var r2 := Ragdoll.new()
	for i in 30:
		r2.launch(Vector2(i, 0), Vector2(50, 0), look)
	check(r2.bodies.size() == Ragdoll.MAX_BODIES, "body count capped")
	check(Ragdoll.walker_hit(100.0) and not Ragdoll.walker_hit(30.0), "slow cars only bump walkers")
	var v := Ragdoll.car_hit_velocity(Vector2(200, 0), Vector2.ZERO, Vector2(10, 5), 1.0)
	check(v.x > 100.0 and v.length() <= Ragdoll.MAX_SPEED, "walker thrown the way the car goes")
	# bikes throw the rider at a lower impact than a car throws its driver
	check(Ragdoll.is_bike("bike") and Ragdoll.is_bike("scooter") and not Ragdoll.is_bike("sedan"), "bike kinds")
	check(Ragdoll.thrown(Game, "bike", 220.0) and not Ragdoll.thrown(Game, "sedan", 220.0), "bike rider thrown at 220, sedan driver not")
	check(Ragdoll.is_bike("sportbike") and Ragdoll.thrown(Game, "sportbike", 1000.0) and not Ragdoll.thrown(Game, "sportbike", 5.0), "motos use Cars.crash_throw")
	check(Ragdoll.thrown(Game, "sedan", 340.0), "hard crash ejects a driver")
	check(Ragdoll.thrown_injury(300.0, true) > Ragdoll.thrown_injury(300.0, false), "bikes hurt more")
	# shot reactions: live man flinches then recovers, dead man skids along the bullet and stays
	var k := Vector2(100, 0)
	check(Ragdoll.shot_offset(k, 0.11, false).x > 0.0 and Ragdoll.shot_offset(k, 1.0, false).length() < 0.01, "flinch recovers")
	var d1 := Ragdoll.shot_offset(k, 0.3, true)
	var d2 := Ragdoll.shot_offset(k, 3.0, true)
	check(d1.x > 0.0 and d2.x > d1.x and d2.x < 100.0 / Ragdoll.FRICTION + 0.1, "dead body skids and stops")
	check(Ragdoll.kick_for("shotgun") > Ragdoll.kick_for("pistol"), "shotgun shoves harder")
	# peds hit by a car are knocked down, drawn as ragdolls and get up again
	var city := City.new()
	var life := CityLife.new()
	life.setup(city)
	life.crowd = 1.0
	life.hour = 12.0
	var p0: Dictionary = {}
	for p in life.peds:
		if p.speed > 0.0 and not life.at_work(p):
			p0 = p
			break
	var at := life._perimeter(life._o(p0.block), p0.s, 3.0)
	var got := life.knock_down(at, 10.0)
	check(got.size() >= 1 and p0.down > 0.0, "walker knocked down")
	check(life.knock_down(at, 10.0).filter(func(h): return h.pos == at).is_empty(), "already-down walker is not hit twice")
	var s0: float = p0.s
	life.update(1.0)
	check(p0.s == s0, "a walker on the ground does not walk")
	life.update(10.0)
	check(p0.down <= 0.0, "walker gets up")
	print("ragdoll tests done, fails=", fails)
	get_tree().quit(1 if fails > 0 else 0)
