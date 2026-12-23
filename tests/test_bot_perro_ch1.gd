extends Node
## Hand-play bot for Santo Perro Chapter 1 (m01-m06) start to finish, one path (STYLE=force|finesse|heart). Run via tools/play_ch1.sh.
## (Derived from the side-mission bot.) Hand-play bot for ONE Santo Perro side mission on the REAL scenes (city, interiors, talk menus, cutscenes, cards,
## mini-games). It only uses what a player has: drive to a place, press the place menu buttons, talk, pick choices.
## It never calls Missions.start / advance. Run: SIDE=s01 [PICK=0] [BOT_VERBOSE=1] tools/run_tests.sh bot_perro_side
## Fails on: a script error (the runner greps stderr), no progress for 60s of play, an objective pointing nowhere, a giver you cannot find or ask.
var verbose := OS.get_environment("BOT_VERBOSE") == "1"
var sid := ""
var style := OS.get_environment("STYLE") if OS.get_environment("STYLE") != "" else "force"
var last_main := OS.get_environment("LAST") if OS.get_environment("LAST") != "" else "m06"
var queue: Array = []
var pick := int(OS.get_environment("PICK")) if OS.get_environment("PICK") != "" else 0
var t_real := 0.0
var last_progress := 0.0
var last_sig := ""
var log_lines: Array = []
var talk_stuck := {}
var done := false
var _dbg := 0.0
var w_down := false
var lose_first := OS.get_environment("BOT_LOSE_FIRST") == "1"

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
	print("FAILED: ch1 bot ", style)
	get_tree().quit(1)

func where() -> String:
	var sc := get_tree().current_scene
	return "scene=%s side=%s mission=%s step=%s loc='%s' job=%s/%s" % [sc.name if sc else "none", sid, Missions.st().mission, str(Missions.st().step), Game.location, Game.job.get("place", ""), Game.job.get("person", "")]

func _ready() -> void:
	Engine.time_scale = float(OS.get_environment("BOT_SPEED")) if OS.get_environment("BOT_SPEED") != "" else 6.0
	await get_tree().process_frame
	queue = ["m01"] # one side mission per run (a second new_game in the same scene keeps stale cards): tools/play_sides.sh runs all
	await next_side()

func next_side() -> void:
	set_process(false)
	if queue.is_empty():
		print("PASS: ch1 bot (%s)" % style)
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
	if done or get_tree().current_scene == null or not get_tree().current_scene.is_inside_tree():
		return
	t_real += delta / maxf(Engine.time_scale, 1.0)
	var sig := "%s|%s|%s|%s|%d|%s" % [get_tree().current_scene.name, Missions.st().mission, str(Missions.st().step), Game.location, Missions.st().done.size(), str(Game.facts.get("chapter",0))]
	if sig != last_sig:
		last_sig = sig
		note('step %s/%s %s' % [Missions.st().mission, str(Missions.st().step), Missions.step().get('do','')])
		last_progress = t_real
	if t_real - last_progress > 90.0:
		die("SOFT LOCK: no progress for 60s of play")
		return
	if last_main in Missions.st().done:
		done = true
		print("PASS: ch1 bot ", style, " in ", int(t_real), "s; flags=", Missions.st().get("flags", {}))
		Game.delete_slot(3)
		next_side()
		return
	_dbg += delta
	if verbose and _dbg > 10.0:
		_dbg = 0.0
		var sc0 := get_tree().current_scene
		print('  state: ', where(), ' step=', Missions.step().get('do',''), ' cs=', get_tree().get_first_node_in_group('cutscene'), ' city_busy=', (sc0._busy() if sc0.has_method('_busy') else 'n/a'), ' path=', (sc0.path.size() if 'path' in sc0 else -1), ' menu=', (sc0._menu.visible if '_menu' in sc0 else 'n/a'))
	tick()

