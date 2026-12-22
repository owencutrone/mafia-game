extends Node
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)
func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	Game.new_game("romano", "")
	Game.money = 800
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	Game.crew = Crew.new()
	Game.crew.hire_known("tony")
	House.toggle(b, "family_first"); House.toggle(b, "zero_rats"); House.toggle(b, "open_door")
	check(House.toggle(b, "clean_streets").begins_with("A family can only"), "law cap")
	House.st(b).seen = true
	var h0 := int(House.st(b).honour)
	var lines := House.week(b, Game, rng)
	print(lines)
	check(House.st(b).agenda.size() == 3, "agenda drawn")
	print(House.answer(b, Game, 0, 2))
	House.week(b, Game, rng)
	check(int(House.st(b).missed) >= 2, "unanswered items counted")
	check(Business.price(b, "D", "powder") > 0, "price works")
	for i in 20:
		Game.sleep()
	print("ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
