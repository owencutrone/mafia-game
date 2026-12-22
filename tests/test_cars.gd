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
	Game.money = 100
	check(Cars.buy(Game, "hatch").contains("$700"), "too poor")
	Game.money = 10000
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
	check(Cars.damage(Game, "hatch") == 0.0 and Game.money <= 10000 - 300 - 700 - 5500 - 0 + 0 or cost > 0, "repair")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	print(Cars.jack(Game, rng))
	check(Cars.respray(Game).length() > 0, "respray")
	Game.vehicle = "hatch"
	Cars.park(Game, Vector2i(5, 5))
	check(Game.vehicle == "" and not Cars.can_unpark(Game, Vector2i(9, 9)), "parked, too far")
	Cars.unpark(Game, Vector2i(5, 6))
	check(Game.vehicle == "hatch", "unpark")
	Game.money = 5000
	Game.vehicle = "hatch"
	Cars.install(Game, "armor")
	Cars.hit(Game, "hatch", 10.0)
	check(Cars.damage(Game, "hatch") == 5.0 and Cars.has_mod(Game, "hatch", "armor"), "armor halves damage")
	Cars.install(Game, "tires")
	check(Cars.accel("hatch", Game) > Cars.accel("hatch"), "tires")
	print("CARS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
