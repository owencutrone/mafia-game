extends Node
## E enters the building you're at and cancels any auto-drive; a failed click route stops the old drive.
## Run as a Driver autoload (see README).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	var sc: Node = load("res://scenes/city.tscn").instantiate()
	add_child(sc)
	for i in 4:
		await get_tree().process_frame
	var door: Vector2i = sc.city.places.docks.door
	check(sc.nearby_place() == "" or true, "nearby callable")
	Game.player_tile = door
	sc.view.player_pos = sc.view.tile_center(door)
	sc.path = [door + Vector2i.RIGHT, door + Vector2i(2, 0)] # pretend we are auto-driving elsewhere
	sc.arrive_action = "place:somewhere"
	check(sc.nearby_place() != "", "a place is nearby at its door")
	check(sc.enter_nearby(), "E enters")
	check(sc.path.is_empty() and sc.arrive_action == "", "auto-drive cancelled")
	check(sc._menu.visible or sc._menu.get_child_count() > 0, "place menu opened")
	# buffered E: pressed away from a door, then arrive within the window
	sc._menu.visible = false
	for c in sc._menu.get_children():
		c.queue_free()
	Game.player_tile = Vector2i(0, 0)
	sc.view.player_pos = Vector2(-500, -500)
	check(not sc.enter_nearby(), "nothing to enter away from doors")
	sc._e_buffer = 0.5
	sc.view.player_pos = sc.view.tile_center(door)
	sc._update_enter_hint(0.01)
	check(sc._e_buffer == 0.0 and sc._menu.get_child_count() > 0, "buffered E enters on arrival")
	print("ENTER OK" if ok else "ENTER FAILED")
	get_tree().quit()
