extends Node
## Visual review shots of the city (HUD on and off, day/dusk/night/rain, two zooms) to $SHOTS_DIR (default /tmp/shots/vis_*.png).
## Run as the Driver autoload in a repo copy: xvfb-run godot --rendering-driver opengl3. Env TAG names the set (before/after).
func _ready() -> void:
	_run.call_deferred()

func _snap(name: String, hud: bool) -> void:
	for i in 5: await get_tree().process_frame
	var hid: Array = []
	if not hud:
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
			if (n as CanvasLayer).layer > 5 and (n as CanvasLayer).visible:
				(n as CanvasLayer).visible = false
				hid.append(n)
	for i in 2: await get_tree().process_frame
	var dir := OS.get_environment("SHOTS_DIR") if OS.get_environment("SHOTS_DIR") != "" else "/tmp/shots"
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [dir, OS.get_environment("TAG"), name])
	for n in hid:
		n.visible = true

func _run() -> void:
	Game.new_game("romano", "wheelman")
	Game.facts.intro_seen = true
	Game.facts["card_shown"] = 9
	Game.facts["known"] = City.DISTRICTS.keys()
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	for i in 10: await get_tree().process_frame
	var sc = get_tree().current_scene
	var v = sc.view
	var ped: Dictionary = v._life.peds[40]
	var pos: Vector2 = v._life._perimeter(v._life._o(ped.block), ped.s, 3.0)
	for cfg in [["day", 12.0, 1.2], ["dusk", 18.0, 1.2], ["night", 23.0, 1.2], ["night_wide", 23.0, 0.6], ["day_wide", 13.0, 0.6]]:
		Game.facts.hour = cfg[1]
		v.player_pos = pos
		sc.cam.user_zoom = cfg[2]; sc.cam.zoom = Vector2(cfg[2], cfg[2])
		sc.cam.position = pos; sc.cam.set("follow_pos", pos)
		if cfg[0] == "night":
			v.add_sparks(pos + Vector2(10, -10), Vector2.UP, 1.0)
			Juice.trauma = 0.0
		await _snap(cfg[0], false)
		if cfg[0] == "night" or cfg[0] == "day":
			await _snap(cfg[0] + "_hud", true)
	get_tree().quit(0)
