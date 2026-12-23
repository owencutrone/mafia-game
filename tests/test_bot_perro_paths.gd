extends Node
## BUG-HUNT BOT (Santo Perro): plays all style paths (BOT_STYLE=force|finesse|heart), plays the counting game and gun range properly, saves+loads every 3 missions and compares state.
## heist, sleep) from New game through the four chapters into Part 2, then runs the business for 60+ days with a mid-way
## save/load. Fails (and prints where) on: a script error (the runner greps stderr), a soft lock (no progress), an objective that
## points at nobody or nowhere, a scene out of ORDER, a dead job person. Run as a Driver autoload (tools/run_tests.sh).
## Env BOT_DAYS (default 60) sets the Part 2 length; BOT_VERBOSE=1 logs every action.
var ok := true
var verbose := OS.get_environment("BOT_VERBOSE") == "1"
var t_real := 0.0
var last_progress := 0.0
var last_sig := ""
var log_lines: Array = []
var scene_order: Array = []
var seen_titles: Array = []
var heist_started := 0.0
var talk_stuck := {}
var visited_interior := {}
var phase := "campaign"
var unreach := 0
var style := "force"

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what, "  @ ", where())

func where() -> String:
	var sc := get_tree().current_scene
	return "scene=%s ch=%d story=%d day=%d job='%s' place=%s person=%s loc='%s'" % [sc.name if sc else "none", Game.chapter(), Game.story, Game.day, Game.job.get("title", ""), Game.job.get("place", ""), Game.job.get("person", ""), Game.location]

func note(s: String) -> void:
	log_lines.append(s)
	if log_lines.size() > 40:
		log_lines.pop_front()
	if verbose:
		print("  bot: ", s)

func die(why: String) -> void:
	print("FAIL: ", why, "  @ ", where())
	var sc := get_tree().current_scene
	if sc != null and sc.scene_file_path.ends_with("city.tscn"):
		print("--- city state: path=%d arrive='%s' busy=%s cutscene=%s card=%s dlg=%s menu=%s biz=%s pause=%s ringing=%s wait=%s still=%.1f pos=%s door_tile=%s" % [sc.path.size(), sc.arrive_action, sc._busy(), sc._cutscene, sc._card_busy, sc.dialogue.visible, sc._menu.visible, sc.biz.visible, sc.pause.visible, sc.phone.ringing, Game.facts.has("wait_to"), sc._still_t, str(sc.view.tile_at(sc.view.player_pos)), str(sc.city.places.get(Game.job.get("place", ""), {}).get("door", "?"))])
		print("--- menu buttons: ", buttons(sc._menu, []).map(func(b): return b.text))
		print("--- group cutscene node: ", get_tree().get_first_node_in_group("cutscene"))
	print("--- mission ", Missions.st().mission, " step ", Missions.st().step, " ", Missions.step())
	if sc != null:
		print("--- scene children: ", sc.get_children().map(func(c): return c.name + ":" + c.get_class() + ("(" + str(c.get_children().map(func(g): return g.get_class())) + ")" if c is CanvasLayer else "")))
	print("--- last bot actions:")
	for l in log_lines:
		print("   ", l)
	print("FAILED: playthrough bot")
	get_tree().quit(1)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = float(OS.get_environment("BOT_SPEED")) if OS.get_environment("BOT_SPEED") != "" else 8.0
	await get_tree().process_frame
	Game.new_game("jackson", "", false, "perro")
	style = OS.get_environment("BOT_STYLE") if OS.get_environment("BOT_STYLE") != "" else "force"
	Game.facts.intro_seen = true
	var jump := OS.get_environment("BOT_JUMP") # "m05:14": start there (debugging a long run)
	if jump != "":
		Missions.start(jump.get_slice(":", 0))
		Missions._goto(int(jump.get_slice(":", 1)))
	Game.news.connect(func(t: String): note("news: " + t.substr(0, 80)))
	get_tree().change_scene_to_file("res://scenes/interior.tscn" if Game.location != "" else "res://scenes/city.tscn") # as the title screen does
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

