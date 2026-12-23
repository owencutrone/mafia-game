extends Node
## Casino screenshots at 1280x720 and 1024x576 to $SHOTS_DIR (default /tmp/shots/casino_<tag>_*). Run as the Driver autoload in a repo copy under xvfb-run.
func _snap(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	var d := OS.get_environment("SHOTS_DIR") if OS.get_environment("SHOTS_DIR") != "" else "/tmp/shots"
	get_viewport().get_texture().get_image().save_png("%s/casino_%s_%d.png" % [d, name, get_window().size.x])

func _ready() -> void:
	var d := OS.get_environment("SHOTS_DIR") if OS.get_environment("SHOTS_DIR") != "" else "/tmp/shots"
	DirAccess.make_dir_recursive_absolute(d)
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.money = 250000
	Game.respect = 100
	get_tree().current_scene.queue_free()
	var bg := ColorRect.new()
	bg.color = Color("2a1f18")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var cas := CasinoPanel.new()
	layer.add_child(cas)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for sz in [Vector2i(1280, 720), Vector2i(1024, 576)]:
		get_window().size = sz
		await get_tree().process_frame
		cas.open()
		await _snap("lobby")
		for t in ["floor", "roulette", "craps", "slots", "poker", "back", "lou", "own"]:
			cas.tab = t
			cas.open(t)
			await _snap(t)
			if t == "floor" or t == "blackjack":
				Casino.bj_deal(Game, 25, rng)
				cas._build()
				await _snap("bj_live")
		Casino.state(Game).spins = [3, 17, 22, 0, 8, 31, 14]
		cas.msg = "Red 14. You win $25."
		cas.open("roulette")
		await _snap("roulette_live")
		cas.last_dice = [4, 3]
		cas.open("craps")
		await _snap("dice_live")
		Game._start_outfit(true)
		Game.respect = 100
		CasinoExtra._st(Game).handle = 20000
		cas.msg = ""
		cas.open("lou")
		await _snap("office_offer")
		Game.money = 2000000
		CasinoOwn.buy(Game)
		CasinoOwn.own(Game).pending = {"kind": "raid", "pay": 45000, "fine": 75000}
		cas.open("lou")
		await _snap("own_office")
		cas.tab = "poker"
		Poker.sit(Game, Poker.MODES.keys()[0])
		cas._build()
		await _snap("poker_live")
		cas.visible = false
	get_tree().quit()
