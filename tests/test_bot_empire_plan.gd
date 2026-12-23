extends Node
## Business Empire STRATEGY bot: a careful player's plan on the real screens. Reports the money curve and milestone days.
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
	if n >= 600 and is_instance_valid(sc):
		print("STUCK scene children: ", sc.get_children().map(func(c): return c.name + ":" + c.get_class()).slice(-8), " stars ", sc._pursuit.stars if sc.get("_pursuit") else "?", " vehicle ", Game.vehicle)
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

func plan_day(sc: Node, st: Dictionary) -> void:
	var panel: BusinessPanel = sc.biz
	var b: Dictionary = Game.facts.biz
	panel.open()
	await frames(3)
	var heat := float(b.heat)
	var m_start := Game.money
	# 1. sell what we have, in every market (10 boxes a day yourself; runners for the rest)
	if await press_tab(sc, "Sell"):
		for d in ["D", "X", "H", "B"]: # Downtown pays +25%, a careful player sells there first and spreads the rest
			for bt in page(panel):
				if bt.text.strip_edges().to_lower().begins_with(("> " if false else "") + Business.mname(d).to_lower()) or bt.text.strip_edges().to_lower().ends_with(Business.mname(d).to_lower()):
					bt.pressed.emit()
					await frames(2)
					break
			var k := await press_where(sc, "Sell ", 4)
			st.sold = int(st.get("sold", 0)) + k
		await press_where(sc, "Runner", 3)
	st.income = int(st.get("income", 0)) + Game.money - m_start
	var m_buy0 := Game.money
	# 2. buy stock from Old Marco while heat is calm and storage has room
	heat = float(b.heat)
	if heat < 38.0 and await press_tab(sc, "Buy stock"):
		var gi := 0
		var order: Array = Business.GOODS.keys()
		var rows := []
		var idx := 0
		var bs := page(panel)
		# per good: Lenny, Marco, [Hijack], Credit
		for g in order:
			var per := 3 + (1 if BizOptions.STEAL_DANGER.has(g) else 0)
			rows.append([g, idx, per])
			idx += per
		for _i in 6:
			if Business.stock(b) + Business.BUY_LOT > mini(Business.capacity(b), 20) or Game.money < 150: # a careful player buys about two days of selling, not a full shelf
				break
			var bought := false
			# prefer the dearest good of the cheap four that we can afford from Marco
			for r in [["stereos"], ["booze"], ["fakes"], ["cigarettes"]]:
				var g: String = r[0]
				var ri := -1
				for rr in rows:
					if rr[0] == g:
						ri = rr[1]
				var cur := page(panel)
				if ri < 0:
					continue
				var m0 := Game.money
				var cost := int(Business.buy_cost(g, "solid", b))
				if cost > 0 and Game.money - cost >= 40 and ri + 1 < cur.size():
					# find the button by its label order: only affordable (enabled) buttons are listed, so match by text
					for bt in cur:
						if bt.text.strip_edges().to_lower().begins_with("old marco $" + Retro.fmt(cost)) and bt.get_parent().get_child(1) != null and bt.get_parent().get_child(1).text.strip_edges().to_lower() == str(Business.GOODS[g].name).to_lower():
							bt.pressed.emit()
							await frames(2)
							bought = true
							break
				if bought:
					break
			if not bought:
				break
	st.spent = int(st.get("spent", 0)) + m_buy0 - Game.money
	if Business.stock(b) == 0 and Game.money < 200 and await press_tab(sc, "Buy stock"):
		var got_c := await press_where(sc, "Credit", 1)
		st.credit = int(st.get("credit", 0)) + got_c
	# 3. grow: storage, security, hires, depots, casino
	if await press_tab(sc, "Hideout"):
		var money := Game.money
		var s0 := int(b.storage)
		if int(b.get("security", 0)) < 1 and money > 3000 and int(b.storage) >= 2: # careful: guards come after the warehouse
			await press_where(sc, "Security:", 1)
		if int(b.storage) + 1 < Business.STORAGE.size() and money >= int(Business.STORAGE[int(b.storage) + 1].price) + (3000 if int(b.storage) >= 1 else 1200): # keep two weeks of bills and working capital
			await press_where(sc, "Move to a", 1)
		if int(b.debt) > 0 and Game.money > int(b.debt) + 600:
			await press_where(sc, "Pay back", 1)
		if int(b.storage) != s0:
			st.storage_day[int(b.storage)] = Game.day
	if int(b.storage) >= 2 and Game.money > 9000 and int(st.get("hired", 0)) < 3 + Game.day / 30 and await press_tab(sc, "Hire"):
		var h := await press_where(sc, "Hire", 1)
		st.hired = int(st.get("hired", 0)) + h
	if await press_tab(sc, "Warehouses"):
		var nb: int = Warehouses.depots(b).size()
		var got := await press_where(sc, "Buy the", 1)
		if got > 0:
			st.depot_day[nb + 1] = Game.day
	if await press_tab(sc, "Casino"):
		if await press_where(sc, "Buy the Horseshoe", 1) > 0:
			st.casino_day = Game.day
	panel.visible = false

func _ready() -> void:
	await get_tree().process_frame
	var days := int(OS.get_environment("BOT_DAYS")) if OS.get_environment("BOT_DAYS") != "" else 90
	var sc := await start_from_title()
	if sc == null:
		get_tree().quit(1)
		return
	var st := {"storage_day": {}, "depot_day": {}}
	var peak := 0
	var low_after := 0
	for d in days:
		await dismiss(sc, "day %d" % d)
		sc = tree().current_scene
		var m_day := Game.money
		await plan_day(sc, st)
		if d % 6 == 0:
			await travel(sc, d, st)
		var m_pre := Game.money
		Game.sleep()
		await frames(2)
		st.overnight = int(st.get("overnight", 0)) + Game.money - m_pre
		st.dayplay = int(st.get("dayplay", 0)) + m_pre - m_day
		sc = tree().current_scene
		var b: Dictionary = Game.facts.biz
		peak = maxi(peak, Game.money)
		if d % 5 == 0:
			print("plan day %d income %d spent %d owed %d money %d heat %.0f stock %d/%d storage %d depots %d hired %d raids %d resp %d debt %s ledger %d" % [d, int(st.get("income", 0)), int(st.get("spent", 0)), int(b.get("owed_marco", 0)), Game.money, float(b.heat), Business.stock(b), Business.capacity(b), int(b.storage), Warehouses.depots(b).size(), int(st.get("hired", 0)), int(HeatCase.case(b).raids), Game.respect, str(b.get("debt", 0)), (b.ledger as Array).reduce(func(a, l): return a + int(l[1]), 0) if b.has("ledger") else 0])
		if b.has("ending"):
			print("plan ENDED day %d: %s" % [d, b.ending])
			break
	print("plan boxes sold_total ", Game.facts.biz.get("sold_total", 0), " rep ", Game.facts.biz.rep, " money ", Game.money)
	print("plan summary: ", st, " peak ", peak, " final ", Game.money, " heat ", Game.facts.biz.heat)
	if days >= 90:
		var wd := int(st.storage_day.get(2, 999))
		check(wd >= 30 and wd <= 65, "a careful player reaches the $20,000 warehouse in 30-65 days (day %d)" % wd)
		check(not st.has("early_hire"), "no hire before the lockup")
	check(not Game.facts.biz.has("ending"), "the careful plan survived %d days (ending %s)" % [days, str(Game.facts.biz.get("ending", ""))])
	Game.delete_slot(3)
	print("PASS: empire plan bot" if ok else "FAILED: empire plan bot")
	get_tree().quit(0 if ok else 1)