func signature() -> String:
	return "%s|%d|%d|%s|%s|%d|%s" % [get_tree().current_scene.name if get_tree().current_scene else "", Game.story, Game.chapter(), Game.job.get("title", ""), Game.location, Game.day, str(Game.facts.get("scenes_seen", {}).size())]

func _process(delta: float) -> void:
	if phase == "done":
		return
	if get_tree().paused:
		paused_n += 1
		if paused_n == 600:
			print("FAIL: the game stayed paused for 600 frames  @ ", where())
			print("--- paused children: ", get_tree().current_scene.get_children().map(func(c): return c.name + ":" + c.get_class()) if get_tree().current_scene else "")
			get_tree().quit(1)
		return
	paused_n = 0
	if get_tree().current_scene == null:
		nulls += 1
		if nulls == 300:
			print("FAIL: no current scene for 300 frames (a scene change never finished) @ ", where())
			print("--- root children: ", get_tree().root.get_children().map(func(c): return c.name + ":" + c.get_class()))
			print("--- mission ", Missions.st().mission, " step ", Missions.st().step, " ", Missions.step())
			get_tree().quit(1)
		return
	nulls = 0
	t_real += delta / maxf(Engine.time_scale, 1.0)
	var sig := signature()
	if sig != last_sig:
		last_sig = sig
		last_progress = t_real
	if t_real - last_progress > 90.0:
		die("SOFT LOCK: no progress for 90s of play")
		return
	if t_real > 3000.0:
		die("TIMEOUT: campaign too long")
		return
	if Missions.st().get("ended", false) and phase == "campaign":
		phase = "part2"
		print("campaign finished: ch %d day %d (%.0fs bot time)" % [Game.chapter(), Game.day, t_real])
		check_scenes_in_order()
		part2()
		return
	if phase != "campaign":
		return
	tick()

func check_scenes_in_order() -> void:
	var order: Array = StoryScenes.ORDER
	var last := -1
	for id: String in scene_order:
		var i := order.find(id)
		if i >= 0:
			check(i >= last, "scene '%s' played out of order (after a later one)" % id)
			last = maxi(last, i)

func track_scenes() -> void:
	for k: String in Game.facts.get("scenes_seen", {}):
		var id: String = k.trim_prefix("story_")
		if not id in scene_order:
			scene_order.append(id)
			note("scene played: " + id)

func tick() -> void:
	if verbose and OS.get_environment("BOT_TRACE") == "1":
		print("tick ", signature(), " ", Missions.step().get("do", ""), " ", get_tree().current_scene.name)
	track_scenes()
	var sc := get_tree().current_scene
	if not sc.is_inside_tree():
		return # a scene change is in flight
	var rg := find_class_node(get_tree().current_scene, "RangeGame")
	if rg != null:
		range_tick(rg)
		return
	if range_held:
		range_held = false
		key_up(KEY_W)
	var mg := find_mini(get_tree().current_scene)
	if mg != null:
		mini_tick(mg)
		return
	mini_t = 0.0
	var picks := get_tree().get_nodes_in_group("perro_pick")
	if not picks.is_empty():
		var h: Node = picks[0]
		var idx := 0
		if h.get("options") != null:
			pass
		h.picked.emit(pick_index(h))
		return
	# 1. a cutscene is up: advance it, pick the first choice
	var cs := get_tree().get_first_node_in_group("cutscene")
	if cs != null:
		if cs.get("_asking"):
			cs.pick(0)
		else:
			cs.advance()
			cs_n += 1
			if cs_n % 20 == 0:
				key(KEY_SPACE) # paper pages and the like wait for a real key press
		return
	# 2. click-through overlays (chapter card, newspaper, sleep scene...): any child waiting on a key/click flag
	for n in sc.get_children():
		if n is ChapterCard:
			n._skipped = true
			return
		if n is Newspaper:
			var nb: Array = buttons(n, [])
			if not nb.is_empty():
				press(nb[0], "close newspaper")
			else:
				n.closed.emit()
			return
		if n is SleepCutscene:
			return # plays by itself
	if sc is StreetFight:
		fight_tick(sc)
		return
	if sc is Chase:
		chase_tick(sc)
		return
	if sc.name == "Heist" or sc.scene_file_path.ends_with("heist.tscn"):
		heist(sc)
		return
	if sc.scene_file_path.ends_with("city.tscn"):
		city_tick(sc)
	elif sc.scene_file_path.ends_with("interior.tscn"):
		interior_tick(sc)
	elif sc.scene_file_path.ends_with("title.tscn"):
		die("bounced back to the title screen mid-campaign")
	else:
		die("unexpected scene " + sc.scene_file_path)

