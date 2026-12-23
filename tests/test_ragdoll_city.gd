extends Node
## In the real city: a bike crash throws the rider (ragdoll, then back up), a soft car crash does not, a hard one ejects,
## and driving into a walker knocks them down. Run as a Driver autoload.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func _ready() -> void:
	await get_tree().process_frame
	Settings.text_speed = 0
	Game.new_game("romano", "wheelman")
	Game.facts.intro_seen = true
	Game.facts.drive_tip_shown = true
	Game.vehicle = "sedan"
	Game.facts.garage = ["sedan", "bike"]
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	for i in 8: await get_tree().process_frame
	var c = get_tree().current_scene
	var v = c.view
	c._car.pos = v.player_pos
	c._report_crash(150.0, "wall", c._car.pos)
	check(not v.player_hidden and v.ragdolls.bodies.is_empty(), "a 150 crash in a sedan throws no one")
	var inj0: float = Crash.injury(Game)
	c._report_crash(360.0, "wall", c._car.pos)
	check(v.player_hidden and v.ragdolls.bodies.size() == 1, "a hard crash ejects the driver")
	check(Crash.injury(Game) > inj0, "being thrown hurts")
	for i in 150: await get_tree().process_frame
	await get_tree().create_timer(2.5).timeout
	check(not v.player_hidden, "driver is back after the fall")
	Game.vehicle = "bike"
	c._thrown_t = 0.0
	v.ragdolls.clear()
	c._report_crash(130.0, "wall", c._car.pos)
	check(v.player_hidden and v.ragdolls.bodies.size() == 1, "a bike rider is thrown at a modest crash")
	c._thrown_t = 0.0
	c._end_throw()
	# a walker in the road ahead is knocked down
	Game.vehicle = "sedan"
	v.ragdolls.clear()
	var p0: Dictionary = {}
	for p in v._life.peds:
		if p.speed > 0.0 and p.slot <= v._life.crowd and not v._life.at_work(p) and not p.inside:
			p0 = p
			break
	check(not p0.is_empty(), "a walker is out")
	var wp: Vector2 = v._life._perimeter(v._life._o(p0.block), p0.s, 3.0)
	c._car.pos = wp - Vector2(8, 0)
	c._car.heading = 0.0
	c._car.speed = 160.0
	c._car.velocity_world = Vector2(160, 0)
	c._walker_cd = 0.0
	c._hit_walkers(0.1)
	check(v.ragdolls.bodies.size() == 1 and p0.down > 0.0, "the car knocks the walker down")
	print("RAGDOLL CITY OK" if fails == 0 else "RAGDOLL CITY FAILED")
	get_tree().quit(0 if fails == 0 else 1)
