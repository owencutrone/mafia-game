extends Node
## Hand-play bot for ONE Santo Perro side mission on the REAL scenes (city, interiors, talk menus, cutscenes, cards,
## mini-games). It only uses what a player has: drive to a place, press the place menu buttons, talk, pick choices.
## It never calls Missions.start / advance. Run: SIDE=s01 [PICK=0] [BOT_VERBOSE=1] tools/run_tests.sh bot_perro_side
## Fails on: a script error (the runner greps stderr), no progress for 60s of play, an objective pointing nowhere, a giver you cannot find or ask.
var verbose := OS.get_environment("BOT_VERBOSE") == "1"
var sid := ""
var queue: Array = []
var pick := int(OS.get_environment("PICK")) if OS.get_environment("PICK") != "" else 0
var t_real := 0.0
var last_progress := 0.0
var last_sig := ""
var log_lines: Array = []
var talk_stuck := {}
var done := false

func note(s: String) -> void:
	log_lines.append(s)
	if log_lines.size() > 40:
		log_lines.pop_front()
	if verbose:
		print("  bot: ", s)

func die(why: String) -> void:
	print("FAIL: ", why, "  @ ", where())
	for l in log_lines:
		print("   ", l)
	print("FAILED: side bot ", sid)
	get_tree().quit(1)

func where() -> String:
	var sc := get_tree().current_scene
	return "scene=%s side=%s mission=%s step=%s loc='%s' job=%s/%s" % [sc.name if sc else "none", sid, Missions.st().mission, str(Missions.st().step), Game.location, Game.job.get("place", ""), Game.job.get("person", "")]

func _ready() -> void:
	Engine.time_scale = float(OS.get_environment("BOT_SPEED")) if OS.get_environment("BOT_SPEED") != "" else 6.0
	await get_tree().process_frame
	queue = [OS.get_environment("SIDE") if OS.get_environment("SIDE") != "" else "s01"] # one side mission per run (a second new_game in the same scene keeps stale cards): tools/play_sides.sh runs all
	await next_side()

func next_side() -> void:
	set_process(false)
	if queue.is_empty():
		print("PASS: side bot (pick %d)" % pick)
		get_tree().quit(0)
		return
	sid = queue.pop_front()
	t_real = 0.0
	last_progress = 0.0
	last_sig = ""
	talk_stuck = {}
	done = false
	Game.save_slot = 3
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	Game.facts.intro_seen = true
	# the story so far: what the side mission waits for is done (the other writers' files, so we cannot play them here)
	for a: String in Missions.all()[sid].get("after", []):
		if not a in Missions.st().done:
			Missions.st().done.append(a)
	Missions.ensure()
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	for i in 4:
		await get_tree().process_frame
	set_process(true)

