extends Node
## Medkits (Driver autoload): bought at Harbor Arms, carried in a pocket slot, M heals 2 HP in street fights and heists, never above your start HP.
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.money = 10000
	Game.facts["first_gun"] = true
	check(Inventory.ITEMS.has("medkit") and Inventory.ITEMS.medkit.kind == "aid", "medkit is an inventory item")
	check(Shops.item("arms", "medkit").get("gun", "") == "medkit", "Harbor Arms sells it")
	check(PlayerGear.medkits(Game) == 0 and not PlayerGear.use_medkit(Game), "none to start with")
	Inventory.add(Game, "medkit", 2)
	check(PlayerGear.medkits(Game) == 2, "two in your pockets")
	var f := StreetFight.new()
	f.msg = Label.new()
	add_child(f)
	f.player.hp = 1
	check(f.medkit() and f.player.hp == 3 and PlayerGear.medkits(Game) == 1, "street fight: +2 HP, one kit used")
	check(not f.medkit(), "not again within the patch-up delay")
	f.step(1.0, Vector2.ZERO, Vector2.INF)
	check(f.medkit() and f.player.hp == 4 and PlayerGear.medkits(Game) == 0, "capped at your starting HP, last kit used")
	check(not f.medkit(), "no kits left")
	f.queue_free()
	Inventory.add(Game, "medkit")
	var full := StreetFight.new()
	full.msg = Label.new()
	add_child(full)
	check(not full.medkit() and PlayerGear.medkits(Game) == 1, "a full-health player keeps the kit")
	print("PASS" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
