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
	Game.new_game("kim", "")
	check(Game.money == 320 and int(Game.facts.replay) == 1, "replay bonus")
	check(Game.save_game() and Game.load_game() and Game.gang == "kim", "save still loads")
	var t: Node = load("res://scenes/title.tscn").instantiate()
	add_child(t)
	await get_tree().process_frame
	var found := false
	for n in t.find_children("*", "Button", true, false):
		if (n as Button).text == "Play another family":
			found = true
	check(found, "title button")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.META_PATH))
	print("REPLAY TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
