extends Node
## Regression test: play the Romano opening, walk out of Nonna's kitchen, and check the city loads.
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
	for i in 10: await get_tree().process_frame
	sc = get_tree().current_scene
	if sc == null or sc.get("city") == null: return _fail("city did not load after leaving the kitchen")
	if sc.get_child_count() < 3: return _fail("city scene is empty")
	print("PASS: opening -> city, job '%s', vehicle %s" % [Game.job.title, Game.vehicle])
	get_tree().quit(0)
