extends Node
## Screenshots the Warehouses tab at several rungs. Driver autoload under xvfb; PNGs go to /tmp/shots/.
func _snap(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % name)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.money = 100000000
	Game._start_outfit(true)
	var b: Dictionary = Game.facts.biz
	b.guide = 5
	get_tree().current_scene.queue_free()
	var bg := ColorRect.new()
	bg.color = Color("5a6b4a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var biz := BusinessPanel.new()
	layer.add_child(biz)
	get_window().size = Vector2i(1280, 720)
	await get_tree().process_frame
	biz.tab = "depots"
	b.storage = 0
	biz.open()
	await _snap("wh_0_trailer")
	b.storage = 2
	biz._build()
	await _snap("wh_1_warehouse")
	for n in [1, 3, 6]:
		b.erase("wh")
		for i in n:
			Warehouses.buy_depot(b, Game)
			Warehouses.staff_up(b, Game, i)
		biz._build()
		await _snap("wh_depots_%d" % n)
	get_tree().quit(0)
