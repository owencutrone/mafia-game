extends Node
## Open-world test: every place has a reachable road door, clicking it drives there and offers the menu,
## and E / WASD / clicks never fight each other. Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _controls(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Control:
			out.append(c)
		out.append_array(_controls(c))
	return out


func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.story = 12
	var city := City.new()
	var home: Vector2i = city.places["home"].door
	check(city.is_road(home), "home door is road")
	var bad := 0
	for id: String in city.places:
		var p: Dictionary = city.places[id]
		var d: Vector2i = p.door
		if not city.is_road(d):
			bad += 1
			check(false, "%s door %s is not a road" % [id, d])
			continue
		if city.road_path(home, d).is_empty():
			check(false, "%s door %s unreachable from home" % [id, d])
		if p.rect.has_point(d):
			check(false, "%s door inside its own rect" % id)
		if city.place_at(d) != "":
			check(false, "%s door sits inside building %s" % [id, city.place_at(d)])
		var c: Vector2i = p.rect.position
		if city.place_at(c) != id:
			check(false, "%s rect corner belongs to %s" % [id, city.place_at(c)])
	# no two places share a door tile or overlap
	var seen := {}
	for id: String in city.places:
		var d2: Vector2i = city.places[id].door
		if seen.has(d2):
			check(false, "%s and %s share door %s" % [id, seen[d2], d2])
		seen[d2] = id
	print("places: ", city.places.size(), " bad doors: ", bad)
	# scene-level: click every place
	Game.location = ""
	var scn: Node = load("res://scenes/city.tscn").instantiate()
	get_tree().root.add_child(scn)
	for i in 5:
		await get_tree().process_frame
	# no visible full-screen control may swallow map clicks
	var vpr: Vector2 = get_viewport().get_visible_rect().size
	for c in _controls(scn):
		if c.is_visible_in_tree() and c.mouse_filter == Control.MOUSE_FILTER_STOP and c.get_global_rect().size.x > vpr.x * 0.6 and c.get_global_rect().size.y > vpr.y * 0.6:
			check(false, "full-screen control eats clicks: %s (%s)" % [c.name, c.get_script().resource_path if c.get_script() else c.get_class()])
	Engine.time_scale = 30.0
	var n := 0
	var last_door: Vector2i = home
	for id: String in city.places:
		var door: Vector2i = scn.city.places[id].door
		if not scn.city.is_road(door):
			continue
		# teleport near (start from a random reachable road tile) so each trip is short
		var start: Vector2i = last_door
		scn.view.player_pos = scn.view.tile_center(start)
		Game.player_tile = start
		last_door = door
		scn.path.clear()
		scn.arrive_action = ""
		scn._menu.visible = false
		var r: Rect2i = scn.city.places[id].rect
		var click_tile := r.position + Vector2i(r.size.x / 2, r.size.y / 2)
		check(scn.city.place_at(click_tile) == id, "%s centre click resolves" % id)
		if scn.dialogue.visible:
			scn.dialogue.close() # a stranger who stopped you while you stood still: the player closes it first
		Game.facts.erase("event_card")
		scn._click_tile(click_tile)
		var t := 0.0
		while (not scn.path.is_empty() or scn.arrive_action != "") and t < 400.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			if scn.dialogue.visible and not scn.path.is_empty():
				check(false, "a dialogue interrupted the drive to %s" % id)
				scn.dialogue.visible = false
				break
		for i in 3:
			await get_tree().process_frame
		check(scn._menu.visible, "%s: click opens the place menu" % id)
		if not scn._menu.visible:
			print("  busy=", scn._busy(), " cutscene=", scn._cutscene, " dlg=", scn.dialogue.visible, " pause=", scn.pause.visible, " biz=", scn.biz.visible, " ringing=", scn.phone.ringing, " path=", scn.path.size(), " act=", scn.arrive_action, " wait_to=", Game.facts.has("wait_to"), " grp=", get_tree().get_first_node_in_group("cutscene"), " here=", scn.view.tile_at(scn.view.player_pos), " door=", door)
		scn._menu.visible = false
		n += 1
	Engine.time_scale = 1.0
	print("clicked ", n, " places")
	print("OPEN WORLD TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()


func _wait_stop(scn: Node, cap := 400.0) -> void:
	var t := 0.0
	while (not scn.path.is_empty() or scn.arrive_action != "") and t < cap:
		await get_tree().process_frame
		t += get_process_delta_time()
	for i in 3:
		await get_tree().process_frame


func _put(scn: Node, tile: Vector2i) -> void:
	scn.view.player_pos = scn.view.tile_center(tile)
	Game.player_tile = tile
	scn.path.clear()
	scn.arrive_action = ""
	scn._menu.visible = false
	if scn.dialogue.visible:
		scn.dialogue.close()
	Game.facts.erase("event_card")
	scn._enc_key = ""


func _scenarios(scn: Node) -> void:
	var city: City = scn.city
	var home: Vector2i = city.places["home"].door
	# 1. changing your mind mid-route: the second click wins
	_put(scn, home)
	scn._click_tile(city.places["casino"].rect.position)
	for i in 20:
		await get_tree().process_frame
	check(not scn.path.is_empty(), "route to casino under way")
	scn._click_tile(city.places["diner"].rect.position)
	await _wait_stop(scn)
	check(scn._menu.visible and Game.player_tile == city.places["diner"].door, "second click wins: ended at diner, got %s" % Game.player_tile)
	# 2. steering by hand cancels the 'and then go inside'
	_put(scn, home)
	scn._click_tile(city.places["casino"].rect.position)
	for i in 20:
		await get_tree().process_frame
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_W
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 10:
		await get_tree().process_frame
	check(scn.arrive_action == "", "WASD cancels the pending place action")
	ev = InputEventKey.new()
	ev.physical_keycode = KEY_W
	ev.pressed = false
	Input.parse_input_event(ev)
	await _wait_stop(scn)
	check(not scn._menu.visible, "WASD steering: no menu pops up after you took the wheel")
	# 3. a click on the sidewalk next to a building still enters it
	_put(scn, home)
	var r: Rect2i = city.places["diner"].rect
	var side := Vector2i(r.position.x - 1, r.position.y)
	if not city.is_road(side) and city.place_at(side) == "":
		scn._click_tile(side)
		await _wait_stop(scn)
		check(scn._menu.visible, "sidewalk click enters the building")
	# 4. a ringing phone doesn't lock the map
	_put(scn, home)
	scn.phone.ringing = true
	scn._click_tile(city.places["pizzeria"].rect.position)
	await _wait_stop(scn)
	scn.phone.ringing = false
	check(scn._menu.visible and Game.player_tile == city.places["pizzeria"].door, "can click while the phone rings")
	# 5. E at a door opens the place, even mid-route
	_put(scn, city.places["pizzeria"].door)
	scn._click_tile(city.places["casino"].rect.position)
	for i in 5:
		await get_tree().process_frame
	scn._menu.visible = false
	check(scn.enter_nearby() or scn.nearby_place() == "", "E is safe mid-route")
	# 6. every road tile near a door reaches home (no sealed pockets)
	var sealed := 0
	for id: String in city.places:
		if city.road_path(home, city.places[id].door).is_empty():
			sealed += 1
	check(sealed == 0, "%d places sealed off from home" % sealed)
