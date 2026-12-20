extends Node
## Replay test: run as a Driver autoload in a copy of the repo (like test_cars.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.META_PATH))
	Game.new_game("romano", "")
	check(Game.money == 20 and not Game.facts.has("replay"), "fresh start")
	var b := {"ending": ""}
	b.erase("ending")
	Endgame.take(b, Game, "taken_down")
	check(Game.finished_families().get("romano", "") == "Taken Down", "finish recorded")
	var fam := "kim" if Game.MULTI_FAMILY else "romano"
	Game.new_game(fam, "")
	check(Game.money == 320 and int(Game.facts.replay) == 1, "replay bonus")
	check(Game.save_game() and Game.load_game() and Game.gang == fam, "save still loads")
	var t: Node = load("res://scenes/title.tscn").instantiate()
	add_child(t)
	await get_tree().process_frame
	var found := false
	for n in t.find_children("*", "Button", true, false):
		if (n as Button).text == "Play another family":
			found = true
	check(found == Game.MULTI_FAMILY, "title button only with the family flag")
	for n in range(1, Game.SLOTS + 1):
		Game.delete_slot(n)
	Game.save_slot = 2
	Game.save_game()
	check(Game.latest_slot() == 2 and Game.free_slot() == 1 and Game.slot_info(2).contains("Kim" if Game.MULTI_FAMILY else "Santoro"), "slots: " + Game.slot_info(2))
	Game.money = 1
	check(Game.load_game(2) and Game.money == 320, "load slot 2")
	t.call("_overlay", Callable(t, "_credits_panel"))
	t.call("_overlay", Callable(t, "_slots_panel"))
	await get_tree().process_frame
	Game.delete_slot(2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.META_PATH))
	print("REPLAY TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
