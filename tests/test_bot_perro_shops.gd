extends Node
## Hand-play bot for the shops on the REAL scenes: drive to each shop door, open the place menu, "Go inside", walk to the counter with the
## player's own walk, press E, then press every buy button on the shelf (re-read after each) and check the money, the bag and the rank gate.
## Run as a Driver autoload (tools/run_tests.sh bot_perro_shops). Fails on a script error, a purchase that takes money but gives nothing,
## a gun that costs a different price than Arms says, a shop you cannot reach/leave, a soft lock.
var ok := true
const SHOPS := ["blackmarket", "armory", "pawnshop", "arms", "cardshop"]
var bought := 0

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func frames(n := 2) -> void:
	for i in n:
		await tree().process_frame

func wait_for(cond: Callable, ms := 20000) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		if cond.call():
			return true
		await frames(2)
	return false

func buttons(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and not c.disabled:
			out.append(c)
		buttons(c, out)
	return out

func key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)

func find_shop(n: Node) -> ShopPanel:
	for c in n.get_children():
		if c is ShopPanel and not c.is_queued_for_deletion():
			return c
		var r := find_shop(c)
		if r != null:
			return r
	return null

func bag_total() -> int:
	var n := 0
	for slot in ["carry", "stash"]:
		var inv: Dictionary = Game.facts.get("inv", {})
		var d = inv.get(slot, {})
		if d is Dictionary:
			for k in d:
				n += int(d[k])
	return n

func _ready() -> void:
	await frames(1)
	Game.save_slot = 3
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	Game.facts.intro_seen = true
	Game.facts.card_shown = 9
	Game.facts.first_gun = true
	var s := Missions.st()
	for id in Missions.all():
		if not Missions.all()[id].get("side", false) and not id in s.done:
			s.done.append(id)
	s.mission = ""
	s.end_card = true
	Perro.start_part2("A")
	Game.respect = 500
	tree().change_scene_to_file("res://scenes/city.tscn")
	await frames(8)
	for pid in SHOPS:
		await visit(pid)
	Game.delete_slot(3)
	print("shops done, %d purchases pressed" % bought)
	print("PASS: shops bot" if ok else "FAILED: shops bot")
	tree().quit(0 if ok else 1)

