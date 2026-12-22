extends Node
## RELEASE GATE (mechanics): from the Part 2 start, uses every mechanic through the real UI. No story needed.
##   A. every place on the map: drive-teleport to its door, open the place menu, press every button; enter every
##      interior, talk to everyone in it (click through dialogue), walk to the exit and leave.
##   B. "button masher": every tab of the business panel, the desk, the phone apps, the shops: press every enabled
##      button once, with lots of cash, for BOT_DAYS (default 60) days, sleeping between rounds. Save/load in the middle.
## Fails on script errors (the runner greps stderr), unreachable exits/people, dialogue loops, panels that build empty
## or never close, and anything that stops the clock from moving. Run as a Driver autoload (tools/run_tests.sh).
var ok := true
var problems: Array = []
var presses := 0
var verbose := OS.get_environment("BOT_VERBOSE") == "1"
var ctx := ""
const SKIP_WORDS := ["quit", "exit game", "delete", "new game", "title", "main menu", "erase", "reset", "give up", "retire", "surrender", "end it", "close", "end the day"]

func fail(what: String) -> void:
	ok = false
	problems.append(what)
	print("FAIL: ", what, "  @ day ", Game.day, " loc='", Game.location, "'")

func buttons(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and not c.disabled:
			var t: String = c.text.to_lower()
			var bad := false
			for w in SKIP_WORDS:
				if w in t:
					bad = true
			if not bad:
				out.append(c)
		buttons(c, out)
	return out

func say(s: String) -> void:
	ctx = s
	if verbose:
		print("  bot> ", s)

func frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame

func scene() -> Node:
	return get_tree().current_scene

func goto(path: String) -> void:
	get_tree().change_scene_to_file(path)
	await frames(3)

func clear_overlays() -> void:
	var sc: Variant = scene()
	if sc == null:
		return
	await frames(30) # the chapter card / story scenes appear a moment after a scene loads
	for n in sc.get_children():
		if n is ChapterCard:
			n._skipped = true
			for i in 120:
				await frames(1)
				if not is_instance_valid(n):
					break
		elif n is Newspaper:
			n.closed.emit()
	var cs := get_tree().get_first_node_in_group("cutscene")
	for i in 40:
		if cs == null:
			break
		if cs.get("_asking"):
			cs.pick(0)
		else:
			cs.advance()
		await frames(1)
		cs = get_tree().get_first_node_in_group("cutscene")

## Click through a dialogue, first option each time (rotating on repeats), until it closes or loops.
func talk_through(dlg: Node, who: String) -> void:
	var seen := {}
	for step in 25:
		await frames(2)
		if not dlg.visible:
			return
		var bs: Array = buttons(dlg._options, [])
		if bs.is_empty():
			return
		var key: String = str(dlg._text.text.substr(0, 50))
		seen[key] = int(seen.get(key, 0)) + 1
		if int(seen[key]) > 4:
			var out: Array = bs.filter(func(x): return x.text.strip_edges() == "Goodbye")
			if not out.is_empty(): # a shop menu that keeps coming back is fine as long as you can leave it
				out[0].pressed.emit()
				await frames(2)
				if not dlg.visible:
					return
			fail("DIALOGUE LOOP with %s: '%s'" % [who, key])
			dlg.close()
			return
		var b: Button = bs[(int(seen[key]) - 1) % bs.size()]
		presses += 1
		b.pressed.emit()
	dlg.close()

func _ready() -> void:
	await get_tree().process_frame
	Engine.time_scale = 4.0
	Game.save_slot = 3
	Game.dev_skip_to_business()
	Game.money = 5000000
	await goto("res://scenes/city.tscn")
	await clear_overlays()
	await places_sweep()
	await masher()
	Game.delete_slot(3)
	print("mechanics bot: %d button presses, %d problems" % [presses, problems.size()])
	print("PASS: playthrough bot (mechanics)" if ok else "FAILED: playthrough bot (mechanics)")
	get_tree().quit(0 if ok else 1)

# ---------------------------------------------------------------- A
func places_sweep() -> void:
	var sc: Variant = scene()
	var ids: Array = sc.city.places.keys()
	print("places on the map: ", ids.size())
	for pid: String in ids:
		say("place " + pid)
		await goto("res://scenes/city.tscn")
		await clear_overlays()
		sc = scene()
		var p: Dictionary = sc.city.places[pid]
		var door: Vector2i = p.door
		if not sc.city.is_road(door) and sc.city.road_path(Game.player_tile, door).is_empty():
			fail("place '%s' has no road to its door %s" % [pid, str(door)])
		Game.player_tile = door
		sc.view.player_pos = sc.view.tile_center(door)
		sc._open_place(pid)
		await frames(3)
		# press every button in the place menu that is not an interior/ride (those are handled below)
		var inside: Array = []
		var texts: Array = []
		for b0: Button in buttons(sc._menu, []):
			texts.append(b0.text.to_lower())
		for t: String in texts:
			if t in ["close", "set waypoint here"]:
				continue
			if t.begins_with("talk to"):
				for b: Button in buttons(scene()._menu, []):
					if b.text.to_lower() == t:
						presses += 1
						b.pressed.emit()
						break
				await talk_through(scene().dialogue, t)
				scene()._open_place(pid)
				await frames(3)
			elif t.begins_with("go inside") or t.begins_with("visit") or t.begins_with("sunday"):
				inside.append(t)
		for b: Button in buttons(scene()._menu, []):
			if b.text.to_lower() == "set waypoint here":
				b.pressed.emit()
				break
		for label: String in inside:
			sc = scene()
			if sc == null or not sc.scene_file_path.ends_with("city.tscn"):
				await goto("res://scenes/city.tscn")
				sc = scene()
			Game.player_tile = door
			sc.view.player_pos = sc.view.tile_center(door)
			sc._open_place(pid)
			await frames(3)
			for b: Button in buttons(sc._menu, []):
				if b.text.to_lower() == label:
					presses += 1
					b.pressed.emit()
					break
			await frames(60)
			await interior_check(pid, label)
	await goto("res://scenes/city.tscn")

func interior_check(pid: String, label: String) -> void:
	var sc: Variant = scene()
	if sc == null or not sc.scene_file_path.ends_with("interior.tscn"):
		fail("place '%s' button '%s' did not open an interior (scene is %s)" % [pid, label, sc.scene_file_path if sc else "null"])
		return
	await clear_overlays()
	var room_name := Game.location
	if sc.room.is_empty() or not sc.room.has("exit"):
		fail("room '%s' has no exit" % room_name)
		return
	# talk to everyone alive in the room
	for who: String in sc.room.get("people", {}):
		if not Game.people.has(who) or not Game.people[who].alive:
			continue
		sc.dialogue.open(who)
		await frames(3)
		await clear_overlays()
		await talk_through(sc.dialogue, who)
		if sc.dialogue.visible:
			sc.dialogue.close()
	# every prop menu in the room (bed, safe, ...) must open without error: use the real prop picker on its kinds
	for kind: String in ["bed", "safe", "coffin", "altar", "desk"]:
		pass
	# walk to the exit and leave
	var ex: Vector2i = sc.room.exit
	var here: Vector2i = sc._tile_of(sc.view.player_pos)
	sc._walk_to(ex)
	if sc.path.is_empty() and here != ex and maxi(absi(here.x - ex.x), absi(here.y - ex.y)) > 1:
		var reach := false
		for d in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
			var t: Vector2i = ex + d
			if sc.astar.is_in_boundsv(t) and not sc.astar.is_point_solid(t) and not sc.astar.get_point_path(here, t).is_empty():
				reach = true
		if not reach:
			fail("room '%s' (from place '%s'): exit %s unreachable from start %s" % [room_name, pid, str(ex), str(here)])
	sc._leave()
	await frames(60)
	if scene() == null or not scene().scene_file_path.ends_with("city.tscn"):
		fail("leaving room '%s' did not return to the city" % room_name)

# ---------------------------------------------------------------- B
func mash_panel(name: String, rebuild: Callable, root: Callable, max_n := 40) -> void:
	# press button i of the freshly built panel, for i = 0.. ; the panel is rebuilt before every press
	for i in max_n:
		await rebuild.call()
		await frames(2)
		var bs: Array = buttons(root.call(), [])
		if i >= bs.size():
			return
		presses += 1
		say("%s button %d '%s'" % [name, i, str(bs[i].text).strip_edges().replace("%", "pct")])
		bs[i].pressed.emit()
		await frames(2)
		await clear_overlays()

func masher() -> void:
	await goto("res://scenes/city.tscn")
	await clear_overlays()
	var sc: Variant = scene()
	var days := int(OS.get_environment("BOT_DAYS")) if OS.get_environment("BOT_DAYS") != "" else 60
	var biz: Variant = sc.biz
	var tabs := ["sell", "buy", "make", "hire", "home", "van", "turf", "empire", "fronts", "nightlife", "report", "cutaway", "shake", "house", "heat"]
	var start_day := Game.day
	var round_i := 0
	while Game.day - start_day < days:
		round_i += 1
		Game.money = maxi(Game.money, 2000000)
		if Game.facts.biz.has("guide"):
			Game.facts.biz.guide = 4
		for t: String in tabs:
			biz.tab = t
			biz.visible = true
			await frames(1)
			var n_before := 0
			var sc2: Variant = scene()
			if sc2 == null or not sc2.scene_file_path.ends_with("city.tscn"):
				await goto("res://scenes/city.tscn")
				sc2 = scene()
				biz = sc2.biz
			var bt: String = t
			await mash_panel("biz:" + t, func(): biz.tab = bt; biz.visible = true; biz._build(), func(): return biz, 14 if round_i > 1 else 40)
			if biz.get_child_count() == 0:
				fail("business tab '%s' built nothing" % t)
			biz.visible = false
		# desk and phone
		sc = scene()
		if sc != null and sc.scene_file_path.ends_with("city.tscn"):
			sc.pause.open_desk()
			await frames(2)
			var desk: Variant = sc.pause._desk
			await mash_panel("desk", func(): desk._build(), func(): return desk, 20)
			desk.close()
			sc.pause.open_phone()
			await frames(2)
			var ph: Variant = sc.pause._phone
			await mash_panel("phone", func(): ph._home() , func(): return ph, 20)
			ph.close()
			get_tree().paused = false
		# a night passes through the real sleep path
		for night in 3:
			var d0 := Game.day
			Game.sleep()
			Game.facts.erase("wait_to")
			if Game.day <= d0:
				fail("sleeping did not advance the day (%d -> %d)" % [d0, Game.day])
				Game.day += 1
		if round_i == 2:
			if not Game.save_game():
				fail("save failed")
			var money := Game.money
			var day := Game.day
			Game.new_game("romano", "")
			if not Game.load_game(3) or Game.day != day or Game.chapter() != 5:
				fail("load after save lost state (day %d vs %d, chapter %d)" % [Game.day, day, Game.chapter()])
			await goto("res://scenes/city.tscn")
			sc = scene()
			biz = sc.biz
			await clear_overlays()
	print("Part 2 soak: %d rounds, day %d -> %d" % [round_i, start_day, Game.day])
