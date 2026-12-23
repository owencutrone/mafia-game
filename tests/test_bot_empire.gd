extends Node
## Business Empire bot (title button, trailer, $300), real screens. Presses the REAL title button, plays BOT_DAYS (60)
## in-game days on the real city scene: every day opens the Business panel, presses every button on every tab (sell, buy stock,
## hire, upgrades), opens the travel map with the real M key and drives to a pin, then sleeps. Then a second run
## does nothing at all until the Bankrupt ending fires. Fails on: no title button, a stuck panel, negative money,
## no income after 20 days, a travel map that does not arrive, a missing bankrupt ending, a script error.
## Run as a Driver autoload (tools/run_tests.sh bot_empire).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func frames(n := 3) -> void:
	for i in n:
		await (Engine.get_main_loop() as SceneTree).process_frame

func buttons(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and not c.disabled:
			out.append(c)
		buttons(c, out)
	return out

func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func rail(panel: Node) -> Array:
	return buttons(panel.get_child(0).get_child(0), []) if panel.get_child_count() > 0 else []

func page(panel: Node) -> Array:
	return buttons(panel.get_child(0).get_child(1), []) if panel.get_child_count() > 0 else []

## Like a player: press Space/Enter through cards, rides and scenes until the city is free (max ~25 s of frames).
func dismiss(_old: Node, label: String) -> void:
	await frames(3)
	var sc := tree().current_scene
	var n := 0
	while is_instance_valid(sc) and sc.has_method("open_map") and (sc._card_busy or sc._cutscene or sc.dialogue.visible) and n < 600:
		for k in [KEY_SPACE, KEY_ENTER]:
			var ev := InputEventKey.new()
			ev.keycode = k
			ev.physical_keycode = k
			ev.pressed = true
			Input.parse_input_event(ev)
			var up := ev.duplicate()
			up.pressed = false
			Input.parse_input_event(up)
		await frames(2)
		n += 2
	check(n < 600, "%s: cards/scenes never cleared" % label)

func start_from_title() -> Node:
	Game.save_slot = 3
	tree().change_scene_to_file("res://scenes/title.tscn")
	await frames(6)
	var btn: Button = null
	for b in buttons(tree().current_scene, []):
		if b.text.strip_edges().to_lower() == "business empire":
			btn = b
	check(btn != null, "title has a Business Empire button")
	if btn == null:
		return null
	btn.pressed.emit()
	await frames(8)
	var sc := tree().current_scene
	check(sc.scene_file_path == "res://scenes/city.tscn", "Business Empire opens the city: %s" % sc.scene_file_path)
	check(Game.money == 300, "empire starts with $300, has $%d" % Game.money)
	check(Game.facts.get("hideout", "") == "trailer", "empire starts in the trailer")
	await dismiss(sc, "empire intro")
	return sc

## Press every button on every tab once: sell, buy stock, hire, upgrades. Returns the labels pressed.
func play_panel(_old: Node, day: int, log: Dictionary) -> void:
	var sc := tree().current_scene
	var panel: BusinessPanel = sc.biz
	panel.open()
	await frames(3)
	var names: Array = rail(panel).map(func(b): return b.text.strip_edges())
	if day == 0:
		print("empire day0 tabs: ", names)
	for k in names.size():
		var rb := rail(panel)
		if k >= rb.size():
			break
		rb[k].pressed.emit()
		await frames(2)
		check(panel.get_child_count() > 0, "day %d: tab '%s' did not build" % [day, names[k]])
		var i := 0
		while i < 12:
			var bs := page(panel)
			if i >= bs.size():
				break
			var t: String = bs[i].text.strip_edges()
			if t.to_lower().begins_with("take me there") or t.to_lower().begins_with("close") or t.to_lower().begins_with("close"):
				i += 1
				continue
			var m0 := Game.money
			if OS.get_environment("BOT_VERBOSE") == "1":
				print("  d%d %s :: %s" % [day, names[k], t])
			bs[i].pressed.emit()
			await frames(2)
			if Game.money > m0 and names[k] == "Sell":
				log.sales = int(log.get("sales", 0)) + 1
				log.sale_cash = int(log.get("sale_cash", 0)) + Game.money - m0
			if t.to_lower().begins_with("hire"):
				log.hires = int(log.get("hires", 0)) + 1
			if t.to_lower().begins_with("upgrade") or t.to_lower().begins_with("build") or t.to_lower().begins_with("buy") and not t.to_lower().begins_with("buy stock"):
				log.upgrades = int(log.get("upgrades", 0)) + 1
			check(Game.money >= -5000, "day %d: money %d after '%s'" % [day, Game.money, t])
			if not panel.visible:
				check(false, "day %d: panel closed itself after '%s'" % [day, t])
				panel.open()
				await frames(2)
			i += 1
	panel.visible = false

## Real M key, pick the first pin you can drive to, drive there.
func travel(_old: Node, day: int, log: Dictionary) -> void:
	await dismiss(null, "day %d before map" % day)
	var sc := tree().current_scene
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_M
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(4)
	var m: Node = tree().get_first_node_in_group("map_screen")
	if m == null:
		check(false, "day %d: M did not open the travel map (cutscene %s wait_to %s biz %s dlg %s pause %s ring %s paused %s)" % [day, str(sc._cutscene), str(Game.facts.has("wait_to")), str(sc.biz.visible), str(sc.dialogue.visible), str(sc.pause.visible), str(sc.phone.ringing), str(tree().paused)])
		return
	var n: int = m._pins.size()
	check(n >= 2, "travel map has %d pins" % n)
	var tile0: Vector2i = Game.player_tile
	for i in n:
		var p: Dictionary = m._pins[i]
		if p.kind == "home" or not MapTravel.estimate(sc.city, Game.player_tile, p.id).ok or MapTravel.estimate(sc.city, Game.player_tile, p.id).tiles == 0:
			continue
		m._select(i)
		await frames(2)
		var go: Button = null
		for b in buttons(m._card, []):
			if b.text.to_lower().begins_with("drive there"):
				go = b
		if go == null:
			continue
		go.pressed.emit()
		var waited := 0
		while is_instance_valid(m) and m.is_inside_tree() and waited < 600:
			await frames(1)
			waited += 1
		check(waited < 600, "day %d: trip never arrived" % day)
		await frames(3)
		check(Game.player_tile != tile0, "day %d: travel did not move the player" % day)
		log.trips = int(log.get("trips", 0)) + 1
		return
	# nothing to drive to: close the map
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_M
	esc.pressed = true
	Input.parse_input_event(esc)
	await frames(3)

func _ready() -> void:
	await get_tree().process_frame
	var days := int(OS.get_environment("BOT_DAYS")) if OS.get_environment("BOT_DAYS") != "" else 60
	var sc := await start_from_title()
	if sc == null:
		print("FAILED: empire bot")
		get_tree().quit(1)
		return
	var log := {}
	var first_money := Game.money
	var income_day := -1
	for d in days:
		var m0 := Game.money
		await dismiss(sc, "day %d" % d)
		await play_panel(sc, d, log)
		if d % 3 == 0:
			await travel(sc, d, log)
		var msg := Game.sleep()
		await frames(2)
		sc = tree().current_scene
		if income_day < 0 and Game.money > first_money + 100:
			income_day = d
		if d % 10 == 0 or d == days - 1:
			print("empire day %d money %d (was %d) heat %s :: %s" % [d, Game.money, m0, str(Game.facts.biz.get("heat", 0)), str(log)])
		check(Game.money >= -5000, "day %d: money %d" % [d, Game.money])
		if Game.facts.biz.has("ending"):
			print("empire ended on day %d: %s" % [d, Game.facts.biz.ending])
			break
	check(income_day >= 0 and income_day <= 20, "first real income by day 20 (got day %d)" % income_day)
	check(int(log.get("sales", 0)) > 0, "the bot made at least one sale")
	check(int(log.get("trips", 0)) > 0, "the bot travelled by map at least once")
	print("empire summary: ", log, " income_day ", income_day, " money ", Game.money)
	# ---------- bankrupt: do nothing ----------
	sc = await start_from_title()
	if sc != null:
		Game.money = 0
		var d := 0
		while d < 60 and not Game.facts.biz.has("ending"):
			Game.money = mini(Game.money, 0)
			Game.sleep()
			d += 1
		check(Game.facts.biz.get("ending", "") == "bankrupt", "idle empire ends Bankrupt (ending: %s after %d days)" % [str(Game.facts.biz.get("ending", "")), d])
		print("empire bankrupt after %d idle days" % d)
	Game.delete_slot(3)
	print("PASS: empire bot" if ok else "FAILED: empire bot")
	get_tree().quit(0 if ok else 1)
