extends Node
## Screenshot every polished UI screen at 1280x720 and 1024x576 (run with a display, e.g. xvfb-run).
## Add as the Driver autoload in a copy of the repo; PNGs go to /tmp/shots/.
func _snap(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s_%d.png" % [name, get_window().size.x])

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	Game.new_game("romano", "")
	Game.money = 4200
	Game._start_outfit(true)
	var b: Dictionary = Game.facts.biz
	b.guide = 5
	b.heat = 42
	Business.buy(b, Game, "cigarettes", "solid", rng)
	Production.setup(b, Game, "weed", "")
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
	var cas := CasinoPanel.new()
	layer.add_child(cas)
	var cork := CorkBoard.new()
	add_child(cork)
	var hud := HeistHud.new()
	layer.add_child(hud)
	hud.visible = false
	for sz in [Vector2i(1280, 720), Vector2i(1024, 576)]:
		get_window().size = sz
		await get_tree().process_frame
		for t in ["turf", "sell", "buy", "home", "make", "van", "hire", "turf", "heat", "report"]:
			biz.tab = t
			biz.open()
			await _snap("biz_" + t)
		biz.visible = false
		cas.tab = "floor"
		cas.open()
		await _snap("casino_floor")
		cas.tab = "back"; cas._build()
		await _snap("casino_back")
		cas.visible = false
		cork.open()
		await _snap("cork")
		cork.close()
		var shop := ShopPanel.open_store(self, Shops.STORES.keys()[0])
		await _snap("shop")
		shop._close()
		var homes := ShopPanel.open_homes(self)
		await _snap("homes")
		homes._close()
		var cars := ShopPanel.open_cars(self, false)
		await _snap("cars")
		cars._close()
		hud.visible = true
		hud.set_state({"title": "Pier 9 job", "goal": "Crack the safe on floor 2", "hp": 2, "alarm": 55, "alarm_on": true, "crack": 0.4, "hint": "E  open the door",
			"crew": [{"name": "Tony", "hp": 3}, {"name": "Vito", "hp": 1, "down": true, "bleed": 12}]})
		await _snap("heist")
		hud.visible = false
	get_tree().quit()
