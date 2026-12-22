extends Node
## Click-to-drive: re-clicking another place replaces the old route and arrival; the car never drives on
## while a dialogue/menu/scene is up (it used to autopilot into other buildings).
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)
func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("santoro", "wheelman")
	Game.facts.intro_seen = true
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	for i in 6: await get_tree().process_frame
	var c = get_tree().current_scene
	check(c.get("city") != null, "city loaded")
	var ids: Array = c.city.places.keys()
	var a: String = "lucia" if c.city.places.has("lucia") else ids[0]
	var b: String = "docks" if c.city.places.has("docks") and a != "docks" else ids[1]
	c._go(c.city.places[a].door, "place:" + a)
	for i in 20: await get_tree().process_frame
	c._go(c.city.places[b].door, "place:" + b)
	check(c.arrive_action == "place:" + b, "second click replaces arrival, got " + c.arrive_action)
	check(c.path.is_empty() or c.path[-1] == c.city.places[b].door, "route now ends at B's door")
	# busy: dialogue open means no driving
	var pos0: Vector2 = c.view.player_pos
	c.dialogue.visible = true
	for i in 30: await get_tree().process_frame
	check(c.view.player_pos == pos0, "car stands still while a dialogue is up")
	c.dialogue.visible = false
	c.path.clear()
	# standing at B's door, clicking B again opens it right away
	Game.player_tile = c.city.places[b].door
	c.view.player_pos = c.view.tile_center(Game.player_tile)
	check(c.enter_nearby(), "enter_nearby at the door")
	print("PASS click drive" if fails == 0 else "FAILED click drive: %d" % fails)
	get_tree().quit()