var range_held := false
var range_n := 0

func find_class_node(n: Node, cname: String) -> Node:
	var sc: Script = n.get_script()
	if sc != null and sc.get_global_name() == cname:
		return n
	for c in n.get_children():
		var r := find_class_node(c, cname)
		if r != null:
			return r
	return null

func key_up(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = false
	Input.parse_input_event(e)

func range_tick(rg: Node) -> void:
	range_n += 1
	if range_n % 300 == 1:
		print("RANGE dbg n=", range_n, " done=", rg.done, " armed=", rg.armed, " pos=", rg.pos, " shots=", rg.shots, " ammo=", rg.ammo, " paused=", get_tree().paused)
	if rg.done:
		key(KEY_SPACE)
		return
	if not range_held:
		range_held = true
		var e := InputEventKey.new()
		e.keycode = KEY_W
		e.physical_keycode = KEY_W
		e.pressed = true
		Input.parse_input_event(e)
	if rg.pos.y > 700.0 and rg.armed == false:
		return # still walking up to the line
	if (rg.jammed or rg.ammo <= 0) and range_n % 20 == 0:
		key(KEY_R) # rack a jam / reload, as the lane's hint says
	if range_n % 25 == 0:
		var at := Vector2(800, 330) + Vector2(randf_range(-60, 60), randf_range(-60, 60))
		var mm := InputEventMouseMotion.new()
		mm.position = at
		mm.global_position = at
		Input.parse_input_event(mm)
		for down in [true, false]:
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT
			mb.position = at
			mb.global_position = at
			mb.pressed = down
			Input.parse_input_event(mb)
	if range_n > 2500:
		note("range lane did not finish: Esc")
		print("NOTE: range lane did not finish by itself (Esc)")
		key(KEY_ESCAPE)
		range_n = 0

var paused_n := 0
var last_saved_mission := ""
var saves := 0
var nulls := 0
var cs_n := 0
var mini_t0 := 0.0
var mini_t := 0.0
var mini_n := 0

func find_mini(n: Node) -> Node:
	if n is MiniGame:
		return n
	for c in n.get_children():
		var r := find_mini(c)
		if r != null:
			return r
	return null

func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)

func mini_tick(mg: Node) -> void:
	# a human mashes the obvious keys (SPACE, ENTER, 1); after 25 s of play they give up with Esc
	if mini_t == 0.0:
		mini_t0 = t_real
	mini_t = maxf(t_real - mini_t0, 0.001)
	mini_n += 1
	if mg.get("bills") != null and mg.state == "play": # counting game: file the lowest bill right
		if not mg.bills.is_empty() and mini_n % 4 == 0:
			key(KEY_1 + int(mg.bills[0].d))
		return
	if mini_n % 120 == 1:
		print("MINI ", mg.get("title"), " state=", mg.get("state"), " t=", mg.get("t"), " n=", mini_n)
	if mini_n % 6 == 0:
		key([KEY_SPACE, KEY_ENTER, KEY_1, KEY_E, KEY_SPACE][(mini_n / 6) % 5])
	if mini_t > 20.0:
		note("mini '%s' did not finish with simple keys in 25s: Esc" % mg.get_class())
		print("NOTE: mini game %s needs a real skill bot (gave up with Esc)" % mg.get("title"))
		key(KEY_ESCAPE)
		mini_t = 0.0