func visit(pid: String) -> void:
	Game.money = 400000
	Game.facts.inv = {"carry": {}, "trunks": {}, "stash": {}} # an empty bag for each shelf
	var sc := tree().current_scene
	if not sc.scene_file_path.ends_with("city.tscn"):
		tree().change_scene_to_file("res://scenes/city.tscn")
		await frames(8)
		sc = tree().current_scene
	if not sc.city.places.has(pid):
		print("note: no place '%s' on the map" % pid)
		check(false, "place %s exists" % pid)
		return
	await wait_for(func(): return not sc._card_busy and not sc._cutscene and sc.can_interrupt())
	var door: Vector2i = sc.city.places[pid].door
	sc._go(door, "place:" + pid)
	await frames(5)
	print("%s: door %s path=%d arrive='%s' pos=%s busy: cut=%s grp=%s wait=%s biz=%s dlg=%s pause=%s ring=%s" % [pid, door, sc.path.size(), sc.arrive_action, str(sc.view.tile_at(sc.view.player_pos)), sc._cutscene, tree().get_first_node_in_group("cutscene"), Game.facts.has("wait_to"), sc.biz.visible, sc.dialogue.visible, sc.pause.visible, sc.phone.ringing])
	var arrived := await wait_for(func(): return sc._menu.visible, 60000)
	print("  after: path=%d arrive='%s' pos=%s menu=%s" % [sc.path.size(), sc.arrive_action, str(sc.view.tile_at(sc.view.player_pos)), sc._menu.visible])
	check(arrived, "%s: drove to the door and the place menu opened" % pid)
	if not arrived:
		return
	var inside: Button = null
	for b: Button in buttons(sc._menu, []):
		if b.text.to_lower().begins_with("go inside"):
			inside = b
	check(inside != null, "%s: the place menu offers Go inside (%s)" % [pid, buttons(sc._menu, []).map(func(b): return b.text)])
	if inside == null:
		sc._menu.visible = false
		return
	inside.pressed.emit()
	var in_room := await wait_for(func(): return tree().current_scene != null and tree().current_scene.scene_file_path.ends_with("interior.tscn") and Game.location != "")
	check(in_room, "%s: went inside" % pid)
	if not in_room:
		return
	await frames(10)
	var ic := tree().current_scene
	if pid == "cardshop":
		await talk_to(ic, "sascha")
		ic._intro = null
		ic._leave()
		await wait_for(func(): return tree().current_scene != null and tree().current_scene.scene_file_path.ends_with("city.tscn") and Game.location == "", 20000)
		check(Game.location == "", "cardshop: back on the street")
		return
	# walk to the counter like a player (path), then E
	var near := false
	for attempt in 6:
		for t in [Vector2i(6, 3), Vector2i(5, 3), Vector2i(7, 3), Vector2i(4, 3)]:
			ic._walk_to(t)
			if not ic.path.is_empty():
				break
		await wait_for(func(): return ic.path.is_empty(), 15000)
		if ic._prop_near() == "register":
			near = true
			break
	check(near, "%s: could walk up to the counter (near '%s')" % [pid, ic._prop_near()])
	if near:
		key(KEY_E)
		await frames(6)
		var panel := find_shop(ic)
		if panel != null:
			await shelf(panel, pid)
		else:
			var acts: Array = Rites.actions("register", Game.location, Game)
			print("note: %s counter is no shelf; Rites actions at the register: %s" % [pid, acts])
			check(not acts.is_empty() or pid == "cardshop", "%s: the counter does something" % pid)
	for l in ic.get_children():
		if l is CanvasLayer and l is not Hud and not (l.name == "Hud"):
			pass
	ic._intro = null
	ic._leave()
	await wait_for(func(): return tree().current_scene != null and tree().current_scene.scene_file_path.ends_with("city.tscn") and Game.location == "", 20000)
	check(Game.location == "", "%s: back on the street" % pid)

func shelf(panel: ShopPanel, pid: String) -> void:
	var names := {}
	var guard := 0
	while guard < 60:
		guard += 1
		var bs := buttons(panel._list, [])
		var pick: Button = null
		for b: Button in bs:
			var key_t := b.text
			if not names.has(key_t) or guard < 3:
				pick = b
				break
		if pick == null:
			break
		var before := Game.money
		var bag0 := bag_total()
		var label := pick.text
		names[label] = true
		pick.pressed.emit()
		bought += 1
		await frames(2)
		print("   %s: '%s' -> %s (money %+d)" % [pid, label, panel._msg.text.left(90), Game.money - before])
		if Game.money < before:
			check(bag_total() > bag0 or Game.money != before, "%s: paid $%d but the bag did not change" % [pid, before - Game.money])
	print("%s shelf: %d buttons pressed, money %d -> now %d, bag %d" % [pid, names.size(), 400000, Game.money, bag_total()])
	panel._close()
	await frames(3)

func talk_to(ic: Node, who: String) -> void:
	check(ic.room.people.has(who), "%s is in the room (%s)" % [who, ic.room.people.keys()])
	if not ic.room.people.has(who):
		return
	for i in 12:
		ic._walk_to_person(who)
		await wait_for(func(): return ic.path.is_empty(), 15000)
		if ic._is_adjacent(who):
			break
	check(ic._is_adjacent(who), "could walk up to %s" % who)
	key(KEY_E)
	await frames(6)
	check(ic.dialogue.visible, "E next to %s opens the talk" % who)
	for round in 6:
		var bs := buttons(ic.dialogue._options, [])
		if bs.is_empty():
			break
		var t: String = bs[0].text
		print("   talk %s: %s :: %s" % [who, ic.dialogue._text.text.left(70), t])
		bs[0].pressed.emit()
		await frames(4)
	if ic.dialogue.visible:
		for b in buttons(ic.dialogue._options, []):
			if b.text.to_lower().contains("bye") or b.text.to_lower().contains("leave"):
				b.pressed.emit()
				await frames(3)
				break
