extends Node
## The player sprite is Shawn (his row in Looks.PERRO_CAST) in the perro campaign and the old hero everywhere else,
## and clothes bought in a shop still go over it. Run: tools/run_tests.sh perro_hero_look
var ok := true


func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)


func _ready() -> void:
	Game.save_slot = 3
	Game.new_game("jackson", "", false, "perro")
	_matches("shawn")
	Game.facts["shop"] = {"outfit": "ff0000"}
	check(PixelPerson.look_for("player").suit == Color("ff0000"), "a bought outfit shows on Shawn")
	Game.new_game()
	_matches("player")
	Game.delete_slot(3)
	print("PERRO HERO LOOK TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


func _matches(id: String) -> void:
	var row: Dictionary = Looks.entry(id)
	var look := PixelPerson.look_for("player")
	check(look.skin == Color(Looks.SKIN[row.skin]) and look.suit == Color(row.outfit), "%s: the player is drawn as %s" % [Game.campaign, id])
