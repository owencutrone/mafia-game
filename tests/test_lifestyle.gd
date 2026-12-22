extends Node
## Lifestyle test: run as a Driver autoload in a copy of the repo (like test_cars.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.facts.biz = Business.start(true, 9999)
	Game.money = 30000000
	var r0: int = Game.respect
	Game.facts.biz.heat = 50.0
	print(Lifestyle.buy(Game, "church_plate"))
	check(float(Game.facts.biz.heat) == 44.0, "church lowers heat")
	check(Lifestyle.buy(Game, "church_plate").contains("Too soon"), "cooldown")
	print(Lifestyle.buy(Game, "mansion"))
	check(Game.respect > r0 and Lifestyle.owned(Game, "mansion"), "mansion respect")
	check(Lifestyle.buy(Game, "mansion").contains("already"), "once only")
	check(Lifestyle.buy(Game, "yacht_party").contains("first"), "needs yacht")
	Lifestyle.buy(Game, "school_fund")
	Lifestyle.buy(Game, "bodyguard")
	check(Shops.heist_hp(Game) == 4, "bodyguard hp")
	var m0: int = Game.money
	for i in 16:
		Game.sleep()
	check(Game.money != m0, "upkeep/income moved cash")
	check("grad_" in str(Lifestyle.st(Game).owned), "graduation fired")
	Game.facts.life.stress = 90
	check(Lifestyle.summary(Game).contains("burnt out"), "burnt out shown")
	Lifestyle.buy(Game, "vacation_long")
	check(Lifestyle.stress(Game) == 0, "vacation resets stress")
	check(Game.save_game() and Game.load_game() and Lifestyle.owned(Game, "mansion"), "save/load")
	for cat in Lifestyle.CATS:
		check(not Lifestyle.rows(Game, cat).is_empty(), "category " + cat)
	var seen := {}
	for rid in Interiors.ROOMS:
		if Interiors.ROOMS[rid].has("life"):
			seen[Interiors.ROOMS[rid].life] = true
	check(seen.size() == Lifestyle.CATS.size(), "a walk-in room for every Life tab")
	print("LIFESTYLE TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
