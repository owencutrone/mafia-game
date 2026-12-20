extends Node
## Heist scene test: run as a Driver autoload in a copy of the repo (like test_opening.gd).
## Loads the heist, checks shooting, downing, stabilize, drag-to-car, the safe and the exit.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.facts.chapter = 4
	Game.crew = Crew.new()
	Game.crew.hire_known("vince")
	Game.crew.hire_known("paulie")
	Game._set_job("Harbor Vault (3/3)", "", "docks", "tony", {"heist": 2})
	get_tree().change_scene_to_file("res://scenes/heist.tscn")
	for i in 5:
		await get_tree().process_frame
	var h = get_tree().current_scene
	check(h.crew.size() == 2, "two crew along")
	check(not h.room.is_empty(), "uses the harbor_vault room")
	for k in 30:
		h._process(0.016)
		await get_tree().process_frame
	h.set_process(false)
	# shoot the first guard twice from point blank
	var g: Dictionary = h.guards[0]
	h.player.pos = g.pos + Vector2(-40, 0)
	h.shoot(g.pos)
	h.shoot(g.pos)
	check(g.dead, "two hits drop a guard")
	check(h.alarm > 0.0, "gunshots raise the alarm")
	# down a crew member, stabilize him, down him again, drag him to the car
	var c: Dictionary = h.crew[0]
	for k in 3:
		h._hit(c)
	check(c.down, "3 hits put him down")
	h.player.pos = c.pos
	h.stabilize(0)
	check(not c.down and c.hp == 1, "stabilize")
	h._hit(c)
	h.player.pos = c.pos
	h.toggle_drag()
	check(h.dragging == 0, "grab downed friend")
	c.pos = h.exit_rect.get_center()
	h._crew_ai(0.1)
	check(c.state == "saved", "dragged to car = saved")
	# crew take cover and lean out to shoot; a hurt one stays hidden
	var c2: Dictionary = h.crew[1]
	c2.hp = 3
	c2.down = false
	var g3: Dictionary = {}
	for gg in h.guards:
		if not gg.dead:
			g3 = gg
			break
	g3.alert = true
	c2.pos = g3.pos + Vector2(0, 150)
	h.player.pos = c2.pos
	var moved := false
	for k in 240:
		h._crew_fight(c2, 1, g3, 0.016)
		moved = moved or c2.has_cover
	check(moved and c2.has_cover, "crew finds cover")
	check(not h._los(c2.cover, g3.pos), "cover hides him from the guard")
	c2.hp = 1
	c2.cd = 5.0
	var shots := 0
	for k in 200:
		h._crew_fight(c2, 1, g3, 0.016)
		if c2.peek > 0.0:
			shots += 1
	check(shots == 0, "hurt crewman stays down in cover")
	# stealth: alarm panel cuts the alarm and police never come
	h.alarm_on = false
	h.alarm_off = false
	h.player.pos = h.panel_pos
	h.alarm = 0.0
	h.panel_t = h.PANEL_TIME - 0.01
	h.alarm_off = true
	h._guards(0.1)
	check(h.alarm == 0.0 and not h.alarm_on, "alarm off keeps police away")
	h.alarm_off = false
	h.alarm = 100.0
	var n0: int = h.guards.size()
	h._guards(0.1)
	check(h.alarm_on and h.guards.size() > n0 and h.guards[-1].tier == 1, "alarm brings police")
	for gg in h.guards:
		gg.dead = true
	for k in 3:
		h._spawn_wave()
	check(h.guards.any(func(g): return g.tier == 2), "SWAT arrives in later waves")
	# safe and exit
	h.player.pos = h.safe_pos
	h.step = 1
	h.crack_tick(h.CRACK + 1.0)
	check(h.step == 2, "safe cracked")
	var before := Game.money
	h._end(true, "")
	check(Game.money - before > 30000 and Game.chapter() == 5, "payday and own outfit")
	check(h.result.crew.vince == "saved", "result record")
	for g2 in ["kim", "hernandez"]:
		Game.new_game(g2, "")
		var sc: Node = load("res://scenes/heist.tscn").instantiate()
		add_child(sc)
		for k in 10:
			await get_tree().process_frame
		check(not sc.room.is_empty() and sc.guards.size() >= 4, g2 + " heist room")
		sc.queue_free()
	print("HEIST TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
