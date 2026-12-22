extends Node
## Arms in the inventory and Harbor Arms. Needs the Game autoload: run as a Driver autoload in a copy of the repo (see test_shops.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	check(Inventory.ITEMS.has("bolt_sniper") and Inventory.ITEMS.has("riot_gear") and Inventory.ITEMS.shotgun.size == 2, "inventory knows the new guns")
	var ids: Array = []
	for it in Shops.items_of("arms"):
		ids.append(it.id)
	check("magnum" in ids, "Harbor Arms stocks Arms gunshop items")
	check(ids.count("pistol") == 1 and not ("pump_shotgun" in ids) and ids.count("vest") == 1, "no duplicate pistol, shotgun or vest")
	Game.facts.first_gun = true
	Game.money = 20000
	check(Shops.buy(Game, "arms", "magnum").contains("Bought") and Inventory.count(Game, "carry", "magnum") == 1, "buy a magnum")
	check(Game.money == 20000 - Arms.price("magnum"), "magnum price matches Arms")
	check(Shops.items_of("blackmarket").size() > Shops.items_of("pawn").size() and Shops.items_of("armory").size() > 3, "black market and armory stock rare guns")
	Game.respect = 0
	check(Shops.buy(Game, "armory", "lmg").contains("Capos"), "armory needs rank")
	Game.respect = 100
	Game.money = 100000
	check(Shops.buy(Game, "armory", "lmg").contains("Bought"), "capo buys an LMG")
	check(Arms.price("rpg", "black") <= 125000 and Arms.price("pistol") == 1200, "prices on the modern scale")
	Game.money = 100000
	check(Shops.buy(Game, "blackmarket", "scope").contains("Bought") and "scope" in Game.facts.shop.owned, "buy a scope")
	check(Inventory.best_gun(Game) == "lmg", "best carried gun is what a fight uses")
	check(Inventory.best_gun(Game) != "", "best_gun never empty")
	print("ARMS SHOP TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
