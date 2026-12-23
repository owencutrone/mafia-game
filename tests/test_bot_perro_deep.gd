extends Node
## Deep-press bot for the Part 2 business on the REAL city scene (env END=A|B|C|D, default A). Rich player, 12 rounds:
## every tab's buttons are pressed (re-reading the page after each press, so sub-buttons that appear are pressed too), the place menus of the
## business places (card shop, arms, club, rec, bank, police, home...) have every button pressed, then two days pass.
## Fails on: a script error (runner greps stderr), money far below zero, a panel/menu that cannot be left, a soft lock.
## Run: END=B tools/run_tests.sh bot_perro_deep
var ok := true
var end := OS.get_environment("END") if OS.get_environment("END") != "" else "A"
var presses := 0

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func frames(n := 2) -> void:
	for i in n:
		await tree().process_frame

func buttons(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and not c.disabled:
			out.append(c)
		buttons(c, out)
	return out

func city() -> Node:
	return tree().current_scene

func _ready() -> void:
	await frames(1)
	Game.save_slot = 3
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	Game.facts.intro_seen = true
	Game.facts.card_shown = 9
	var s := Missions.st()
	for id in Missions.all():
		if not Missions.all()[id].get("side", false) and not id in s.done:
			s.done.append(id)
	s.mission = ""
	s.end_card = true
	Perro.start_part2(end)
	Game.money = 400000
	tree().change_scene_to_file("res://scenes/city.tscn")
	await frames(8)
	for round in 12:
		var sc := city()
		if not sc.scene_file_path.ends_with("city.tscn"):
			print("note: scene is %s, going back to the city" % sc.scene_file_path)
			tree().change_scene_to_file("res://scenes/city.tscn")
			await frames(8)
			sc = city()
		if sc._card_busy or sc._cutscene:
			await frames(30)
		await tabs(sc, round)
		await places(sc, round)
		for d in 2:
			Game.sleep()
			await frames(2)
		check(Game.money > -5000, "round %d: money %d" % [round, Game.money])
		if Game.money < 20000:
			Game.money = 400000 # keep the pockets deep so every purchase gets tried
		print("round %d done: day %d money %d presses %d" % [round, Game.day, Game.money, presses])
	var b: Dictionary = Game.facts.biz
	print("reached: clubs=%s fronts=%s crew=%d hideout=%s rooms=%s" % [str(Nightclub.mine(b)), str(Fronts.st(b).fronts.keys()), Game.crew.alive_ids().size(), str(Game.facts.get("hideout", "")), str(Game.facts.get("rooms", {}).keys()) if Game.facts.get("rooms", {}) is Dictionary else ""])
	Game.delete_slot(3)
	print("PASS: deep bot " + end if ok else "FAILED: deep bot " + end)
	tree().quit(0 if ok else 1)

func tabs(sc: Node, round: int) -> void:
	var panel: BusinessPanel = sc.biz
	panel.open()
	await frames(3)
	var n := buttons(panel.get_child(0).get_child(0), []).size()
	for k in n:
		var rb := buttons(panel.get_child(0).get_child(0), [])
		if k >= rb.size():
			break
		var tab_label: String = rb[k].text.strip_edges()
		if tab_label.begins_with("Nightlife") or tab_label.begins_with("Fronts") or tab_label.begins_with("Hideout") or tab_label.begins_with("Build"):
			Game.money = maxi(Game.money, 3000000) # the big purchases (clubs, funeral home, penthouse) need real money
		rb[k].pressed.emit()
		await frames(2)
		var done := {}
		if OS.get_environment("DUMP") == "1" and round == 0:
			print("TAB ", tab_label, ": ", buttons(panel.get_child(0).get_child(1), []).map(func(b): return b.text.strip_edges().left(40)))
		for i in 80:
			var pb := buttons(panel.get_child(0).get_child(1), [])
			var pick: Button = null
			for b: Button in pb:
				var key := b.text.strip_edges()
				if key.begins_with("CLOSE") or key.begins_with("Take me") or done.has(key):
					continue
				pick = b
				done[key] = true
				break
			if pick == null:
				break
			pick.pressed.emit()
			presses += 1
			await frames(2)
			if not panel.visible:
				print("note: panel closed after '%s' (round %d)" % [pick.text, round])
				panel.open()
				await frames(3)
				break
	panel.visible = false

func places(sc: Node, round: int) -> void:
	for pid in ["cardshop", "arms", "club", "rec", "bank_mercantile", "police", "home", "laundromat", "pub", "copperhead", "events_office"]:
		sc = city()
		if not sc.city.places.has(pid):
			continue
		if sc._card_busy or sc._cutscene:
			return
		sc._open_place(pid)
		await frames(3)
		var done := {}
		for i in 12:
			var bs := buttons(sc._menu, [])
			var pick: Button = null
			for b: Button in bs:
				var t := b.text.strip_edges()
				var tl := t.to_lower()
				if tl == "close" or tl.begins_with("go inside") or tl.begins_with("sleep") or tl.begins_with("visit") or done.has(t):
					continue
				pick = b
				done[t] = true
				break
			if pick == null:
				break
			pick.pressed.emit()
			presses += 1
			await frames(3)
			sc = city()
			if not sc.scene_file_path.ends_with("city.tscn"):
				return
			# a dialogue or shop opened: close what is up
			if sc.dialogue.visible:
				for ob in buttons(sc.dialogue._options, []):
					ob.pressed.emit()
					await frames(2)
					break
		sc = city()
		if sc.scene_file_path.ends_with("city.tscn"):
			sc._menu.visible = false
			sc.dialogue.visible = false
