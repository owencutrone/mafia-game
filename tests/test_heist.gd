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
	# silent takedown: from the front it fails, from behind it works and makes no noise
	var tg: Dictionary = h.guards[h.guards.size() - 1]
	tg.alert = false
	tg.face = Vector2.RIGHT
	h.player.pos = tg.pos + Vector2(20, 0)
	check(not h.takedown(), "no takedown from the front")
	h.player.pos = tg.pos + Vector2(-20, 0)
	var al: float = h.alarm
	check(h.takedown() and tg.dead, "takedown from behind")
	check(h.alarm == al, "takedown is silent")
	# coin lure: an unaware guard walks toward the clink, no alarm
	var lg: Dictionary = h.guards[0]
	lg.alert = false
	h.player.pos = lg.pos + Vector2(-100, 0)
	var spot: Vector2 = lg.pos + Vector2(-60, 0)
	var al2: float = h.alarm
	check(h.throw_coin(spot) and lg.lure_t > 0.0, "coin lures a guard")
	check(h.alarm == al2 and h.coins == 3, "coin is silent and counted")
	lg.lure_t = 0.0
	# flashbang: blinds a guard in range, takedown works from the front on him
	var fg: Dictionary = h.guards[1]
	fg.alert = false
	fg.face = Vector2.RIGHT
	h.player.pos = fg.pos + Vector2(60, 0)
	check(h.throw_flashbang(fg.pos) and fg.stun_t > 0.0 and h.flashbangs == 1, "flashbang stuns")
	h.player.pos = fg.pos + Vector2(20, 0)
	check(h.takedown() and fg.dead, "stunned guard taken from the front")
	check(h.hitstop > 0.0 and h.focus <= 1.0, "kill hitstop")
	h.hitstop = 0.0
	# smoke: a guard can't see a player standing in it
	var sg: Dictionary = h.guards[2]
	sg.alert = false
	sg.sus = 0.0
	sg.face = Vector2.RIGHT
	h.player.pos = sg.pos + Vector2(80, 0)
	check(h.throw_smoke(h.player.pos) and h.in_smoke(h.player.pos) and h.smokes_left == 1, "smoke thrown")
	for k in 60:
		h._guards(0.05)
	check(not sg.alert, "guard doesn't spot you in smoke")
	h.smokes.clear()
	# hostage: needs to be behind him; then guards hold fire
	sg.face = Vector2.RIGHT
	h.player.pos = sg.pos + Vector2(20, 0)
	check(not h.toggle_hostage(), "no hostage from the front")
	h.player.pos = sg.pos + Vector2(-20, 0)
	check(h.toggle_hostage() and h.hostage >= 0, "grab hostage from behind")
	check(h.toggle_hostage() and sg.dead and h.hostage == -1, "release knocks him out")
	sg.dead = false # back on his feet for the tests below
	sg.held = false
	sg.hp = 2
	# disguise: strip the body from the takedown test, a guard at 100 px stays unaware
	var dg: Dictionary = h.guards[h.guards.size() - 1]
	h.player.pos = dg.pos
	check(h.take_uniform() and h.disguised, "uniform taken")
	check(not h.take_uniform(), "can't strip twice")
	var og: Dictionary = h.guards[3]
	og.alert = false
	og.sus = 0.0
	og.face = Vector2.RIGHT
	h.player.pos = og.pos + Vector2(100, 0)
	for k in 40:
		h._guards(0.05)
	check(not og.alert, "disguised player unnoticed at 100 px")
	# melee: a facing alerted guard is stunned, then a stunned one goes down on the next whack
	var mg: Dictionary = h.guards[h.guards.size() - 2]
	mg.alert = true
	mg.dead = false
	mg.face = Vector2.LEFT
	h.player.pos = mg.pos + Vector2(-25, 0)
	h.player.face = Vector2.RIGHT
	h.melee_cd = 0.0
	check(h.melee() and mg.stun_t > 0.0 and not mg.dead, "pistol-whip stuns")
	h.melee_cd = 0.0
	h.player.pos = mg.pos + Vector2(-20, 0)
	check(h.melee() and mg.dead, "second whack knocks him out")
	mg.dead = false # revive for the tests below
	mg.stun_t = 0.0
	mg.alert = false
	mg.hp = 2
	# a hostage who gets shot is released, not held forever
	var hg: Dictionary = h.guards[h.guards.size() - 2]
	hg.dead = false
	hg.held = true
	h.hostage = h.guards.size() - 2
	hg.dead = true
	h._guards(0.01)
	check(h.hostage == -1, "dead hostage is released")
	hg.dead = false
	hg.held = false
	hg.alert = false
	# SWAT: the vault floor has an overwatch marksman and a riot-gear heavy
	var kinds: Array = []
	for f in h.floors:
		for gg in f.guards:
			kinds.append(gg.kind)
	check("swat_sniper" in kinds and "swat_heavy" in kinds, "vault floor has a sniper and a heavy: %s" % str(kinds))
	# ammo and reload
	var a0: int = h.ammo
	h.player.pos = h.guards[0].pos + Vector2(-40, 0)
	h._shot_cd = 0.0
	h.shoot(h.guards[0].pos)
	check(h.ammo == a0 - 1 or h.ammo == a0, "a shot uses a round (jam excepted)")
	h.ammo = 0
	h._shot_cd = 0.0
	h.shoot(h.guards[0].pos)
	check(h.reload_t >= 0.0, "empty gun starts a reload")
	h.reload_t = 0.7 # inside the 40-65% window of 1.4 s
	h.reload_press()
	check(h.ammo == h.MAG and h.reload_t < 0.0, "perfect reload")
	h.ammo = 3
	h.reload_press()
	h.reload_t = 0.1
	h.reload_press()
	check(h.reload_t >= 0.0 and h.ammo == 3, "fumble keeps reloading")
	h.reload_t = -1.0
	h.ammo = h.MAG
	# plan board: kits, Plan B only after the alarm and only once
	h.apply_plan("quiet")
	check(h.smokes_left == 3 and h.coins == 6, "quiet kit")
	var ao: bool = h.alarm_on
	h.alarm_on = false
	check(not h.plan_b(), "no Plan B before the alarm")
	h.alarm_on = true
	check(h.plan_b() and h.plan == "loud" and h.flashbangs >= 3, "Plan B switches kit")
	check(not h.plan_b(), "Plan B only once")
	h.alarm_on = ao
	h.plan_b_used = false
	# shoot the first guard twice from point blank
	var g: Dictionary = h.guards[0]
	h.player.pos = g.pos + Vector2(-40, 0)
	for k in 8: # the starter gun jams now and then, so keep pulling until it falls
		if g.dead:
			break
		h._shot_cd = 0.0
		h.bloom = 0.0
		h.shoot(g.pos)
	check(g.dead, "shots drop a guard")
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
	c2.peek = 0.0
	c2.cd = 5.0
	var shots := 0
	for k in 200:
		h._crew_fight(c2, 1, g3, 0.016)
		if c2.peek > 0.0:
			shots += 1
	check(shots == 0, "hurt crewman stays down in cover")
	# three floors: stairs up, tougher guards higher up, alarm wakes the building
	check(h.floors.size() == 3 and h.fl == 0, "three floors, start in the lobby")
	var tier0: int = h.guards[0].tier
	h.player.pos = h.floors[0].up.get_center()
	h._unhandled_input_stairs()
	check(h.fl == 1 and h.guards.any(func(g): return g.tier == 1), "stairs up to offices with police")
	check(h.crew[1].floor == 1, "crew follow up the stairs")
	check(h.panel_pos != h.NOWHERE, "alarm panel is in the offices")
	h.player.pos = h.floors[1].up.get_center()
	h._unhandled_input_stairs()
	check(h.fl == 2 and h.safe_pos != h.NOWHERE and h.guards.any(func(g): return g.tier == 2), "vault floor with elite guards")
	h.alarm_off = true
	h._guards(0.1)
	check(h.alarm == 0.0 and not h.alarm_on, "alarm off keeps the building quiet")
	h.alarm_off = false
	h.alarm = 100.0
	h._guards(0.1)
	check(h.alarm_on and h.floors[0].guards.all(func(g): return g.alert), "alarm wakes every floor")
	h.player.pos = h.floors[2].down.get_center()
	h._unhandled_input_stairs()
	check(h.fl == 1, "stairs down")
	h._goto_floor(2)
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
