extends Node
## Funerals scale with how close the dead were. Run as a Driver autoload (like test_rites.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.money = 20000
	Game.people.nicky.met = true
	Game.people.nicky.alive = false
	check(Funeral.tier(Game, "nicky") == "full", "scripted death = full funeral")
	Game.people.vince.alive = false
	check(Funeral.tier(Game, "vince") == "full", "best friend Vince = full")
	Game.people.paulie.met = true
	Game.people.paulie.alive = false
	check(Funeral.bond(Game, "paulie") < Funeral.bond(Game, "nicky"), "stranger-ish grunt matters less")
	check(Funeral.due(Game) == "", "never the day they die")
	Game.day += 1
	var id := Funeral.due(Game)
	check(id != "", "due the next day: " + id)
	Game.facts["mourn"] = ["tony"]
	check(Funeral.due(Game) == "", "waits for the in-memory scene")
	Game.facts.erase("mourn")
	var shots := Funeral.shots(Game, "nicky")
	var asks := 0
	for s in shots:
		check(not s.has("wait") and not s.has("auto"), "no auto-advance shots")
		if s.has("ask"): asks += 1
	check(asks == 1 and shots[1].place == "church", "eulogy + respects in a church")
	var r0 := Game.respect
	Funeral.settle(Game, "nicky", [1], false)
	check(Game.respect >= r0 + 8 and Game.money == 17000 and "nicky" in Game.facts.buried, "vow + envelope: respect, $3,000 buried")
	check(Game.facts.empty_seat.size() == 1 and Game.facts.fallen[-1].has("bond"), "vengeance, empty seat, wall")
	Game.facts.vince_mourned = true
	check(Funeral.due(Game) != "vince", "Vince's funeral waits for Nonna's table")
	print("FUNERAL TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