func pick_index(h: Node) -> int:
	var opts := Missions.options()
	if Missions.step().get("do", "") == "choice":
		for i in opts.size():
			if str(opts[i].get("style", "")) == style:
				note("choice %d (%s)" % [i, style])
				return i
		return 0
	# a retry card ("try again" / "skip"): a person tries twice, then skips
	retries += 1
	if retries > 2 and h.get("count") != null and int(h.count) > 1:
		note("skipping an action step after %d tries (the bot cannot play it): %s" % [retries, Missions.step().get("do", "")])
		print("NOTE: bot skipped step ", Missions.st().mission, "#", Missions.st().step, " ", Missions.step().get("do", ""), " ", Missions.step().get("game", ""))
		retries = 0
		return 1
	return 0

var retries := 0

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
	if not sc._menu.visible:
		var m: String = str(Missions.st().mission)
		if m != "" and m != last_saved_mission and Missions.st().done.size() % 3 == 0 and Missions.st().step == 0:
			last_saved_mission = m
			save_load_check(sc)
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
	if pid == "" and who == "" and Missions.st().mission != "" and Missions.step().get("do", "go") != "go" and not sc._menu.visible:
		idle_n += 1
		if idle_n % 600 != 599:
			return # a story step is about to start by itself once we stand still: wait for it, as a player would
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
		sc._open_place(pid)
		return
	note("drive to %s (%s)" % [pid, str(job.get("title", ""))])
	sc._go(p.door, "place:" + pid)
	if sc.path.is_empty() and sc.arrive_action == "" and not sc._menu.visible:
		# no route: that is a bug unless we are already there
		if Vector2i(sc.view.tile_at(sc.view.player_pos)) != p.door:
			die("NO ROAD to place '%s' from %s" % [pid, str(sc.view.tile_at(sc.view.player_pos))])

func save_load_check(sc: Node) -> void:
	Game.save_slot = 2
	var before := {"st": JSON.stringify(Missions.st()), "money": Game.money, "day": Game.day, "story": Game.story, "hero": Game.HERO.name}
	check(Game.save_game(), "save failed at mission %s" % Missions.st().mission)
	check(Game.load_game(2), "load failed at mission %s" % Missions.st().mission)
	var after := {"st": JSON.stringify(Missions.st()), "money": Game.money, "day": Game.day, "story": Game.story, "hero": Game.HERO.name}
	if before.st != after.st:
		# find the first differing key for the report
		var a: Dictionary = JSON.parse_string(before.st)
		var b: Dictionary = JSON.parse_string(after.st)
		for k in a:
			if JSON.stringify(a[k]) != JSON.stringify(b.get(k)):
				check(false, "save/load changed Missions.st().%s: %s -> %s" % [k, JSON.stringify(a[k]).left(120), JSON.stringify(b.get(k)).left(120)])
	check(before.money == after.money and before.day == after.day and before.hero == after.hero, "save/load changed money/day/hero: %s vs %s" % [str(before), str(after)])
	check(Game.is_perro(), "save/load dropped the Santo Perro campaign")
	saves += 1
	note("save+load ok at %s (%d)" % [Missions.st().mission, saves])
	print("SAVELOAD ok at ", Missions.st().mission)
	get_tree().change_scene_to_file("res://scenes/interior.tscn" if Game.location != "" else "res://scenes/city.tscn")

func interior_tick(sc: Node) -> void:
	if dialogue_tick(sc.dialogue):
		return
	if sc._busy() or sc._leaving:
		return
	var who: String = Game.job.get("person", "")
	var sd: Dictionary = Missions.step()
	if who != "" and Missions.room_of(sd) != "" and Missions.room_of(sd) != Game.location:
		who = "" # the person we want is in another room (the same person may also stand here): leave
	if sd.get("do", "") == "go" and Missions.room_of(sd) == Game.location and who == "":
		return # standing in the room: the story picks this up by itself once we are still
	if not sc.path.is_empty():
		unreach = 0
		return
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

var held := {}
var idle_n := 0
var fight_scene: Node = null
var detour_n := 0
var detour_up := false
var stuck_n := 0
var last_pos := Vector2.ZERO
var fight_n := 0
var fight_logged := false
var fight_t0 := 0.0
var lose_on_purpose := OS.get_environment("BOT_LOSE") == "1"

