extends Node
## Family touches. Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "wheelman")
	var d: Dictionary = Game.content.get("family", {})
	check(d.arcs.frankie.size() >= 6 and d.signs.size() >= 6 and d.photos.size() >= 5, "content loaded")
	# Sundays: relatives rotate, gags step forward, nothing repeats within a cycle
	var seen := {}
	for i in 9:
		Game.pending_texts = []
		FamilyTouches.sunday(Game)
		check(Game.pending_texts.size() == 2, "sunday sends a relative and a voicemail")
		for t in Game.pending_texts:
			check(not seen.has(t.text) or i >= 8, "no repeat: " + t.text)
			seen[t.text] = true
	# Nonna's voicemail only if she is alive
	Game.people.lucia.alive = false
	Game.pending_texts = []
	FamilyTouches.sunday(Game)
	check(Game.pending_texts.size() == 1, "no voicemail from the dead")
	Game.people.lucia.alive = true
	# reactions fill {name} and never repeat until the pool is used
	Game.pending_texts = []
	for i in 3:
		FamilyTouches.react(Game, "after_death", "Nicky")
	check(Game.pending_texts.size() == 3, "three death texts")
	check(Game.pending_texts.all(func(t): return not "{name}" in t.text), "name filled")
	var uniq := {}
	for t in Game.pending_texts:
		uniq[t.text] = true
	check(uniq.size() == 3, "reactions differ")
	# photo wall grows
	var a := FamilyTouches.photos(Game).size()
	Game.people.nicky.alive = false
	check(FamilyTouches.photos(Game).size() == a + 1, "death adds a photo")
	check(FamilyTouches.photo_line(Game).begins_with("(On the photo wall)"), "photo line")
	check(FamilyTouches.sign(Game) != "", "sign")
	print("TEST family: ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
