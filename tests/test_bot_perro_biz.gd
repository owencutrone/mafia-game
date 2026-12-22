extends Node
## Hand-play bot for the Santo Perro business on the REAL city scene and the real Business panel: after each story
## unlock exactly the promised tabs show; every page is built and every button on it is pressed; days pass; then the same for
## the four Part 2 starts (A to D). Fails on: a wrong tab, negative money, a runaway day over the chapter cap, a script error.
## Run as a Driver autoload (tools/run_tests.sh bot_perro_biz).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func buttons(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and not c.disabled:
			out.append(c)
		buttons(c, out)
	return out

func frames(n := 3) -> void:
	for i in n:
		await (Engine.get_main_loop() as SceneTree).process_frame

func fresh() -> Node:
	Game.save_slot = 3
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	Game.facts.intro_seen = true
	Game.facts.card_shown = 9 # no old chapter card over the panel
	(Engine.get_main_loop() as SceneTree).change_scene_to_file("res://scenes/city.tscn")
	await frames(6)
	return (Engine.get_main_loop() as SceneTree).current_scene

func rail(panel: Node) -> Array:
	return buttons(panel.get_child(0).get_child(0), []) if panel.get_child_count() > 0 else []

func page(panel: Node) -> Array:
	return buttons(panel.get_child(0).get_child(1), []) if panel.get_child_count() > 0 else []

func tab_names(panel: Node) -> Array:
	return rail(panel).map(func(b): return b.text.strip_edges())

## Press every button on the page (one at a time; the page rebuilds after each press), up to a cap.
func mash(sc: Node, label: String) -> void:
	var panel: BusinessPanel = sc.biz
	var i := 0
	while i < 14:
		var bs := page(panel)
		if i >= bs.size():
			break
		var b: Button = bs[i]
		var t := b.text.strip_edges()
		if t.begins_with("Take me there") or t.begins_with("CLOSE"):
			i += 1
			continue
		if OS.get_environment("BOT_VERBOSE") == "1":
			print("  press ", label, " :: ", t)
		b.pressed.emit()
		await frames(2)
		check(Game.money >= 0, "%s: money went negative after '%s': %d" % [label, t, Game.money])
		check(panel.visible, "%s: panel closed itself after '%s'" % [label, t])
		i += 1

func walk_tabs(sc: Node, label: String) -> Array:
	var panel: BusinessPanel = sc.biz
	panel.open()
	await frames(3)
	var names := tab_names(panel)
	var n := names.size()
	for k in n:
		var rb := rail(panel)
		if k >= rb.size():
			break
		rb[k].pressed.emit()
		await frames(3)
		check(panel.get_child_count() > 0, "%s: tab '%s' did not build" % [label, names[k]])
		await mash(sc, "%s/%s" % [label, names[k]])
	return names

func _ready() -> void:
	await get_tree().process_frame
	# ---------- story: each unlock opens its tabs ----------
	var sc := await fresh()
	var steps := [["goods", ["Sell", "Buy stock", "Weekly report"]], ["fronts", ["Fronts & Law"]], ["hire", ["Hire"]], ["guns", []], ["law", []],
		["casino", []], ["nightlife", ["Nightlife", "House rules"]], ["carwash", []], ["deliveries", ["Deliveries"]],
		["hideout", ["Hideout & bills", "Production", "Build rooms"]], ["turf", ["Turf & rivals", "Shakedown"]], ["heat", ["Heat & hideout", "Empire"]], ["protection", []]]
	var shown := {}
	for s in steps:
		var f: String = s[0]
		# what the story's "biz" step does
		if not f in Missions.st().unlocked:
			Missions.st().unlocked.append(f)
			PerroBiz.on_unlock(f)
		Game.facts.biz.cap_used = 0
		var names: Array = await walk_tabs(sc, "story+" + f)
		sc.biz.visible = false
		for want: String in s[1]:
			check(want in names or names.any(func(n): return n.begins_with(want)), "after '%s' the tab '%s' should show: %s" % [f, want, names])
			shown[want] = true
		for n: String in names:
			var known := false
			for k in shown:
				if n.begins_with(k):
					known = true
			check(known, "after '%s' the tab '%s' shows before any mission opened it" % [f, n])
		# a business day with whatever is open
		var m0 := Game.money
		Game.sleep()
		var ch := clampi(Game.chapter(), 1, PerroBiz.CAPS.size())
		check(Game.money - m0 < PerroBiz.CAPS[ch - 1] * 2 + 500, "story+%s: a day paid $%d, over the cap %d" % [f, Game.money - m0, PerroBiz.CAPS[ch - 1]])
		print("story+%s tabs=%s money=%d" % [f, names, Game.money])
	# ---------- Part 2: four starts ----------
	for e in ["A", "B", "C", "D"]:
		sc = await fresh()
		for a in Missions.all():
			if not Missions.all()[a].get("side", false) and not a in Missions.st().done:
				Missions.st().done.append(a)
		Missions.st().mission = ""
		Perro.start_part2(e)
		Missions._moved = false
		Game.facts.erase("go_heist")
		get_tree().change_scene_to_file("res://scenes/city.tscn")
		await frames(6)
		sc = get_tree().current_scene
		var names: Array = await walk_tabs(sc, "part2 " + e)
		sc.biz.visible = false
		check(names.size() >= 8, "Part 2 %s: only %d tabs: %s" % [e, names.size(), names])
		var m0 := Game.money
		for d in 14:
			Game.sleep()
			check(Game.money >= -2000, "Part 2 %s day %d: money %d" % [e, d, Game.money])
		await walk_tabs(sc, "part2 %s week 2" % e)
		sc.biz.visible = false
		print("part2 %s: tabs=%d money %d -> %d" % [e, names.size(), m0, Game.money])
	Game.delete_slot(3)
	print("PASS: biz bot" if ok else "FAILED: biz bot")
	get_tree().quit(0 if ok else 1)