func tick() -> void:
	var sc := get_tree().current_scene
	note_once('scene ' + sc.name + ' ' + sc.scene_file_path.get_file())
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
	if w_down:
		w_down = false
		key(KEY_W, false) # let go of the key after the lane
	for n in sc.get_children():
		if n is ChapterCard:
			n._skipped = true
			return
		if n is CanvasLayer and n.layer >= 40:
			var bs := buttons(n, [])
			if not bs.is_empty():
				var want := -1
				var opts := Missions.options()
				for i in opts.size():
					if str(opts[i].get("style", "")) == style:
						want = i
				if want < 0:
					for i in opts.size():
						if opts[i].has("proof") or str(opts[i].get("style", "")) == "proof":
							want = i
				if want < 0:
					want = 0
				var chosen: Button = bs[mini(want, bs.size() - 1)]
				for b2: Button in bs:
					if b2.text.begins_with("%d " % (want + 1)):
						chosen = b2
				press(chosen, "card/choice %s" % style)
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
	if want == null:
		want = bs[0]
	press(want, "talk " + who)
	return true

## Where to go: the mission's objective, or the giver before the mission has started.
func target() -> Array:
	return [str(Game.job.get("place", "")), str(Game.job.get("person", ""))]

## BOT_QUIT=1: at calm moments, quit to the title and press Continue (save, load the latest slot, reopen the scene) and
## check the mission, step, flags and place came back exactly. At most once per step.
var quit_done := {}
func maybe_quit(sc: Node) -> bool:
	if OS.get_environment("BOT_QUIT") != "1" or Missions.st().mission == "":
		return false
	var k := "%s/%s" % [Missions.st().mission, str(Missions.st().step)]
	if quit_done.has(k):
		return false
	quit_done[k] = true
	Game.save_game()
	var before := [Missions.st().mission, int(Missions.st().step), JSON.stringify(Missions.st().flags, "", true), Game.location, Game.day]
	note("QUIT + CONTINUE at " + k)
	if not Game.load_game(Game.latest_slot()):
		die("Continue could not load the save at " + k)
		return true
	var after := [Missions.st().mission, int(Missions.st().step), JSON.stringify(Missions.st().flags, "", true), Game.location, Game.day]
	if before != after:
		die("CONTINUE CHANGED THE GAME at %s: %s -> %s" % [k, str(before), str(after)])
		return true
	get_tree().change_scene_to_file("res://scenes/interior.tscn" if Game.location != "" else "res://scenes/city.tscn")
	return true


func city_tick(sc: Node) -> void:
	if sc._cutscene or sc._card_busy:
		return
	if sc.can_interrupt() and not sc.dialogue.visible and not sc.phone.ringing and sc.path.is_empty() and maybe_quit(sc):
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
		if Missions.step().get("do", "") != "go":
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
	var stp := Missions.step()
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
			if lose_first and int(Missions.st().fails) == 0 and Missions.step().get("on_fail", Missions.mission().get("on_fail", "")) == "retry_step":
				note_once("mini: playing badly on purpose (lose once)")
			elif g is CountGame:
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
	w_down = true
	Input.parse_input_event(e)   # walk up to the line, as the tip says
	if g.jammed or g.ammo <= 0:
		tap(KEY_R) # the lane says: Press R to rack it
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	var aim := Vector2(800, 330)
	if g.kind == "silhouette" and not g.men.is_empty():
		aim = Vector2(float(g.men[0].x), 560.0 - 20.0)
	elif g.kind == "cover":
		aim = Vector2(float(g.pop.x), 520.0 - 20.0) if not g.pop.is_empty() else Vector2(800, 500)
		if not g.pop.is_empty() and int(g.pop.phase) not in [1, 2]:
			return
	m.position = (g._board.get_global_transform() * aim) * (float(get_window().size.x) / 1600.0) # events are in window pixels (headless windows are tiny)
	m.global_position = m.position
	var mm := InputEventMouseMotion.new() # a player moves the mouse to aim before clicking
	mm.position = m.position
	mm.global_position = m.position
	Input.parse_input_event(mm)
	m.pressed = true
	Input.parse_input_event(m.duplicate())
	m.pressed = false
	Input.parse_input_event(m.duplicate())
	note_once("lm=%s aim=%s " % [str(g._board.get_local_mouse_position()), str(aim)]); note_once("range kind=%s goal=%d pops=%d shots=%d hits=%d armed=%s ammo=%d reload=%.1f jam=%s duck=%s done=%s pos=%s" % [g.kind, g.goal, g.pops_done, g.shots, g.hits, g.armed, g.ammo, g.reload_t, g.jammed, g.duck, g.done, g.pos])