func buttons(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and not c.disabled:
			out.append(c)
		buttons(c, out)
	return out

func press(b: Button, why: String) -> void:
	note("press '%s' (%s)" % [b.text.strip_edges(), why])
	b.pressed.emit()

func _process(delta: float) -> void:
	if done or get_tree().current_scene == null:
		return
	t_real += delta / maxf(Engine.time_scale, 1.0)
	var sig := "%s|%s|%s|%s|%d" % [get_tree().current_scene.name, Missions.st().mission, str(Missions.st().step), Game.location, Missions.st().done.size()]
	if sig != last_sig:
		last_sig = sig
		last_progress = t_real
	if t_real - last_progress > 60.0:
		die("SOFT LOCK: no progress for 60s of play")
		return
	if sid in Missions.st().done:
		done = true
		print("PASS: side bot ", sid, " in ", int(t_real), "s; flags=", Missions.st().get("flags", {}))
		Game.delete_slot(3)
		next_side()
		return
	tick()

func tick() -> void:
	var sc := get_tree().current_scene
	var cs := get_tree().get_first_node_in_group("cutscene")
	if cs != null:
		if cs.get("_asking"):
			cs.pick(clampi(pick, 0, 3))
		else:
			cs.advance()
		return
	var mg := find_mini(sc)
	if mg != null:
		mini_tick(mg)
		return
	var rg := find_range(sc)
	if rg != null:
		range_tick(rg)
		return
	for n in sc.get_children():
		if n is ChapterCard:
			n._skipped = true
			return
		if n is CanvasLayer and n.layer >= 40:
			var bs := buttons(n, [])
			if not bs.is_empty():
				press(bs[mini(pick, bs.size() - 1)], "card")
			return
	if sc.scene_file_path.ends_with("city.tscn"):
		city_tick(sc)
	elif sc.scene_file_path.ends_with("interior.tscn"):
		interior_tick(sc)
	elif sc.scene_file_path.ends_with("title.tscn"):
		die("bounced to the title screen")

func dialogue_tick(dlg: Node) -> bool:
	if not dlg.visible:
		return false
	var who: String = dlg.person
	var bs := buttons(dlg._options, [])
	if bs.is_empty():
		return true
	var key: String = who + "|" + dlg._text.text.substr(0, 40)
	talk_stuck[key] = talk_stuck.get(key, 0) + 1
	var n: int = talk_stuck[key]
	if n > 12:
		die("DIALOGUE LOOP with %s: '%s'" % [who, dlg._text.text.substr(0, 80)])
		return true
	var want: Button = null
	if Missions.st().mission != sid: # not started: ask for the job
		for b: Button in bs:
			if b.text == str(Missions.all()[sid].get("ask", "")):
				want = b
		if want == null and n > 3:
			die("%s offers no '%s' in talk. Options: %s" % [who, Missions.all()[sid].get("ask", ""), bs.map(func(b): return b.text)])
			return true
	if want == null:
		want = bs[0]
	press(want, "talk " + who)
	return true

## Where to go: the mission's objective, or the giver before the mission has started.
func target() -> Array:
	if Missions.st().mission == sid:
		return [str(Game.job.get("place", "")), str(Game.job.get("person", ""))]
	var g := str(Missions.all()[sid].get("giver", ""))
	var c := Waypoint.shared_city()
	for pid in c.places:
		if g in c.places[pid].people:
			return [pid, g]
	return ["", g]

func city_tick(sc: Node) -> void:
	if sc._cutscene or sc._card_busy:
		return
	if dialogue_tick(sc.dialogue):
		return
	if sc.phone.ringing:
		var cb := buttons(sc.phone._call, [])
		if not cb.is_empty():
			press(cb[0], "answer phone")
		return
	if sc.phone._text.visible:
		var tb := buttons(sc.phone._text, [])
		if not tb.is_empty():
			press(tb[0], "reply to text")
		return
	if sc.biz.visible or sc.pause.visible or Game.facts.has("wait_to"):
		return
	if not sc.path.is_empty() or sc.arrive_action != "":
		return
	if not sc.can_interrupt():
		return
	var t := target()
	var pid: String = t[0]
	var who: String = t[1]
	if sc._menu.visible:
		var bs := buttons(sc._menu, [])
		var chosen: Button = null
		for b: Button in bs:
			var tl := b.text.to_lower()
			if who != "" and Game.PEOPLE.has(who) and tl == ("Talk to %s" % Game.PEOPLE[who].name).to_lower():
				chosen = b
		if chosen == null:
			for b: Button in bs:
				if b.text.to_lower() == "go inside":
					chosen = b
		if chosen == null:
			for b: Button in bs:
				if b.text.to_lower() == "close":
					chosen = b
		if chosen != null:
			press(chosen, "place menu")
		return
	if pid == "":
		if Missions.st().mission == sid and Missions.step().get("do", "") != "go":
			return # a step the driver is about to play (scene, choice, action)
		die("NO TARGET PLACE for %s (person '%s')" % [sid, who])
		return
	if not sc.city.places.has(pid):
		die("OBJECTIVE POINTS NOWHERE: '%s'" % pid)
		return
	var p: Dictionary = sc.city.places[pid]
	if Vector2i(sc.view.tile_at(sc.view.player_pos)) == p.door:
		sc._open_place(pid)
		return
	note("drive to " + pid)
	sc._go(p.door, "place:" + pid)
	if sc.path.is_empty() and sc.arrive_action == "" and not sc._menu.visible:
		if Vector2i(sc.view.tile_at(sc.view.player_pos)) != p.door:
			die("NO ROAD to '%s'" % pid)

func interior_tick(sc: Node) -> void:
	if dialogue_tick(sc.dialogue):
		return
	if sc._busy() or sc._leaving:
		return
	var t := target()
	var who: String = t[1]
	if not sc.path.is_empty():
		return
	if who != "" and sc.room.people.has(who) and Game.people.get(who, {}).get("alive", false):
		sc._walk_to_person(who)
		if sc.path.is_empty() and not sc._is_adjacent(who):
			talk_stuck["unreach"] = talk_stuck.get("unreach", 0) + 1
			if talk_stuck["unreach"] > 40:
				die("PERSON UNREACHABLE: can't walk to %s in %s" % [who, Game.location])
		return
	var ex: Vector2i = sc.room.exit
	var here: Vector2i = sc._tile_of(sc.view.player_pos)
	if maxi(absi(here.x - ex.x), absi(here.y - ex.y)) <= 1 or here == ex:
		sc._leave()
		return
	sc._walk_to(ex)

# ---------- mini-games: real key events, like a player ----------
func find_mini(n: Node) -> MiniGame:
	for c in n.get_children():
		if c is MiniGame and c.is_visible_in_tree():
			return c
		var r := find_mini(c)
		if r != null:
			return r
	return null

func key(code: int, down := true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

func tap(code: int) -> void:
	key(code, true)
	key(code, false)

func mini_tick(g: MiniGame) -> void:
	note_once("mini %s state=%s" % [g.get_class() + ":" + str(g.get_script().resource_path.get_file()), g.state])
	match g.state:
		"intro", "over":
			talk_stuck["mini_wait"] = 0
			tap(KEY_SPACE)
		"play":
			if g is CountGame:
				if not g.bills.is_empty():
					tap(KEY_1 + int(g.bills[0].d))
			elif g is BalanceGame:
				key(KEY_SPACE, g.pos < g.zone)
			else:
				tap(KEY_SPACE)

var _last_note := ""
func note_once(s: String) -> void:
	if s != _last_note:
		_last_note = s
		note(s)

func find_range(n: Node) -> Node:
	for c in n.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("range_game.gd") and not c.is_queued_for_deletion():
			return c
		var r := find_range(c)
		if r != null:
			return r
	return null

func range_tick(g: Node) -> void:
	note_once("range game up")
	var e := InputEventKey.new()
	e.keycode = KEY_W
	e.physical_keycode = KEY_W
	e.pressed = true
	Input.parse_input_event(e)   # walk up to the line, as the tip says
	if g.jammed or g.ammo <= 0:
		tap(KEY_R) # the lane says: Press R to rack it
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.position = Vector2(800, 520)
	m.global_position = m.position
	m.pressed = true
	Input.parse_input_event(m.duplicate())
	m.pressed = false
	Input.parse_input_event(m.duplicate())
	note_once("range shots=%d hits=%d armed=%s ammo=%d done=%s pos=%s" % [g.shots, g.hits, g.armed, g.ammo, g.done, g.pos])
