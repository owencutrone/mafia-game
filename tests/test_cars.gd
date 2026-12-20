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
	print("CARS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
