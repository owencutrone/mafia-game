extends Node
## Street regulars test: run as a Driver autoload in a copy of the repo (like test_opening.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.story = 12
	var met := 0
	for d in ["D", "H", "R", "S", "Y", "X", "B"]:
		for i in 6:
			Game.start_encounter(d)
			var street: bool = Game.facts.has("street")
			var r: Dictionary = Game.talk("stranger", "")
			check(r.text != "", "encounter text in " + d)
			if street:
				met += 1
			elif not r.options.is_empty():
				Game.talk("stranger", r.options[0][1])
	check(met > 5, "met street regulars (%d)" % met)
	print(Game.talk("stranger", "") if false else "ok")
	print("STREET TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
