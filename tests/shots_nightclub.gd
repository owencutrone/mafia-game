extends Node
func _snap(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % name)
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	Game.new_game("romano", "")
	Game.money = 3000000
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
	biz.open()
	biz.tab = "nightlife"
	biz._build()
	await _snap("nl_sale")
	Nightclub.buy(b, Game, "rust")
	Nightclub.book(b, "rust", "wend", "gloria")
	Game.day = 12
	for i in 6:
		Game.day += 1
		Nightclub.end_day(b, Game, rng)
	for sub in ["tonight", "door", "book", "bar", "vip", "staff", "rival"]:
		biz.nsub = sub
		biz._build()
		await _snap("nl_" + sub)
	get_tree().quit()
