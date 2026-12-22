extends Node
## Inventory test: run as a Driver autoload in a copy of the repo (like test_cars.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.facts.first_gun = true   # the arms store wants proof you have held a gun (range quest)
	Game.vehicle = "hatch"
	Game.money = 5000
	check(Cars.CARS.hatch.trunk == 6 and Inventory.cap(Game, "trunk") == 6, "trunk cap from car stats")
	check(Shops.buy(Game, "arms", "pistol").contains("Bought"), "buy pistol")
	check(Inventory.count(Game, "carry", "pistol") == 1, "pistol in pockets")
	for i in 5:
		Inventory.add(Game, "pistol")
	check(Inventory.used(Game, "carry") == 4 and Inventory.count(Game, "stash", "pistol") == 2, "overflow to stash")
	check(Inventory.move(Game, "city", "pistol", "carry", "trunk").contains("trunk"), "to trunk")
	check(Inventory.move(Game, "city", "pistol", "stash", "carry") != "" and Inventory.count(Game, "stash", "pistol") == 2, "stash unreachable in city")
	check(Inventory.move(Game, "hideout", "pistol", "stash", "trunk").contains("trunk"), "stash to trunk at hideout")
	Inventory.add(Game, "shotgun")
	Inventory.add(Game, "vest")
	check(Inventory.stop_risk(Game) != "None", "risk word with guns")
	# crew loadout lowers risk
	Game.crew = Crew.new()
	Game.crew.hire("vince", 2.0, 5.0, 50)
	var before: float = Game.crew.death_chance("vince", 6, Game.day)
	var g := Inventory.give(Game, "hideout", "vince", "shotgun", "stash")
	check(g.contains("takes"), "give shotgun: " + g)
	Inventory.give(Game, "hideout", "vince", "vest", "stash")
	check(Game.crew.death_chance("vince", 6, Game.day) < before, "loadout lowers death chance")
	check(Crew.risk_word(0.0) == "Low", "words only")
	check(Inventory.take_back(Game, "vince", "gun").contains("back"), "take back")
	# police
	Game.facts.biz = {"heat": 100.0}
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var hit := false
	for i in 20:
		Inventory.add(Game, "pistol")
		Inventory.move(Game, "city", "pistol", "carry", "trunk")
		if Inventory.end_day(Game, rng) != "":
			hit = true
			break
	check(hit and Inventory.guns_in(Game, "trunk") == 0, "traffic stop seizes trunk guns")
	Inventory.add(Game, "revolver")
	Inventory.give(Game, "city", "vince", "revolver", "carry")
	check(Game.save_game() and Game.load_game(), "save/load")
	check(Inventory.loadout(Game, "vince").gun == "revolver", "loadout survives save")
	check(Inventory.cap(Game, "stash") == 30, "stash cap after load")
	print("INVENTORY TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