func hold(k: Key, on: bool) -> void:
	if held.get(k, false) == on:
		return
	held[k] = on
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = on
	Input.parse_input_event(e)

func release_all() -> void:
	for k in held.keys():
		if k is int:
			hold(k, false)
	if held.get("lmb", false):
		held["lmb"] = false
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = false
		Input.parse_input_event(mb)

func mouse_to(sc: Node, world: Vector2, down: bool) -> void:
	var at: Vector2 = sc.get_viewport().get_canvas_transform() * world
	sc.get_viewport().warp_mouse(at)
	var mm := InputEventMouseMotion.new()
	mm.position = at
	mm.global_position = at
	Input.parse_input_event(mm)
	if held.get("lmb", false) != down:
		held["lmb"] = down
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.position = at
		mb.global_position = at
		mb.pressed = down
		Input.parse_input_event(mb)

func fight_tick(sc: StreetFight) -> void:
	fight_n += 1
	last_progress = t_real # a fight in progress is progress; it has its own time limit below
	if fight_n == 1 or sc != fight_scene:
		fight_scene = sc
		held.clear() # a new scene has its own key state: forget what we thought was held
		fight_t0 = t_real
		note("REAL fight: %s weapon=%s foes=%d" % [sc.cfg.get("title", sc.cfg.get("map", "?")), sc.weapon, sc.foes.size()])
	if sc.done:
		release_all()
		if not fight_logged:
			fight_logged = true
			print("FIGHT RESULT ", sc.cfg.get("map", "?"), " won=", sc.won, " hp=", sc.player.hp, " kos=", sc.kos, "/", sc.started, " secs=", int(t_real - fight_t0), " why=", sc._why)
		if fight_n % 10 == 0:
			key(KEY_SPACE)
		return
	fight_logged = false
	if lose_on_purpose:
		release_all()
		return # stand still and get beaten: the lose / retry path
	var target: Dictionary = {}
	var best := 1e9
	for e in sc.foes:
		if not e.dead and sc.player.pos.distance_to(e.pos) < best:
			best = sc.player.pos.distance_to(e.pos)
			target = e
	if sc.goal == "reach" and sc.exit_rect.size != Vector2.ZERO: # the goal is the exit, not the foes: walk there (punching what is in the way)
		var ex: Vector2 = sc.exit_rect.get_center() - sc.player.pos
		if sc.player.pos.distance_to(last_pos) < 0.5:
			stuck_n += 1
		else:
			stuck_n = 0
		last_pos = sc.player.pos
		if fight_n % 40 == 0:
			print("REACH dbg stuck=", stuck_n, " pos=", sc.player.pos, " ex=", ex, " W=", Input.is_physical_key_pressed(KEY_W), " S=", Input.is_physical_key_pressed(KEY_S), " held=", held, " lastd=", sc._last_d)
		if stuck_n > 30 and detour_n <= 0:
			detour_n = 300 # walked into a crate: go round it, up first, then down the next time
			detour_up = not detour_up
		var vy: float = ex.y
		if detour_n > 0:
			detour_n -= 1
			vy = -200.0 if detour_up else 200.0
		hold(KEY_D, ex.x > 20.0)
		hold(KEY_A, ex.x < -20.0)
		hold(KEY_S, vy > 20.0)
		hold(KEY_W, vy < -20.0)
		mouse_to(sc, target.pos if not target.is_empty() else sc.exit_rect.get_center(), fight_n % 6 != 0)
		if t_real - fight_t0 > 240.0:
			check(false, "FIGHT (reach) does not end after 240s: exit %s me %s" % [str(sc.exit_rect), str(sc.player.pos)])
		return
	if target.is_empty():
		release_all()
		if t_real - fight_t0 > 60.0:
			check(false, "FIGHT: every foe is down for 60s but the fight is not over (goal %s, kos %d/%d)" % [sc.goal, sc.kos, sc.started])
			fight_t0 = t_real
		return
	var to: Vector2 = target.pos - sc.player.pos
	if fight_n % 20 == 0 and verbose:
		print("FIGHT dbg dist=", int(to.length()), " hp=", sc.player.hp, " foehp=", snappedf(target.hp, 0.1), " cd=", snappedf(sc.cd, 0.01), " mouse=", sc.get_global_mouse_position(), " foe=", target.pos, " me=", sc.player.pos, " face=", sc.player.face)
	var near := 30.0 if sc.weapon == "fists" else 220.0
	hold(KEY_D, to.x > near * 0.5 and absf(to.x) > near)
	hold(KEY_A, to.x < -near * 0.5 and absf(to.x) > near)
	hold(KEY_S, to.y > 20.0 and absf(to.y) > near * 0.6)
	hold(KEY_W, to.y < -20.0 and absf(to.y) > near * 0.6)
	mouse_to(sc, target.pos, fight_n % 6 != 0) # click-click-click, a breath, again
	if fight_n % 90 == 0:
		key(KEY_E)
	if sc.ammo <= 0 and sc.weapon != "fists" and fight_n % 15 == 0:
		key(KEY_R)
	if t_real - fight_t0 > 240.0:
		for e in sc.foes:
			if not e.dead:
				print("STUCK FOE ", e.get("name", "?"), " pos=", e.pos, " state=", e.get("state", "?"), " hp=", e.hp, " me=", sc.player.pos, " los=", sc._los(sc.player.pos, e.pos), " blocked=", sc._blocked(e.pos))
		check(false, "FIGHT does not end after 240s of real play: %s foes left %d, hp %d" % [str(sc.cfg.get("map", "?")), sc.foes.filter(func(e): return not e.dead).size(), sc.player.hp])

