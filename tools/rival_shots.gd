extends Node
## Screenshots the Warehouses tab with rival dealers and a takeover offer. Driver autoload under xvfb; PNGs in /tmp/shots/.
func _snap(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % name)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	await get_tree().process_frame
	Game.new_game("romano", "")
	Perro.start_empire()
	Game.money = 100000000
	var b: Dictionary = Game.facts.biz
	b.guide = 5
	b.storage = 2
	b.day = 40
	Game.day = 40
	b.sold_total = 50
	for i in 3:
		Warehouses.buy_depot(b, Game)
		Warehouses.staff_up(b, Game, i)
	var gs: Array = Game.FACTIONS.keys().filter(func(g): return g != Game.gang)
	var k := 0
	for d in ["H", "X", "D"]:
		var c: Dictionary = RivalDealers.cell(b, d)
		c.gang = gs[k % gs.size()]
		c.share = 20 + 15 * k
		k += 1
	RivalDealers.open_bid(b, Game, RivalDealers.cell(b, "D")["gang"], 2)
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
	biz.open()
	await _snap("rivals_1")
	var sc := biz.find_children("*", "ScrollContainer", true, false)
	if not sc.is_empty():
		sc[0].scroll_vertical = 420
		await _snap("rivals_2")
	get_tree().quit(0)
