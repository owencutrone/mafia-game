extends Node
## Owen's rule: no cutscene interrupts movement. Story scenes, chapter cards and mourn scenes wait while you drive or follow a route,
## and fire only once you have stopped. Run as a Driver autoload in a copy of the project.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Settings.text_speed = 0
	Game.new_game("romano", "wheelman")
	Game.facts.intro_seen = true
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	for i in 8: await get_tree().process_frame
	var city = get_tree().current_scene
	check(city.get("path") != null, "city loaded")
	Game.facts.erase("card_shown") # a chapter card is now due
	Game.facts["mourn"] = ["tony"] # and a mourning scene
	city.path = [city.view.tile_at(city.view.player_pos) + Vector2i(30, 0)] # a long route: mid-drive
	city.arrive_action = "place:pier9"
	await get_tree().create_timer(1.5).timeout
	check(get_tree().get_first_node_in_group("cutscene") == null, "no scene while a route is being driven")
	check(get_tree().get_nodes_in_group("cutscene").is_empty() and not Game.facts.get("card_shown", 0) >= 1 , "chapter card held back while driving")
	check(Game.facts.has("mourn"), "mourn scene held back while driving")
	city.path = []
	city.arrive_action = ""
	await get_tree().create_timer(1.5).timeout
	check(Game.facts.get("card_shown", 0) >= 1 or not Game.facts.has("mourn"), "scenes fire after you stop")
	print("NOMIDMOVE OK" if ok else "NOMIDMOVE FAILED")
	get_tree().quit(0 if ok else 1)
