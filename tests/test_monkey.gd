extends Node
## Monkey test: spams every casino button and every mini-game with random input; reports soft-locks, bad money and errors.
var bad := 0

func note(s: String) -> void:
	bad += 1
	print("PROBLEM: ", s)

func _key(code: int, pressed := true) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code as Key
	e.physical_keycode = code as Key
	e.pressed = pressed
	return e

func _mouse(pressed: bool, pos: Vector2) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	return e

func _buttons(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button and (c as Button).is_visible_in_tree() and not (c as Button).disabled:
			out.append(c)
		_buttons(c, out)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	Game.new_game("romano", "")
	Game._start_outfit(true)
	Game.money = 50000
	get_tree().current_scene.queue_free()
	var layer := CanvasLayer.new()
	add_child(layer)
	# ---- mini-games: three behaviours each
	for id in SideGames.GAMES:
		for mode in ["idle", "spam", "hold"]:
			var mg: MiniGame = SideGames.make(id)
			if mg == null:
				note("no game for " + id)
				continue
			mg.title = SideGames.GAMES[id].name
			layer.add_child(mg)
			mg.size = Vector2(1280, 720)
			var got := [false, 0.0]
			mg.done.connect(func(s): got[0] = true; got[1] = s)
			Input.parse_input_event(_key(KEY_SPACE))
			mg._input(_key(KEY_SPACE))
			mg._input(_key(KEY_SPACE, false))
			if mg.state != "play":
				note("%s/%s did not start on SPACE (state %s)" % [id, mode, mg.state])
			var frames := 0
			while mg.state == "play" and frames < 90 * 30:
				mg._process(1.0 / 30.0)
				frames += 1
				if mode == "spam" and frames % 4 == 0:
					var k: int = [KEY_SPACE, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_E, KEY_A, KEY_D][rng.randi() % 8]
					mg._input(_key(k))
					mg._input(_key(k, false))
					mg._input(_mouse(true, Vector2(rng.randf() * 1280.0, rng.randf() * 720.0)))
					mg._input(_mouse(false, Vector2(640, 360)))
				elif mode == "hold" and frames == 3:
					mg._input(_key(KEY_SPACE))
			if mg.state == "play":
				# some games wait for the player; Esc must always walk away (never a soft-lock)
				mg._input(_key(KEY_ESCAPE))
				if not got[0] or float(got[1]) != -1.0:
					note("%s/%s cannot be abandoned with Esc" % [id, mode])
			elif mg.state == "over":
				mg._input(_key(KEY_SPACE))
				mg._input(_key(KEY_SPACE, false))
				if not got[0]:
					note("%s/%s result screen did not dismiss" % [id, mode])
				var m0: int = Game.money
				var res := SideGames.settle(Game, id, float(got[1]))
				if Game.money < 0:
					note("%s money went negative" % id)
				if res == "":
					note("%s settle gave no message" % id)
			mg.queue_free()
		print("mini ", id, " ok")
	# ---- casino panel
	var cas := CasinoPanel.new()
	layer.add_child(cas)
	cas.size = Vector2(1100, 650)
	var stuck: Dictionary = {}
	for tab in ["floor", "craps", "back", "lou"]:
		cas.open(tab)
		await get_tree().process_frame
		var pressed := 0
		var noeffect := {}
		for step in 250:
			var bs: Array = []
			_buttons(cas, bs)
			if bs.is_empty():
				note("casino %s has no buttons" % tab)
				break
			var bt: Button = bs[rng.randi() % bs.size()]
			var before_m: int = Game.money
			var before_msg: String = cas.msg
			var before_tab: String = cas.tab
			var label := bt.text
			bt.pressed.emit()
			pressed += 1
			if not cas.visible:
				cas.open(tab)
			if Game.money < 0:
				note("casino money negative after '%s'" % label)
				Game.money = 50000
			if Game.money < 2000:
				Game.money = 50000
			if Game.money == before_m and cas.msg == before_msg and cas.tab == before_tab and not label.begins_with("$") and not label.begins_with("> "):
				noeffect[label] = int(noeffect.get(label, 0)) + 1
		print("casino ", tab, ": ", pressed, " presses; buttons with no visible effect: ", noeffect.keys().slice(0, 12))
	print("MONKEY ", "PASS" if bad == 0 else "PROBLEMS %d" % bad)
	get_tree().quit()
