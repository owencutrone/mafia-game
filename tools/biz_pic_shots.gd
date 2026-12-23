extends Node
## Screenshots the business tabs that carry pictures. Driver autoload under xvfb; PNGs go to /tmp/shots/.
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
	Game.money = 200000
	Game._start_outfit(true)
	var b: Dictionary = Game.facts.biz
	b.guide = 5
	for g in ["cigarettes", "booze", "weed"]:
		Business.buy(b, Game, g, "solid", rng)
	b.storage = 2
	Production.setup(b, Game, "weed", "")
	Sites.buy(b, Game, "cellar")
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
	for t in ["sell", "buy", "make", "hire", "home"]:
		biz.tab = t
		biz.open()
		await _snap("art_" + t)
	get_tree().quit()
