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
	Game.money = 20000000
	Fronts.buy(b, Game, "laundromat", rng)
	Fronts.buy(b, Game, "pizzeria", rng)
	Nightclub.buy(b, Game, "santos")
	for id in Game.crew.alive_ids().slice(0, 2):
		Production.assign(b, Game, 0, id)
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
	biz.fsub = "fronts"
	for t in ["empire", "fronts", "nightlife", "turf"]:
		biz.tab = t
		biz.open()
		await _snap("art_" + t)
	biz.fsub = "prop"
	biz.tab = "fronts"
	biz.open()
	await _snap("art_props")
	biz.fsub = "law"
	biz.open()
	await _snap("art_law")
	biz.visible = false
	var cut := HideoutBuilder.new(b)
	cut.custom_minimum_size = Vector2(1000, 400)
	cut.position = Vector2(100, 100)
	layer.add_child(cut)
	await _snap("art_cutaway")
	get_tree().quit()
