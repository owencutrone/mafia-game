extends Node
## Every person who can appear on the People board (cast, street regulars, hires) has a portrait, and
## Looks.CAST carries an entry for each, so the sprite and the portrait come from the same data.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	for id in Game.PEOPLE:
		if id == "stranger":
			continue # never pinned on the board
		check(CorkBoard.has_portrait(id), "board person has a portrait: " + id)
	var street: Array = Game.content.get("street_people", {}).get("people", [])
	check(street.size() > 0, "street people loaded")
	for x in street:
		check(CorkBoard.has_portrait(x.id), "street contact has a portrait: " + x.id)
		check(Looks.CAST.has(x.id), "street contact has a Looks.CAST entry: " + x.id)
	check(str(Looks.CAST.park.hair) != "#9a9a9a", "Mr. Park no longer has Nonna's grey hair")
	print("PASS" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
