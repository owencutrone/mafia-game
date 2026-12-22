extends Node
## New rooms test: run as a Driver autoload (like test_cars.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	var c := City.new()
	check(c.places.has("police") and c.places.has("funeral"), "places on map")
	Game.money = 10000
	print(Rites.do("stash", Game))
	print(Rites.do("stash_half", Game))
	check(int(Game.facts.safe) == 5500 and Game.money == 4500, "safe stash")
	print(Rites.do("take", Game))
	check(Game.money == 10000 and int(Game.facts.safe) == 0, "safe take")
	Game.people.nicky.met = true
	Game.people.nicky.alive = false
	Game.facts.letter_nicky = "lie"
	check("nicky" in Rites.unburied(Game), "unburied")
	var acts: Array = Rites.actions("coffin", "funeral_home", Game)
	check(acts.size() >= 2, "funeral options")
	var r0 := Game.respect
	print(Rites.do("proper:nicky", Game))
	check(Game.respect == r0 + 5 and Game.money == 10000 and not "nicky" in Rites.unburied(Game), "boss paid proper funeral")
	check(Game.facts.fallen.size() == 1, "wall of the fallen")
	print(Rites.do("ask", Game))
	check(Rites.actions("bed", "apartment", Game)[0][1] == "sleep", "bed")
	for room in ["apartment", "police_station", "funeral_home"]:
		Game.location = room
		get_tree().change_scene_to_file("res://scenes/interior.tscn")
		await get_tree().create_timer(0.3).timeout
		check(get_tree().current_scene != null and get_tree().current_scene.get("room") != null, "room opens " + room)
	print("RITES TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
