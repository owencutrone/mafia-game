extends Node
## Late-game bot: cheat-starts rich, then plays depots, rival bids and the casino on the real screens. Run: tools/run_tests.sh bot_empire_late
## (Old header follows.) Business Empire bot (title button, trailer, $300), real screens. Presses the REAL title button, plays BOT_DAYS (60)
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


func press_tab(sc: Node, want: String) -> bool:
	var panel: BusinessPanel = sc.biz
	for b in rail(panel):
		if b.text.strip_edges().to_lower().begins_with(want.to_lower()):
			b.pressed.emit()
			await frames(2)
			return true
	return false

func press_where(sc: Node, prefix: String, max_n := 99) -> int:
	var n := 0
	while n < max_n:
		var hit: Button = null
		for b in page(sc.biz):
			if b.text.strip_edges().to_lower().begins_with(prefix.to_lower()):
				hit = b
				break
		if hit == null:
			break
		hit.pressed.emit()
		await frames(2)
		n += 1
	return n


func press_all(sc: Node, tab: String, rounds := 3) -> int:
	if not await press_tab(sc, tab):
		return -1
	var n := 0
	var done := {}
	for r in rounds * 8:
		var hit: Button = null
		for bt in page(sc.biz):
			var t: String = bt.text.strip_edges().to_lower()
			if t.begins_with("take me") or t.begins_with("end the day") or t.begins_with("close") or t.begins_with("fire") or t.begins_with("sell the") or t.begins_with("sell for") or t.begins_with("sell back") or t.begins_with("sell it") or t.begins_with("shut") or t.begins_with("sell the"):
				continue
			var key := t + str(Game.money / 1000)
			if done.has(key):
				continue
			done[key] = true
			hit = bt
			break
		if hit == null:
			break
		if tab == "Casino":
			print("PRESS casino: ", hit.text.strip_edges().left(60), " owned ", CasinoOwn.owned(Game))
		hit.pressed.emit()
		await frames(2)
		n += 1
		if not sc.biz.visible:
			sc.biz.open()
			await press_tab(sc, tab)
	return n

func _ready() -> void:
	await get_tree().process_frame
	var sc := await start_from_title()
	if sc == null:
		get_tree().quit(1)
		return
	var b: Dictionary = Game.facts.biz
	Game.money = 20000000
	Game.respect = 80
	b.storage = Business.STORAGE.size() - 1
	Casino.state(Game).rel = 40
	CasinoExtra._st(Game).handle = 30000
	var panel: BusinessPanel = sc.biz
	panel.open()
	await frames(3)
	print("tabs: ", rail(panel).map(func(x): return x.text.strip_edges()))
	for d in 40:
		await dismiss(sc, "late day %d" % d)
		sc = tree().current_scene
		panel = sc.biz
		panel.open()
		await frames(2)
		if d == 0:
			await press_tab(sc, "Warehouses")
			print("WH buttons: ", page(sc.biz).map(func(x): return x.text.strip_edges()), " avail ", Warehouses.available(b), " storage ", b.storage)
			await press_tab(sc, "Casino")
			print("CAS buttons: ", page(sc.biz).map(func(x): return x.text.strip_edges()), " why ", CasinoOwn.why_not(Game))
		var w := await press_all(sc, "Warehouses")
		if d == 3 and w >= 0:
			if Warehouses.count(b) >= 2:
				print("BID opened: ", RivalDealers.open_bid(b, Game, "kim", 0))
				await press_tab(sc, "Warehouses")
				print("BID buttons: ", page(sc.biz).map(func(x): return x.text.strip_edges().left(50)))
				w += await press_where(sc, "Take the", 1) + await press_where(sc, "Counter", 1) + await press_where(sc, "Refuse", 1)
				print("BID after: ", RivalDealers.bid(b), " depots ", Warehouses.count(b))
		var c := await press_all(sc, "Casino")
		var n2 := await press_all(sc, "Empire", 1)
		if d < 8:
			print("CAS d%d: " % d, page(sc.biz).map(func(x): return x.text.strip_edges().left(40)))
		if d % 5 == 0:
			print("late day %d wh_btns %d casino_btns %d empire %d staff %d wage/wk %d depots %d casino_owned %s money %d" % [d, w, c, n2, Warehouses.staff(b), Warehouses.weekly_total(b), Warehouses.depots(b).size(), str(CasinoOwn.owned(Game)), Game.money])
		panel.visible = false
		Game.sleep()
		await frames(2)
		sc = tree().current_scene
		check(Game.money >= -1000000, "money sane day %d" % d)
	check(Warehouses.depots(b).size() >= 2, "bot bought depots: %d" % Warehouses.depots(b).size())
	check(CasinoOwn.owned(Game), "bot bought the casino")
	Game.delete_slot(3)
	print("PASS: empire late bot" if ok else "FAILED: empire late bot")
	get_tree().quit(0 if ok else 1)
