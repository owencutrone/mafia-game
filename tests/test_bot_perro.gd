extends Node
## RELEASE GATE (Santo Perro): drives the REAL scenes from the title's New game button through the whole story (missions 1 to 26, Chapter 4), then the ending card and Start Part 2
## with no cheats except winning fights/chases/minis when they are stubs (they win themselves). Saves, loads and continues mid-run.
## Fails on: script error, soft lock, objective pointing nowhere, dead dialogue loop. BOT_SHOTS=dir saves a screenshot per mission (needs a display).
## Run: GODOT=... tools/run_tests.sh bot_perro   Env: BOT_SPEED, BOT_VERBOSE=1, BOT_UNTIL=m21 (or any mission id; default is the whole story and Part 2)
var ok := true
var verbose := OS.get_environment("BOT_VERBOSE") == "1"
var shots := OS.get_environment("BOT_SHOTS")
var until := OS.get_environment("BOT_UNTIL") if OS.get_environment("BOT_UNTIL") != "" else "end"
var want_end := OS.get_environment("BOT_ENDING") # A, B, C or D: which ending the bot picks (default: the first option, A)
var t_real := 0.0
var last_progress := 0.0
var last_sig := ""
var log_lines: Array = []
var talk_stuck := {}
var seen_missions: Array = []
var unreach := 0
var phase := "title"
var action_t := 0.0
var idle_t := 0.0
var did_reload := false
var n_shots := 0
var shot_due := ""
var mini_t := 0.0
var last_hb := -1.0
var visited_interior := {}

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what, "  @ ", where())

func where() -> String:
	var sc := get_tree().current_scene
	return "scene=%s mission=%s step=%d day=%d job='%s' place=%s person=%s loc='%s'" % [sc.name if sc else "none", Missions.st().mission, Missions.st().step, Game.day, Game.job.get("title", ""), Game.job.get("place", ""), Game.job.get("person", ""), Game.location]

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
	print("FAILED: perro bot")
	get_tree().quit(1)

func shot(tag: String) -> void:
	if shots == "":
		return
	n_shots += 1
	DirAccess.make_dir_recursive_absolute(shots)
	get_viewport().get_texture().get_image().save_png("%s/%03d_%s.png" % [shots, n_shots, tag])

func _ready() -> void:
	Engine.time_scale = float(OS.get_environment("BOT_SPEED")) if OS.get_environment("BOT_SPEED") != "" else 8.0
	Settings.text_speed = 0
	DirAccess.remove_absolute("user://never")
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await get_tree().create_timer(0.5).timeout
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
	var sc := get_tree().current_scene
	if sc == null:
		return
	t_real += delta / maxf(Engine.time_scale, 1.0)
	var sig := "%s|%s|%d|%d|%s|%d" % [sc.name, Missions.st().mission, Missions.st().step, Game.day, Game.location, Missions.st().done.size()]
	if sig != last_sig:
		last_sig = sig
		last_progress = t_real
	if t_real - last_progress > 120.0:
		die("SOFT LOCK: no progress for 120s of play")
		return
	if t_real > 3400.0:
		die("TIMEOUT: too long")
		return
	if shots != "" and int(t_real) % 12 == 6 and int(t_real) != int(last_hb):
		shot("t%d" % int(t_real))
	if int(t_real) % 20 == 0 and int(t_real) != int(last_hb):
		var dbg := ""
		if sc.has_method("can_interrupt"):
			var md = sc.get_node_or_null("MissionDriver")
			dbg = " can=%s card=%s cut=%s path=%d paused=%s still=%.1f drv=%s menu=%s dlg=%s ph=%s" % [sc.can_interrupt(), sc._card_busy, sc._cutscene, sc.path.size(), get_tree().paused, sc._still_t, str(sc.find_children("*", "MissionDriver", true, false).map(func(d): return d._busy)), sc._menu.visible, sc.dialogue.visible, sc.phone.ringing]
		print("HB t=%d %s%s" % [int(t_real), where(), dbg])
	last_hb = t_real
	if phase == "title":
		if sc.scene_file_path.ends_with("title.tscn"):
			for b: Button in buttons(sc, []):
				if b.text.to_lower() == "new game":
					press(b, "title New game")
					phase = "play"
					return
			if t_real > 5.0:
				die("title has no New game button; buttons: " + str(buttons(sc, []).map(func(b): return b.text)))
		return
	if phase != "play":
		return
	if Game.is_perro() and Missions.st().mission != "" and not Missions.st().mission in seen_missions:
		seen_missions.append(Missions.st().mission)
		note("mission " + Missions.st().mission)
		shot("mission_" + Missions.st().mission)
	if "m10" in Missions.st().done and not did_reload and sc.scene_file_path.ends_with("city.tscn") and sc.can_interrupt():
		did_reload = true # Continue: save, wipe the state, load the slot as the title's Continue does
		Game.save_game()
		var slot := Game.latest_slot()
		var before := [Game.day, Missions.st().done.size(), Game.money]
		Game.new_game("romano", "")
		check(Game.load_game(slot), "Continue loads the save")
		check(Game.is_perro() and [Game.day, Missions.st().done.size(), Game.money] == before, "save restores campaign, day, missions, money")
		note("save/continue round trip ok")
		Missions.leave(get_tree())
		return
	if until == "end":
		if Missions.st().get("part2", "") != "":
			finish()
			return
	elif until in Missions.st().done:
		finish()
		return
	tick()

