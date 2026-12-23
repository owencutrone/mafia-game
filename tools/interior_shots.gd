extends Node
## Screenshots of a few interiors (HUD hidden) to $SHOTS_DIR/$TAG_int_<room>.png. Run as Driver autoload like tools/visual_shots.gd.
func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	Game.new_game("romano", "wheelman")
	Game.facts.intro_seen = true
	Game.facts["card_shown"] = 9
	var ids: Array = []
	for k in Interiors.ROOMS:
		if Interiors.ROOMS[k].get("art", "") == "biz" and ids.size() < 3:
			ids.append(k)
	var dir := OS.get_environment("SHOTS_DIR") if OS.get_environment("SHOTS_DIR") != "" else "/tmp/shots"
	DirAccess.make_dir_recursive_absolute(dir)
	for id in ids:
		Game.location = id
		get_tree().change_scene_to_file("res://scenes/interior.tscn")
		for i in 12: await get_tree().process_frame
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
			if (n as CanvasLayer).layer > 5:
				(n as CanvasLayer).visible = false
		for i in 3: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s_int_%s.png" % [dir, OS.get_environment("TAG"), id])
	get_tree().quit(0)
