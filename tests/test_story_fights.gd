extends Node
## Santo Perro action modes (Driver autoload): fists combo, dodge-step, nonlethal, allies, goals, story heist floors/goals/escort, chase config.
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _fight(cfg: Dictionary) -> StreetFight:
	var f := StreetFight.new()
	f.cfg = cfg
	f.msg = Label.new()
	f.rng.seed = 4
	add_child(f)
	return f

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	# fists: jab, jab, hook on clicks; hook knocks him back; a thug (2 hp) falls to the combo; nonlethal = knocked out
	var f := _fight({"mode": "fists", "map": "garage", "enemies": 1, "names": ["Pudge"], "nonlethal": true, "tutorial": true})
	check(f.weapon == "fists" and f.foes.size() == 1 and f.foes[0].name == "Pudge", "fists config")
	var e: Dictionary = f.foes[0]
	e.pos = f.player.pos + Vector2(30, 0)
	e.cd = 99.0
	check(f.swing(e.pos) and f.combo == 1, "jab 1")
	check(not f.swing(e.pos), "swing has a cooldown")
	f.step(0.3, Vector2.ZERO, Vector2.INF)
	e.pos = f.player.pos + Vector2(30, 0)
	f.swing(e.pos)
	f.step(0.3, Vector2.ZERO, Vector2.INF)
	e.pos = f.player.pos + Vector2(30, 0)
	var hp_before: float = e.hp
	f.swing(e.pos)
	check(f.combo == 0, "hook ends the combo")
	check(e.hp < hp_before and e.dead and e.get("ko", false), "combo knocks him out")
	f.step(0.1, Vector2.ZERO, Vector2.INF)
	check(f.done and f.won and f.kills == 0 and f.kos == 1, "nonlethal win: 0 kills, 1 ko")
	# fists mode: foes walk up and punch (no tracers, no shots from afar); only guns mode shoots
	var fm := _fight({"mode": "fists", "enemies": ["thug"], "foe_acc": 3.0, "hp_mult": 2.0})
	check(fm.melee and fm.foes[0].hp == 4.0, "melee foes, hp_mult")
	var d0: float = fm.foes[0].pos.distance_to(fm.player.pos)
	var shots := 0
	for i in 60:
		fm.step(0.05, Vector2.ZERO, Vector2.INF)
		shots += fm.tracers.size()
	check(shots == 0 and fm.foes[0].pos.distance_to(fm.player.pos) < d0 - 150.0 and fm.player.hp == 4, "foe walks up, no shots from range")
	fm.foes[0].pos = fm.player.pos + Vector2(30, 0)
	fm.foes[0].aim = 0.0
	fm.foes[0].cd = 0.0
	for i in 80:
		fm.step(0.05, Vector2.ZERO, Vector2.INF)
	check(fm.player.hp < 4, "foe punches at arm's reach")
	var gm := _fight({"mode": "guns", "enemies": ["thug"]})
	check(not gm.melee, "guns mode: foes shoot")
	# every map draws (pixel people, floor, props) without script errors, including dead and knocked-out people
	for m in ["street", "rooftop", "alley", "yard", "garage", "terrace_street", "barber", "bank_lobby", "nightclub"]:
		var fd := _fight({"map": m, "enemies": ["thug", {"kind": "gang_soldier", "n": 2}], "names": ["Pudge", "White Suit"], "allies": ["moss"], "goal": "reach", "nonlethal": true})
		fd.foes[0].dead = true
		fd.foes[1].dead = true
		fd.foes[1].ko = true
		for i in 3:
			await get_tree().process_frame
		fd.queue_free()
	# heavy punch hits harder and knocks back
	var f2 := _fight({"weapon": "fists", "enemies": ["thug", "thug"]})
	var t: Dictionary = f2.foes[0]
	t.pos = f2.player.pos + Vector2(30, 0)
	var x0: float = t.pos.x
	f2.swing(t.pos, true)
	check(t.hp <= 0.6 and t.pos.x > x0 + 20.0, "heavy punch: big damage and knock-back")
	# dodge-step: moves fast, hits miss during the first 0.18 s, cooldown
	var f3 := _fight({"enemies": ["thug"], "weapon": "pistol"})
	var x1: float = f3.player.pos.x
	check(f3.dodge(Vector2.DOWN) and not f3.dodge(Vector2.DOWN), "dodge once, then cooldown")
	f3.step(0.1, Vector2.ZERO, Vector2.INF)
	check(f3.player.pos.y > 320.0 + 20.0 and absf(f3.player.pos.x - x1) < 1.0, "dodge slides")
	# goals: hold ends on the timer, reach on the exit, protect fails if an ally falls
	var f4 := _fight({"goal": "hold", "secs": 1.0, "enemies": []})
	f4.step(0.5, Vector2.ZERO, Vector2.INF)
	check(not f4.done, "hold: not yet")
	f4.step(0.6, Vector2.ZERO, Vector2.INF)
	check(f4.done and f4.won, "hold: survived")
	var f5 := _fight({"goal": "reach", "exit": [100, 300, 100, 100], "enemies": []})
	f5.step(0.1, Vector2.ZERO, Vector2.INF)
	check(f5.done and f5.won, "reach: standing in the exit wins")
	var f6 := _fight({"allies": ["moss"], "protect": true, "enemies": ["thug"]})
	check(f6.allies.size() == 1, "ally added")
	f6.allies[0].dead = true
	f6.step(0.1, Vector2.ZERO, Vector2.INF)
	check(f6.done and not f6.won, "protect: ally down loses")
	# 16 armed people at most
	var many: Array = []
	for i in 30:
		many.append("thug")
	var f7 := _fight({"enemies": many, "allies": ["a", "b", "c"]})
	check(f7._armed_now() <= FightCfg.MAX_ARMED, "armed people capped at 16 (%d)" % f7._armed_now())
	# guns still work with the old default config
	var f8 := _fight({"weapon": "revolver", "enemies": ["gang_soldier"]})
	check(f8.mag == 6 and f8.ammo == 6, "revolver mag")
	# story heist: one floor, reach the exit, escort, unarmed
	for nf in [1, 2, 3]:
		var h: Node = load("res://scenes/heist.tscn").instantiate()
		h.story = {"floors": nf, "room": "harbor_vault", "goal": "escort", "escort": {"name": "Pudge"}, "loadout": {"armed": false}, "noise_scale": 0.5, "guards": 2}
		add_child(h)
		await get_tree().process_frame
		check(h.floors.size() == nf, "heist floors %d" % nf)
		check(not h.armed and h.noise_scale == 0.5 and h.step == 2, "heist loadout and goal")
		check(h.escort_i >= 0 and h.crew[h.escort_i].escort, "escort present")
		for d in h.floors:
			check(d.guards.size() <= 2, "guard cap")
		if nf == 1:
			check(h.exit_rect.size != Vector2.ZERO and h.safe_pos != Vector2(-9999, -9999), "solo floor has an exit and a safe")
		h.set_process(false)
		h.crew[h.escort_i].pos = Vector2(5, 5)
		h.player.pos = h.exit_rect.get_center()
		h._objective(0.1)
		check(not h.over, "escort not at the exit: not done")
		h.crew[h.escort_i].pos = h.exit_rect.get_center()
		h._objective(0.1)
		check(h.over and h.result.ok, "escort at the exit: done")
		h.queue_free()
	# chase config
	var c := Chase.new()
	c.cfg = {"length": 10.0, "vehicle": "boat", "lines": [["d", "Hold on."], ["y", "Faster!"]], "cops": 1}
	c.msg = Label.new()
	add_child(c)
	check(c.length == 10.0 and c.hp == 7 and c.car.max_speed < 270.0, "chase vehicle and length")
	c.step(3.5, Vector2.ZERO)
	check(c.line_text.contains("Hold on"), "passenger line shows")
	c.pu.cops.clear()
	c.step(7.0, Vector2.ZERO)
	check(c.done, "chase ends at its length")
	print("RESULT: ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
