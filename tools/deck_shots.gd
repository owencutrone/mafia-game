extends Node
## Screenshots the opportunity card on the Business panel (trailer and warehouse). Driver autoload under xvfb; PNGs to /tmp/shots/.
func _snap(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % name)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	await get_tree().process_frame
	Perro.start_empire()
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
	Game.money = 400
	BizDeck.st(b).pending = {"id": "bulk_deal", "day": Game.day, "good": "booze", "town": "Southside"}
	biz.open()
	await _snap("deck_1_trailer")
	biz.tab = "hire"
	biz._build()
	await _snap("deck_2_other_tab")
	b.storage = 2
	Game.money = 90000
	BizDeck.st(b).pending = {"id": "shipment", "day": Game.day, "good": "stereos", "town": "Downtown"}
	biz.tab = "sell"
	biz._build()
	await _snap("deck_3_warehouse")
	get_tree().quit()
