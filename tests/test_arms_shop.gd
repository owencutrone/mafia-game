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
	Game.money = 1000
	check(Shops.buy(Game, "arms", "magnum").contains("Bought") and Inventory.count(Game, "carry", "magnum") == 1, "buy a magnum")
	check(Game.money == 1000 - Arms.price("magnum"), "magnum price matches Arms")
	print("ARMS SHOP TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