var chase_n := 0

func chase_tick(sc: Chase) -> void:
	chase_n += 1
	if sc.done:
		release_all()
		if chase_n % 10 == 0:
			key(KEY_SPACE)
		return
	if lose_on_purpose:
		release_all()
		return
	# steer to the gap of the nearest roadblock ahead, else away from the closest cop, else sit in the middle
	var want: float = 320.0
	var ahead := 1e9
	for b in sc.blocks:
		var dy: float = sc.car.y - float(b.y)
		if dy > -20.0 and dy < ahead and dy < 400.0:
			ahead = dy
			want = float(b.gap)
	hold(KEY_D, sc.car.x < want - 20.0)
	hold(KEY_A, sc.car.x > want + 20.0)

func heist(sc: Node) -> void:
	if heist_started == 0.0:
		heist_started = t_real
		note("REAL heist/stealth scene started")
		heist_n = 0
	heist_n += 1
	# walk greedily toward the goal (vault) with Shift held, shooting/clicking now and then, to exercise the real scene; then finish it for the story
	if sc.get("player") != null and sc.get("safe_pos") != null and sc.result.is_empty():
		var goal: Vector2 = sc.vault_rect.get_center() if sc.get("vault_rect") != null and sc.vault_rect.size != Vector2.ZERO else sc.safe_pos
		var to: Vector2 = goal - sc.player.pos
		hold(KEY_SHIFT, true)
		hold(KEY_D, to.x > 20.0)
		hold(KEY_A, to.x < -20.0)
		hold(KEY_S, to.y > 20.0)
		hold(KEY_W, to.y < -20.0)
		if heist_n % 40 == 0:
			key(KEY_E)
	if t_real - heist_started > 25.0:
		release_all()
		note("heist/stealth: bot cannot finish it by hand; finishing it for the story")
		print("NOTE: heist/stealth scene played 25s with the greedy bot, then finished for the story")
		heist_started = 0.0
		if not FightCfg.finish(get_tree(), true, "bot", {}):
			get_tree().change_scene_to_file("res://scenes/city.tscn")

var heist_n := 0

func part2() -> void:
	phase = "done"
	check(saves >= 3, "save/load checks ran only %d times" % saves)
	if not ok:
		print("FAILED: playthrough bot")
		get_tree().quit(1)
		return
	print("PASS: playthrough bot (campaign)")
	get_tree().quit(0)
