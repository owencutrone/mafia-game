extends Node
## Side games test: run as a Driver autoload in a copy of the repo. Rules, then every mini-game played by keystrokes.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _key(host: Node, code: int, down := true) -> void:
	var e := InputEventKey.new()
	e.keycode = code as Key
	e.pressed = down
	host._input(e)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.facts["chapter"] = 2
	Game.facts["biz"] = {"heat": 10.0}
	Game.money = 500
	check(SideGames.available(Game), "available from chapter 2")
	# pay and dwindle
	var m := Game.money
	var line := SideGames.settle(Game, "lockpick", 1.0)
	check(Game.money == m + 220, "perfect lockpick pays 220: %d" % (Game.money - m))
	check(float(Game.facts.biz.heat) == 12.0, "win adds heat")
	m = Game.money
	SideGames.settle(Game, "lockpick", 1.0)
	check(Game.money == m + 165, "second play pays 75%%: %d" % (Game.money - m))
	check(SideGames.dwindle(Game, "lockpick") == 0.5, "dwindle")
	# failure costs heat not cash
	m = Game.money
	SideGames.settle(Game, "safecrack", 0.1)
	check(Game.money == m, "failed safecrack pays nothing")
	check(float(Game.facts.biz.heat) > 15.0, "failed safecrack heat")
	# entry fee and refusal
	m = Game.money
	SideGames.settle(Game, "pool", 0.2)
	check(Game.money == m - 20, "lost pool costs entry")
	Game.money = 5
	check(SideGames.why_not(Game, "race") != "", "cannot afford race")
	Game.money = 500
	# cancel does nothing
	m = Game.money
	check(SideGames.settle(Game, "darts", -1.0) == "" and Game.money == m, "walk away is free")
	# cee-lo bet
	m = Game.money
	SideGames.settle(Game, "ceelo", 1.0)
	check(Game.money == m + 25, "cee-lo win nets 25")
	SideGames.settle(Game, "ceelo", 0.0)
	check(Game.money == m, "cee-lo loss back to start")
	check(CeeloGame.rank([4, 6, 5]) == 100 and CeeloGame.rank([3, 1, 2]) == 0 and CeeloGame.rank([2, 2, 2]) == 82 and CeeloGame.rank([3, 3, 5]) == 15 and CeeloGame.rank([1, 3, 5]) == -1, "cee-lo ranks")
	# day rolls over: plays reset
	Game.day += 1
	check(SideGames.plays_today(Game, "lockpick") == 0, "plays reset next day")
	# stations
	check(SideGames.station("pooltable", "pub") == "pool" and SideGames.station("booth", "diner") == "", "stations")
	check(Interiors.ROOMS.has("pub") and Interiors.KINDS.has("pooltable"), "pub room")
	# every game boots, starts, runs a few seconds of input and finishes or gets walked away from
	for id in SideGames.GAMES:
		if id in SideGames.DRIVES:
			continue # played on the city map (tests/test_drive_events.gd)
		var g: MiniGame = SideGames.make(id)
		g.title = id
		add_child(g)
		g.size = Vector2(1600, 900)
		await get_tree().process_frame
		_key(g, KEY_SPACE)
		check(g.state == "play", id + " starts")
		for i in 400:
			g._process(0.05)
			if i % 20 == 0:
				await get_tree().process_frame
			if i % 7 == 0:
				_key(g, [KEY_SPACE, KEY_A, KEY_D, KEY_1, KEY_2][i % 5])
			if g.state == "over":
				break
		check(g.score >= 0.0 and g.score <= 1.0, id + " score in range")
		g.queue_free()
	var shot_ok := true
	print("SIDE GAMES OK" if ok else "SIDE GAMES FAILED")
	get_tree().quit(0 if ok else 1)
