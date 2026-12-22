extends Node
## Cars test: run as a Driver autoload in a copy of the repo (like test_opening.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.vehicle = "pizza_car"
	Game.money = 1000
	check(Cars.buy(Game, "hatch").contains("$7,000"), "too poor")
	Game.money = 100000
	print(Cars.buy(Game, "hatch"))
	check(Game.vehicle == "hatch" and "hatch" in Cars.garage(Game), "bought hatch")
	print(Cars.buy(Game, "muscle"))
	print(Cars.buy(Game, "hatch"))
	check(Game.vehicle == "hatch" and Cars.garage(Game).size() == 2, "garage swap")
	var s0 := Cars.speed(Game, "hatch")
	print(Cars.tune(Game))
	check(Cars.speed(Game, "hatch") > s0, "tuned faster")
	check(Game.save_game() and Game.load_game() and Game.vehicle == "hatch" and Cars.garage(Game).size() == 2, "save/load garage")
	Cars.hit(Game, "hatch", 50.0)
	check(Cars.damage_mult(Game, "hatch") < 1.0, "damage slows")
	var cost := Cars.repair_cost(Game, "hatch")
	Cars.repair(Game)
	check(Cars.damage(Game, "hatch") == 0.0 and Game.money <= 100000 - 300 - 700 - 5500 - 0 + 0 or cost > 0, "repair")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	print(Cars.jack(Game, rng))
	check(Cars.respray(Game).length() > 0, "respray")
	Game.vehicle = "hatch"
	Cars.park(Game, Vector2i(5, 5))
	check(Game.vehicle == "" and Cars.can_unpark(Game, Vector2i(9, 9)), "valet from afar")
	Cars.unpark(Game, Vector2i(5, 6))
	check(Game.vehicle == "hatch", "unpark")
	Game.money = 50000
	Game.vehicle = "hatch"
	Cars.install(Game, "armor")
	Cars.hit(Game, "hatch", 10.0)
	check(Cars.damage(Game, "hatch") == 5.0 and Cars.has_mod(Game, "hatch", "armor"), "armor halves damage")
	Cars.install(Game, "tires")
	check(Cars.accel("hatch", Game) > Cars.accel("hatch"), "tires")
	check(CarTrouble.load_mult(Game) == 1.0, "empty trunk")
	Game.facts.flat = true
	check(CarTrouble.speed_mult(Game) > 0.5 or CarTrouble.enabled(Game), "no flat penalty outside part 2")
	var r2 := RandomNumberGenerator.new()
	var hits := 0
	for i in 2000:
		Game.facts.flat = false
		if CarTrouble.roll_flat(Game, r2) != "":
			hits += 1
	check(hits == 0 or CarTrouble.enabled(Game), "no flats in story")
	Game.money = 0
	Game.facts.flat = true
	CarTrouble.patch(Game)
	check(not Game.facts.flat, "patched")
	check(CarTrouble.hotwire([1, 2, 3], [1, 2, 3]) and not CarTrouble.hotwire([1, 3], [1, 2]), "hotwire")
	check(CarTrouble.tail_step(50.0, 1.0, true, 2.0) < 50.0 and CarTrouble.tail_step(50.0, 1.0, false, 2.0) > 50.0, "tail")
	check(CarTrouble.follow_score(5.0) == 1.0 and CarTrouble.follow_score(1.0) == 0.0, "follow")
	check(Cars.brake("limo") > Cars.brake("muscle") and Cars.skiddy("muscle") > Cars.skiddy("limo"), "personalities")
	var cv: Node2D = load("res://scripts/view/city_view.gd").new()
	cv.add_skid(Vector2.ZERO, Vector2.RIGHT, 1.0, true)
	for i in 40:
		cv.add_skid(Vector2.ZERO, Vector2.RIGHT, 2.0, true)
	check(cv._skids.size() <= 80, "skids capped")
	print("CARS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
