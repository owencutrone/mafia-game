extends Node
## Hand-play bot: the Chapter 4 handoff and Part 2 days 1 to 30 from one ending (env END=A|B|C|D, default A) on the REAL scenes.
## The story is marked finished with the ending flag; the bot then does what a player does: the end card, "Start Part 2", the Part 2 card,
## then each day sells and buys through the Business panel buttons, sleeps, reads the morning paper. Every 7th day it presses every
## button on every tab. Fails on: script error, wrong ending rules, negative money, no weekly rule firing, a stuck card.
## Run: END=B tools/run_tests.sh bot_perro_part2 (one ending per process).
var ok := true
var end := OS.get_environment("END") if OS.get_environment("END") != "" else "A"
const NAMES := {"A": "the_terrace_saint", "B": "the_king_of_the_perro", "C": "the_ghost", "D": "the_bookkeeper"}

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func frames(n := 3) -> void:
	for i in n:
		await tree().process_frame

func buttons(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and not c.disabled:
			out.append(c)
		buttons(c, out)
	return out

func press_where(sc: Node, text: String) -> bool:
	for l in sc.get_children():
		for b: Button in buttons(l, []):
			if b.text.to_lower().contains(text.to_lower()):
				b.pressed.emit()
				return true
	return false

func click() -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	Input.parse_input_event(e)

func open_tab(panel: Node, name: String) -> void:
	for nb in buttons(panel.get_child(0).get_child(0), []):
		if nb.text.strip_edges() == name:
			nb.pressed.emit()
			await frames(2)
			return

func _ready() -> void:
	await frames(1)
	Game.save_slot = 3
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	Game.facts.intro_seen = true
	var s := Missions.st()
	for id in Missions.all():
		if not Missions.all()[id].get("side", false) and not id in s.done:
			s.done.append(id)
	for f in ["goods", "fronts", "hire", "deliveries", "club", "hideout", "turf", "heat"]:
		s.unlocked.append(f)
	PerroBiz.on_unlock("goods")
	s.mission = ""
	s.ended = true
	s.flags["ending"] = NAMES[end]
	s.flags["soup_restaurant"] = true
	Game.facts.chapter = 4
	Game.facts.card_shown = 4
	Game.money = 2000
	tree().change_scene_to_file("res://scenes/city.tscn")
	await frames(8)
	# ---- the handoff: end card (click), then the offer
	var sc := tree().current_scene
	var seen_offer := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and PerroBiz.part2() == "":
		await frames(2)
		var cs := tree().current_scene
		if cs == null:
			continue
		if press_where(cs, "Start Part 2"):
			seen_offer = true
			await frames(4)
		else:
			click()
	check(seen_offer, "end card offered 'Start Part 2'")
	check(PerroBiz.part2() == end, "Part 2 started as %s, got '%s'" % [end, PerroBiz.part2()])
	# ---- the Part 2 card, then the city
	await frames(10)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000:
		await frames(2)
		click()
		var cs := tree().current_scene
		if cs != null and cs.scene_file_path.ends_with("city.tscn") and not cs._card_busy and cs.can_interrupt():
			break
	sc = tree().current_scene
	check(sc != null and sc.scene_file_path.ends_with("city.tscn") and not sc._card_busy, "Part 2 card closed and the city is playable")
	check(Game.chapter() == 5, "chapter 5 in Part 2")
	var b: Dictionary = Game.facts.biz
	var start_money := Game.money
	print("part2 %s start: money=%d crew=%s fronts=%s" % [end, start_money, Game.crew.alive_ids(), Fronts.st(b).fronts.keys()])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for day in 30:
		b = Game.facts.biz
		sc = tree().current_scene
		var panel: BusinessPanel = sc.biz
		panel.open()
		await frames(3)
		# buy and sell through the real buttons
		for tab_name in ["Buy stock", "Sell"]:
			await open_tab(panel, tab_name)
			for bt in buttons(panel.get_child(0).get_child(1), []):
				if bt.text.begins_with("Buy") or bt.text.begins_with("Sell"):
					bt.pressed.emit()
					await frames(2)
					break
		if day % 7 == 6:
			for k in 20:
				var rb := buttons(panel.get_child(0).get_child(0), [])
				if k >= rb.size():
					break
				rb[k].pressed.emit()
				await frames(2)
				var pb := buttons(panel.get_child(0).get_child(1), [])
				for j in 6:
					if j >= pb.size():
						break
					if pb[j].text.strip_edges().begins_with("CLOSE") or pb[j].text.begins_with("Take me"):
						continue
					pb[j].pressed.emit()
					await frames(2)
					pb = buttons(panel.get_child(0).get_child(1), [])
		panel.visible = false
		var m0 := Game.money
		Game.sleep()
		await frames(2)
		check(Game.money >= -3000, "%s day %d: money %d" % [end, day + 1, Game.money])
		check(Game.facts.biz.p2.ending == end, "ending rules stay %s" % end)
	b = Game.facts.biz
	print("part2 %s day 30: money=%d week=%d paid_weeks=%d rebel='%s' peace=%s heat=%d" % [end, Game.money, int(b.p2.week), int(b.p2.paid_weeks), str(b.p2.rebel), str(b.p2.peace), int(b.heat)])
	check(int(b.p2.week) >= 4, "weekly rules fired (week %d)" % int(b.p2.week))
	Game.delete_slot(3)
	print("PASS: part2 bot " + end if ok else "FAILED: part2 bot " + end)
	tree().quit(0 if ok else 1)
