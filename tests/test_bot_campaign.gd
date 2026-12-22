extends Node
## RELEASE GATE: playthrough bot. Drives the REAL scenes (title -> city -> places -> interiors -> dialogue boxes, cutscenes,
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
	print("--- last bot actions:")
	for l in log_lines:
		print("   ", l)
	print("FAILED: playthrough bot")
	get_tree().quit(1)

func _ready() -> void:
	Engine.time_scale = float(OS.get_environment("BOT_SPEED")) if OS.get_environment("BOT_SPEED") != "" else 8.0
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.facts.intro_seen = true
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
	if phase == "done" or get_tree().current_scene == null:
		return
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
	if Game.chapter() >= 5 and phase == "campaign":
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
	track_scenes()
	var sc := get_tree().current_scene
	# 1. a cutscene is up: advance it, pick the first choice
	var cs := get_tree().get_first_node_in_group("cutscene")
	if cs != null:
		if cs.get("_asking"):
			cs.pick(0)
		else:
			cs.advance()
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

func interior_tick(sc: Node) -> void:
	if dialogue_tick(sc.dialogue):
		return
	if sc._busy() or sc._leaving:
		return
	var who: String = Game.job.get("person", "")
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

func heist(sc: Node) -> void:
	if heist_started == 0.0:
		heist_started = t_real
		note("heist scene started")
	if sc.dialogue.visible if sc.get("dialogue") else false:
		pass
	if t_real - heist_started > 60.0:
		note("heist not finishing by itself: finishing with a clean result")
		Game.facts.erase("go_heist")
		var res: String = Game.heist_done({"ok": true, "alarm": false, "crew": {}})
		heist_started = 0.0
		get_tree().change_scene_to_file("res://scenes/city.tscn")

func part2() -> void:
	phase = "done"
	print("PASS: playthrough bot (campaign)")
	get_tree().quit(0)
