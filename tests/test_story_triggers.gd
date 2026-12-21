extends Node
## Every story scene has an explicit place trigger; scenes wait until you are there; time inside scenes moves the clock;
## and no text ever tells you to answer/pick up a call (a text must not contradict a call). Run as a Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "wheelman")
	var city := City.new()
	for id: String in StoryScenes.ORDER:
		if id == "c1_dish_pit" or id in StoryScenes.HOOKED:
			continue
		check(StoryScenes.AT.has(id), "scene has a place trigger: " + id)
		check(city.places.has(StoryScenes.AT.get(id, "")), "trigger place exists: " + id)
	var d: Vector2i = city.places.lucia.door
	check(StoryScenes.here("c2_sal_fight", d, city), "fires at its place")
	check(not StoryScenes.here("c2_sal_fight", city.places.docks.door, city), "does not fire elsewhere")
	Game.facts.hour = 12.0
	check(StoryScenes.start_hour("Friday night") == 22.0, "night scene starts at night")
	check(StoryScenes.start_hour("Saturday morning") == 8.5, "morning scene starts in the morning")
	# a text never tells you to pick up / answer the phone
	for f in ["res://scripts/world/game.gd", "res://scripts/world/campaign.gd", "res://scripts/world/family_touches.gd"]:
		for line in FileAccess.get_file_as_string(f).split("\n"):
			if "send_text" in line:
				var l: String = line.to_lower()
				check(not ("pick up" in l or "answer the" in l), "text must not mention answering a call: " + line.strip_edges())
	print("PASS: story triggers" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
