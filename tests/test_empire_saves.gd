extends Node
## Business Empire saves: warehouses, casino, money feel, map tile survive; autosave; continue; new game over a bankrupt run;
## old saves migrate; damaged and newer saves are refused safely.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func wipe() -> void:
	for n in range(1, Game.SLOTS + 1):
		Game.delete_slot(n)
		var p := ProjectSettings.globalize_path(Game.slot_path(n))
		for ext in [".bak", ".tmp"]:
			if FileAccess.file_exists(p + ext):
				DirAccess.remove_absolute(p + ext)

func state() -> String:
	return var_to_str(JSON.parse_string(JSON.stringify([Game.facts, Game.money, Game.day, Game.respect, Game.ledger, Game.people, Game.reps, [Game.player_tile.x, Game.player_tile.y], Game.vehicle, Game.owns_gang, Game.campaign, Game.memories, Game.text_log])))

func write_raw(slot: int, text: String) -> void:
	var f := FileAccess.open(Game.slot_path(slot), FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _ready() -> void:
	await get_tree().process_frame
	wipe()
	# 1. rich Part 2 state round-trips exactly
	Game.dev_skip_to_business()
	for i in 10:
		Game.sleep()
	var b: Dictionary = Game.facts.biz
	Warehouses.depots(b).append({"hands": 5, "foremen": 1, "manager": true, "shift": "double"})
	Warehouses.st(b).morale = 61.5
	CasinoOwn.own(Game).on = 1
	CasinoOwn.own(Game).lvl = 2
	CasinoOwn.own(Game).rep = 41.5
	MoneyFeel.st(Game).best = 98765
	MoneyFeel.st(Game).done["first_grand"] = true
	Game.player_tile += Vector2i(7, -3)
	Game.save_slot = 1
	var before := state()
	check(Game.save_game(), "save")
	Game.money += 999
	Game.facts.biz.wh.depots.clear()
	check(Game.load_game(), "load")
	var after := state()
	if after != before:
		var la := before.split("\n")
		var lb := after.split("\n")
		var shown := 0
		for i in mini(la.size(), lb.size()):
			if la[i] != lb[i] and shown < 12:
				shown += 1
				print("DIFF line ", i, ": ", la[i], " -> ", lb[i])
	check(state() == before, "state differs after load (types or values)")
	check(Warehouses.depots(Game.facts.biz).size() == 1 and Warehouses.depots(Game.facts.biz)[0].shift == "double", "depot kept")
	check(CasinoOwn.owned(Game) and int(CasinoOwn.own(Game).lvl) == 2, "casino kept")
	check(int(MoneyFeel.st(Game).best) == 98765, "money feel kept")
	for i in 14:
		Game.sleep()
	check(Game.save_game() and Game.load_game(), "still saves after playing on")
	# 2. autosave writes the active slot, and not twice inside a minute
	var m1 := FileAccess.get_modified_time(Game.slot_path(1))
	Game._last_autosave = -999.0
	Game.money += 5
	Game.autosave()
	var after_a := FileAccess.get_file_as_string(Game.slot_path(1))
	Game.money += 5
	Game.autosave()
	check(FileAccess.get_file_as_string(Game.slot_path(1)) == after_a, "autosave twice within a minute")
	check(int(JSON.parse_string(after_a).money) == Game.money - 5, "autosave saved the money")
	check(FileAccess.file_exists(Game.slot_path(1) + ".bak"), "backup kept")
	# 3. bankrupt run: ending saved, then New game takes a free slot and leaves it alone
	Perro.start_empire()
	Game.save_slot = 2
	Game.money = 10
	Game.facts.biz.p2.broke = 2
	Game.money = 0 # the week's check is what ends the run: call it straight, no random daily income in the way
	PerroBiz.week(Game.facts.biz, Game, RandomNumberGenerator.new())
	check(Game.facts.biz.get("ending", "") == "bankrupt", "bankrupt ending reached (money %d)" % Game.money)
	Game.save_game()
	var bank_state := state()
	Game.load_game(2)
	check(state() == bank_state, "bankrupt run reloads unchanged")
	check(Game.facts.biz.get("ending", "") == "bankrupt", "ending survives load")
	var fs := Game.free_slot()
	check(fs != 2 and fs != 1 or Game.SLOTS < 3, "new game picks a free slot, not the bankrupt run or slot 1")
	Game.save_slot = fs
	Perro.start_empire()
	var nb: Dictionary = Game.facts.biz
	check(not nb.has("ending") and not nb.has("wh") and int(nb.get("p2", {}).get("broke", 0)) == 0, "new game over bankrupt starts clean")
	check(Game.money == 300 and Game.day == 1, "fresh money and day (%d, %d)" % [Game.money, Game.day])
	Game.save_game()
	check(Game.load_game(2) and Game.facts.biz.get("ending", "") == "bankrupt", "old bankrupt slot untouched by the new game")
	check(Game.load_game(fs) and not Game.facts.biz.has("ending"), "new slot loads clean")
	check(Game.latest_slot() > 0 and Game.has_save(), "continue has a slot")
	# 4. migration: version-1 save without ledger, old small map
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Game.slot_path(1)))
	d.erase("ledger"); d.erase("version"); d.map = 1; d.tile = [10, 14]
	write_raw(3, JSON.stringify(d))
	check(Game.load_game(3), "v1 save loads")
	check(Game.ledger is Array and Game.player_tile == City.from_old(Vector2i(10, 14)), "v1 migrated (ledger, map tile)")
	check(Game.save_game() and int(JSON.parse_string(FileAccess.get_file_as_string(Game.slot_path(3))).version) == Game.SAVE_VERSION, "resaved at current version")
	# save that lacks later fields (no warehouses/casino/juice) still plays
	d = JSON.parse_string(FileAccess.get_file_as_string(Game.slot_path(1)))
	d.facts.biz.erase("wh"); d.facts.erase("juice")
	write_raw(3, JSON.stringify(d))
	check(Game.load_game(3), "old business save loads")
	check(Warehouses.depots(Game.facts.biz).is_empty() and CasinoOwn.owned(Game) == false, "missing sections default")
	for i in 8:
		Game.sleep()
	check(Game.save_game(), "plays and saves after migration")
	# 5. damaged / newer saves
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.slot_path(3) + ".bak"))
	write_raw(3, "{ not json")
	check(not Game.load_game(3), "damaged save with no backup is refused")
	check(Game.slot_info(3) == "Damaged save", "damaged slot says so")
	d = JSON.parse_string(FileAccess.get_file_as_string(Game.slot_path(1)))
	d.version = Game.SAVE_VERSION + 5
	write_raw(3, JSON.stringify(d))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.slot_path(3) + ".bak"))
	check(not Game.load_game(3), "newer save refused")
	write_raw(1, "garbage")
	check(Game.load_game(1), "damaged main falls back to .bak")
	# 6. real title screen: Continue and Load buttons
	wipe()
	Game.new_game("jackson", "", false, "perro")
	Game.save_slot = 1
	Game.money = 4321
	Game.save_game()
	var title: Node = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	await get_tree().process_frame
	await get_tree().process_frame
	print("TITLE buttons: ", _texts(title))
	var cont: Button = _find(title, "Continue")
	check(cont != null and not cont.disabled, "title Continue enabled with a save")
	Game.money = 1
	if cont != null:
		cont.pressed.emit()
	check(Game.money == 4321, "Continue loaded the saved game (money %d)" % Game.money)
	wipe()
	print("PASS empire saves" if fails == 0 else "FAILED empire saves: %d" % fails)
	get_tree().quit()

func _find(n: Node, text: String) -> Button:
	for c in n.get_children():
		if c is Button and c.text.to_lower() == text.to_lower():
			return c
		var r := _find(c, text)
		if r != null:
			return r
	return null

func _texts(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is Button:
			out.append(c.text)
		out.append_array(_texts(c))
	return out