func finish() -> void:
	phase = "done"
	check(Game.is_perro(), "campaign is perro")
	check(not Game.dormant("rayven") and Game.PEOPLE.has("rayven"), "perro cast is live")
	var main: Array = Missions.all().keys().filter(func(k): return k.begins_with("m") and not Missions.mission(k).get("side", false))
	var last := 21 if until != "end" else main.size()
	for i in range(1, last + 1):
		var id := "m%02d" % i
		check(id in Missions.st().done, "mission %s not done" % id)
	if until == "end":
		check(Missions.st().ended, "story ended")
		check(Game.owns_gang and Game.facts.get("biz", {}).get("campaign", false), "Part 2 business exists")
		note("part 2 = %s, money %d" % [Missions.st().part2, Game.money])
		var letter := want_end if want_end != "" else "A"
		check(Missions.st().part2 == letter, "Part 2 starts as ending %s, got %s" % [letter, Missions.st().part2])
		check(Game.money >= 0 and Game.money <= {"A": 15000, "B": 60000, "C": 40, "D": 25000}[letter] * 2 + 5000, "Part 2 starting money sane: %d" % Game.money)
		var d0: int = Game.day
		for i in 14: # two business weeks
			Game.pass_time(24.0)
		check(Game.day >= d0 + 10, "Part 2 days advance")
		Game.save_game()
		var slot := Game.latest_slot()
		var m: int = Game.money
		Game.new_game("romano", "")
		check(Game.load_game(slot) and Game.is_perro() and Game.money == m and Missions.st().part2 != "", "Part 2 save loads")
	shot("end")
	if ok:
		print("PASS: perro bot (%d missions, day %d, %.0fs bot time)" % [Missions.st().done.size(), Game.day, t_real])
		get_tree().quit(0)
	else:
		print("FAILED: perro bot")
		get_tree().quit(1)

