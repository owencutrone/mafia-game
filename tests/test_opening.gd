extends Node
## Regression test: play the Santoro opening, walk out of Nonna's kitchen, and check the city loads.
## Run: add as an autoload named Driver in a copy of the project, then godot --headless.
func _ready() -> void:
	_run.call_deferred()

func _fail(msg: String) -> void:
	print("FAIL: ", msg)
	get_tree().quit(1)

func _run() -> void:
	for path in ["res://scripts/title.gd", "res://scripts/city.gd", "res://scripts/interior.gd", "res://scripts/ui/hud.gd", "res://scripts/ui/dialogue_box.gd"]:
		var scr: GDScript = load(path)
		if scr == null or not scr.can_instantiate(): return _fail("script does not compile: " + path)
	Game.new_game("romano", "wheelman")
	get_tree().change_scene_to_file("res://scenes/interior.tscn")
	for i in 5: await get_tree().process_frame
	var sc = get_tree().current_scene
	if sc == null or sc.get("room") == null: return _fail("kitchen did not load")
	Game.facts.intro_seen = true
	if sc._intro != null: # dismiss the opening card like the player would
		sc._intro.get_parent().queue_free()
		sc._intro = null
	for c in ["", "humble", "car", "take"]: Game.talk("lucia", c)
	sc.view.player_pos = sc.view.tile_center(sc.room.exit) # step onto the door
	await get_tree().create_timer(1.0).timeout # the iris wipe takes 0.28s
	sc = get_tree().current_scene
	if sc == null or sc.get("city") == null: return _fail("city did not load after leaving the kitchen")
	if sc.get_child_count() < 3: return _fail("city scene is empty")
	print("PASS: opening -> city, job '%s', vehicle %s" % [Game.job.title, Game.vehicle])
	# save mid-story, reload, and reopen the right scene
	if not Game.save_game() or not Game.load_game(): return _fail("save/load")
	# Kim starts inside the karaoke bar; Hernandez starts on the street
	for g in ["kim", "hernandez"]:
		Game.new_game(g, "silver_tongue")
		Game.facts.intro_seen = true
		get_tree().change_scene_to_file("res://scenes/interior.tscn" if Game.location != "" else "res://scenes/city.tscn")
		for i in 8: await get_tree().process_frame
		sc = get_tree().current_scene
		if sc == null: return _fail(g + " start scene did not load")
		if sc.get("room") != null:
			if sc._intro != null:
				sc._intro.get_parent().queue_free()
				sc._intro = null
			sc.view.player_pos = sc.view.tile_center(sc.room.exit)
			await get_tree().create_timer(1.0).timeout
			sc = get_tree().current_scene
		if sc == null or sc.get("city") == null: return _fail(g + " never reached the city")
		print("PASS: %s start -> city" % g)
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	for i in 5: await get_tree().process_frame
	if get_tree().current_scene == null: return _fail("title did not load")
	print("PASS: title")
	# street encounters: every scenario and choice runs
	for i in Game.ENCOUNTERS.size():
		Game.facts.enc = i
		for k in Game.ENCOUNTERS[i][3].size():
			Game.talk("stranger")
			Game.talk("stranger", "e%d" % k)
	var cc = load("res://scripts/world/city.gd").new()
	for a in cc.places:
		for b in cc.places:
			if a != b and cc.road_path(cc.places[a].door, cc.places[b].door).is_empty(): return _fail("no road from %s to %s" % [a, b])
	print("PASS: encounters and roads")
	get_tree().quit(0)
