extends Node
## Close-up screenshots of cars, walkers and props on the city map (day and night) to /tmp/shots/sprites_*.png.
## Run in a copy of the repo as the Driver autoload: xvfb-run godot --rendering-driver opengl3
func _ready() -> void:
	_run.call_deferred()

func _snap(name: String) -> void:
	for i in 4: await get_tree().process_frame
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false   # chapter card and HUD off: just the street
	for i in 2: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/shots/sprites_%s.png" % name)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Game.new_game("romano", "wheelman")
	Game.facts.intro_seen = true
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	for i in 10: await get_tree().process_frame
	var sc = get_tree().current_scene
	var v = sc.view
	# focus: a block with walkers and parked cars
	var ped: Dictionary = v._life.peds[40]
	var pos: Vector2 = v._life._perimeter(v._life._o(ped.block), ped.s, 3.0)
	for hr in [12.0, 22.0]:
		Game.facts.hour = hr
		v.player_pos = pos + Vector2(0, 70)
		sc.cam.user_zoom = 2.2; sc.cam.zoom = Vector2(2.2, 2.2)
		sc.cam.position = pos + Vector2(0, 30); sc.cam.set("follow_pos", sc.cam.position)
		await _snap("%d_a" % int(hr))
		var car: Dictionary = v._cars[3]
		var cp: Vector2 = Vector2(car.at, car.line * 48.0 + 24.0) if car.h else Vector2(car.line * 48.0 + 24.0, car.at)
		v.player_pos = cp + Vector2(60, 0); sc.cam.position = cp; sc.cam.set("follow_pos", cp)
		await _snap("%d_b" % int(hr))
	get_tree().quit(0)