func key(code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	var u := e.duplicate()
	u.pressed = false
	Input.parse_input_event(u)

func overlay_buttons(sc: Node) -> Array:
	var out: Array = []
	for n in sc.get_children():
		if n is CanvasLayer and n.layer >= 40:
			buttons(n, out)
	return out

func tick() -> void:
	var sc := get_tree().current_scene
	var path := sc.scene_file_path
	if path.ends_with("title.tscn"):
		die("bounced back to the title screen mid-campaign")
		return
	if not (path.ends_with("city.tscn") or path.ends_with("interior.tscn")):
		action_scene(sc)
		return
	action_t = 0.0
	var cs := get_tree().get_first_node_in_group("cutscene")
	if cs != null:
		if cs.get("_asking"):
			cs.pick(0)
		else:
			cs.advance()
			if cs.find_children("*", "CanvasLayer", true, false).any(func(l): return l.layer >= 45):
				key(KEY_SPACE) # a page or card inside the scene waits for a key
		return
	for n in sc.get_children():
		if n is Newspaper:
			var nb: Array = buttons(n, [])
			if not nb.is_empty():
				press(nb[0], "close newspaper")
			else:
				n.closed.emit()
			return
		if n is SleepCutscene:
			return
	if Missions.step().get("do", "") == "mini":
		mini_t += get_process_delta_time() / maxf(Engine.time_scale, 1.0)
		if mini_t > 12.0:
			for n in sc.find_children("*", "", true, false):
				if n is RangeGame:
					note("mini-game the bot cannot play: ending it")
					n.finish()
					mini_t = 0.0
					return
				if n is MiniGame:
					note("mini-game the bot cannot play: ending it")
					n.finish(0.0, "bot")
					mini_t = 0.0
					return
				if n is FireWatch:
					note("fire watch: ending it")
					n.over.emit()
					mini_t = 0.0
					return
	else:
		mini_t = 0.0
	var ob := overlay_buttons(sc)
	if not ob.is_empty():
		var pick: Button = ob[0]
		if want_end != "" and Missions.step().get("key", "") == "ending_pick":
			var opts: Array = Missions.options()
			for i in opts.size():
				if str(opts[i].get("value", "")) == want_end and i < ob.size():
					pick = ob[i]
		for b: Button in ob:
			if "skip" in b.text.to_lower() or "part 2" in b.text.to_lower():
				pick = b # a mini-game or fight the bot cannot play: take the skip once offered
		press(pick, "mission card choice")
		return
	if sc.get_children().any(func(n): return n is CanvasLayer and n.layer >= 40):
		key(KEY_SPACE) # a card waiting for a key
	if path.ends_with("city.tscn"):
		city_tick(sc)
	else:
		interior_tick(sc)

## A fight, chase or heist scene opened by a mission: give it a few seconds, then finish it as a win and go back.
func action_scene(sc: Node) -> void:
	action_t += get_process_delta_time() / maxf(Engine.time_scale, 1.0)
	if action_t < 4.0:
		return
	note("action scene %s: finishing as a win" % sc.scene_file_path)
	if shots != "" and action_t < 4.5:
		shot("action")
	Missions.finish_action(true, {"why": "bot"})
	Missions.leave(get_tree())
	action_t = 0.0

func dialogue_tick(dlg: Node) -> bool:
	if not dlg.visible:
		return false
	var who: String = dlg.person
	var bs: Array = []
	for b in buttons(dlg._options, []):
		bs.append(b)
	if bs.is_empty():
		return true
	var key: String = who + "|" + dlg._text.text.substr(0, 40)
	talk_stuck[key] = talk_stuck.get(key, 0) + 1
	var n: int = talk_stuck[key]
	if n > 12:
		die("DIALOGUE LOOP with %s: same line shown %d times: '%s'" % [who, n, dlg._text.text.substr(0, 80)])
		return true
	# prefer the first option; when we loop, rotate through the others, and goodbye last
	var pick: Button = bs[(n - 1) % bs.size()]
	press(pick, "dialogue " + who)
	return true

func city_tick(sc: Node) -> void:
	if sc._cutscene or sc._card_busy:
		return
	if dialogue_tick(sc.dialogue):
		return
	if sc.phone.ringing:
		var cb: Array = buttons(sc.phone._call, [])
		if not cb.is_empty():
			press(cb[0], "answer phone")
		return
	var tb: Array = buttons(sc.phone._text, []) if sc.phone._text.visible else []
	if not tb.is_empty():
		press(tb[0], "reply to text")
		return
	if sc.biz.visible or sc.pause.visible or Game.facts.has("wait_to"):
		return
	if not sc.path.is_empty() or sc.arrive_action != "":
		return # driving
	if not sc.can_interrupt():
		return
	# the place menu is open: choose
	var job: Dictionary = Game.job
	var pid: String = job.get("place", "")
	var who: String = job.get("person", "")
	if sc._menu.visible:
		var bs: Array = buttons(sc._menu, [])
		var chosen: Button = null
		var wants_home: bool = pid == "home" or who == ""
		for b: Button in bs:
			var t: String = b.text.to_lower()
			if who != "" and t == ("Talk to %s" % Game.PEOPLE[who].name).to_lower():
				chosen = b
			elif wants_home and t == "sleep until morning" and Game.chapter() >= 1:
				chosen = b
		if chosen == null and who != "":
			for b: Button in bs:
				if b.text.to_lower() == "go inside":
					chosen = b
		if chosen == null:
			for b: Button in bs:
				if b.text.to_lower() == "close":
					chosen = b
		if chosen != null:
			press(chosen, "place menu for job " + str(job.get("title", "")))
		return
	if Missions.st().mission != "" and pid == "" and who == "":
		return # a scene or action step: stand still, the story driver starts it once we have stopped
	if Missions.st().mission == "" and pid == "" and who == "":
		idle_t += get_process_delta_time() / maxf(Engine.time_scale, 1.0)
		if idle_t > 4.0:
			idle_t = 0.0
			note("between missions: letting time pass")
			Game.pass_time(8.0)
		return
	if job.is_empty() or (pid == "" and who == ""):
		# no objective: free-roam to the boss place or any place
		var places: Array = sc.city.places.keys()
		pid = "docks" if sc.city.places.has("docks") else str(places[0])
	if not sc.city.places.has(pid):
		die("OBJECTIVE POINTS NOWHERE: job place '%s' is not a place on the map" % pid)
		return
	if who != "":
		if not Game.people.has(who):
			die("OBJECTIVE POINTS AT UNKNOWN PERSON '%s'" % who)
			return
		if not Game.people[who].alive:
			die("OBJECTIVE PERSON IS DEAD: '%s'" % who)
			return
		if not who in sc.city.places[pid].people and not sc.city.places[pid].interior != "":
			die("OBJECTIVE UNREACHABLE: '%s' is not at place '%s'" % [who, pid])
			return
	# go there for real: place at its door
	var p: Dictionary = sc.city.places[pid]
	if Vector2i(sc.view.tile_at(sc.view.player_pos)) == p.door:
		var stp: Dictionary = Missions.step()
		if stp.get("do", "") == "go" and Missions.room_of(stp) == "":
			return # arriving at the door is the objective; the driver advances it
		sc._open_place(pid)
		return
	note("drive to %s (%s)" % [pid, str(job.get("title", ""))])
	sc._go(p.door, "place:" + pid)
	if sc.path.is_empty() and sc.arrive_action == "" and not sc._menu.visible:
		# no route: that is a bug unless we are already there
		if Vector2i(sc.view.tile_at(sc.view.player_pos)) != p.door:
			die("NO ROAD to place '%s' from %s" % [pid, str(sc.view.tile_at(sc.view.player_pos))])

func interior_tick(sc: Node) -> void:
	if dialogue_tick(sc.dialogue):
		return
	if sc._busy() or sc._leaving:
		return
	var who: String = Game.job.get("person", "")
	if not sc.path.is_empty():
		unreach = 0
		return
	var stp: Dictionary = Missions.step()
	if stp.get("do", "") == "go" and Missions.room_of(stp) == Game.location and who == "":
		return # the story driver notices we arrived
	visited_interior[sc.room.get("id", Game.location)] = true
	if who != "" and sc.room.people.has(who) and Game.people[who].alive:
		if sc.get_tree().get_first_node_in_group("cutscene") != null or sc.dialogue.visible:
			return
		sc._walk_to_person(who)
		if sc.path.is_empty() and not sc._is_adjacent(who):
			unreach += 1
			if unreach < 40:
				return
			die("PERSON UNREACHABLE in room '%s': can't walk to %s" % [Game.location, who])
		return
	# nothing to do here: walk to the exit (the door tile may be solid for pathing; the player steps onto it with WASD)
	var ex: Vector2i = sc.room.exit
	var here: Vector2i = sc._tile_of(sc.view.player_pos)
	if maxi(absi(here.x - ex.x), absi(here.y - ex.y)) <= 1 or here == ex:
		sc._leave()
		return
	sc._walk_to(ex)
	if sc.path.is_empty():
		var best: Array = []
		for d in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
			var t: Vector2i = ex + d
			if sc.astar.is_in_boundsv(t) and not sc.astar.is_point_solid(t):
				var pth: Array = Array(sc.astar.get_point_path(here, t))
				if not pth.is_empty() and (best.is_empty() or pth.size() < best.size()):
					best = pth
		if best.is_empty():
			die("EXIT UNREACHABLE in room '%s' from %s" % [Game.location, str(here)])
			return
		best.pop_front()
		sc.path = best.map(func(p): return p + Vector2(24, 24))

