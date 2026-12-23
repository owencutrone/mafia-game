extends Node
## Screenshots a staffed depot's walk-in room. Driver autoload under xvfb; PNGs go to /tmp/shots/.
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.money = 100000000
	Game._start_outfit(true)
	var b: Dictionary = Game.facts.biz
	b.storage = 2
	for i in 3:
		Warehouses.buy_depot(b, Game)
		Warehouses.staff_up(b, Game, i)
	Game.facts.intro_seen = true
	Game.location = "depot_2"
	get_tree().current_scene.queue_free()
	await get_tree().process_frame
	var sc: Node = load("res://scenes/interior.tscn").instantiate()
	get_tree().root.add_child(sc)
	get_window().size = Vector2i(1280, 720)
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/shots/depot_room.png")
	get_tree().quit(0)
