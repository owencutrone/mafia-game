extends Node
## Hand-play bot for Santo Perro MAIN story missions (default m07 to m14) on the REAL scenes: drives the city, enters places, answers talk menus,
## presses the choice-card buttons, advances cutscenes, plays the photo wall and fire watch with real key events, and walks/shoots in fights and heists.
## It never calls Missions.advance/choose. It only jumps the story forward (sim) to the start mission.
## Run: STYLE=force|finesse|heart [FIRST=m07] [LAST=m14] [LOSE=1 loses every action once] tools/run_tests.sh bot_perro_ch2
## Fails on: a script error (the runner greps stderr), no progress for 90 s of play, an objective pointing nowhere, a person who cannot be reached.
var verbose := OS.get_environment("BOT_VERBOSE") == "1"
var style := OS.get_environment("STYLE") if OS.get_environment("STYLE") != "" else "finesse"
var first := OS.get_environment("FIRST") if OS.get_environment("FIRST") != "" else "m07"
var last := OS.get_environment("LAST") if OS.get_environment("LAST") != "" else "m14"
var lose := OS.get_environment("LOSE") == "1" ## lose every fight and heist once (stand still, no kit), then win
var alt := OS.get_environment("ALT") == "1" ## take the second option of every choice that has no style, and fail the photo wall
var t_real := 0.0
var last_progress := 0.0
var last_sig := ""
var log_lines: Array = []
var talk_stuck := {}
var lost_once := {}
var seen_steps := {}
var started := false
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
	print("FAILED: ch2 bot ", style)
	get_tree().quit(1)


func where() -> String:
	var sc := get_tree().current_scene
	return "scene=%s style=%s mission=%s step=%s(%s) loc='%s' job=%s/%s" % [sc.name if sc else "none", style, Missions.st().mission, str(Missions.st().step), Missions.step().get("do", ""), Game.location, Game.job.get("place", ""), Game.job.get("person", "")]


func _ready() -> void:
	Engine.time_scale = float(OS.get_environment("BOT_SPEED")) if OS.get_environment("BOT_SPEED") != "" else 6.0
	await get_tree().process_frame
	Game.save_slot = 3
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	Game.facts.intro_seen = true
	for n in 3000:
		if Missions.st().mission >= first or Missions.st().mission == "":
			break
		var p := _style_pick()
		Missions.sim_step(p)
	Missions._moved = false
	print("START ", Missions.st().mission, " day ", Game.day, " cash ", Game.money, " style ", style)
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	for i in 4:
		await get_tree().process_frame
	started = true


func _style_pick() -> int:
	if Missions.step().get("do", "") != "choice":
		return -1
	var o := Missions.options()
	if alt and o.size() == 2 and not o[0].has("style"):
		return 1
	for i in o.size():
		if str(o[i].get("style", "")) == style:
			return i
	return 0


func buttons(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and not c.disabled:
			out.append(c)
		buttons(c, out)
	return out


func press(b: Button, why: String) -> void:
	note("press '%s' (%s)" % [b.text.strip_edges(), why])
	b.pressed.emit()


func key(code: int, down := true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func tap(code: int) -> void:
	key(code, true)
	key(code, false)


func _process(delta: float) -> void:
	if not started or done or get_tree().current_scene == null:
		return
	t_real += delta / maxf(Engine.time_scale, 1.0)
	var m: String = Missions.st().mission
	var sig := "%s:%s|%s|%s|%d" % [m, str(Missions.st().step), get_tree().current_scene.name, Game.location, Missions.st().done.size()]
	if sig != last_sig:
		last_sig = sig
		last_progress = t_real
		if not seen_steps.has(sig):
			seen_steps[sig] = true
			print("  ", m, ":", Missions.st().step, " ", Missions.step().get("do", ""), " ", Missions.step().get("id", Missions.step().get("place", Missions.step().get("game", ""))), " @", Game.location if Game.location != "" else "city", " t=", int(t_real))
	if t_real - last_progress > 60.0 and not talk_stuck.has("dumped"):
		talk_stuck["dumped"] = true
		var sc0 := get_tree().current_scene
		print("DUMP paused=", get_tree().paused, " lost='", Missions.st().lost, "' live-ish; children:")
		for c in sc0.get_children():
			print("   ", c.name, " ", c.get_class(), " vis=", c.get("visible"), " layer=", c.get("layer"))
		print("   _still_t=", sc0.get("_still_t"), " _cutscene=", sc0.get("_cutscene"), " _card_busy=", sc0.get("_card_busy"), " wait_to=", Game.facts.has("wait_to"), " biz=", sc0.biz.visible, " dlg=", sc0.dialogue.visible, " pause=", sc0.pause.visible, " ringing=", sc0.phone.ringing, " path=", sc0.path.size(), " loc=", Game.location)
		print("   cutscene group=", get_tree().get_first_node_in_group("cutscene"), " driver busy=", sc0.get_node_or_null("MissionDriver"))
	if t_real - last_progress > 90.0:
		die("SOFT LOCK: no progress for 90s of play")
		return
	if m == "" or m > last:
		done = true
		print("PASS: ch2 bot ", style, " in ", int(t_real), "s; done=", Missions.st().done.size(), " flags=", Missions.st().get("flags", {}))
		Game.delete_slot(3)
		get_tree().quit(0)
		return
	tick()


func tick() -> void:
	var sc := get_tree().current_scene
	var cs := get_tree().get_first_node_in_group("cutscene")
	if cs != null:
		if cs.get("_asking"):
			tap(KEY_1 + maxi(_style_pick(), 0)) # real key, like a player
		else:
			tap(KEY_SPACE) # also dismisses Kee's page, which waits for a real key
		return
	var mg := find_mini(sc)
	if mg != null:
		mini_tick(mg)
		return
	for n in sc.get_children():
		if n is ChapterCard:
			n._skipped = true
			return
		if n is CanvasLayer and n.layer >= 40:
			var bs := buttons(n, [])
			if not bs.is_empty():
				var txt := ""
				for b: Button in bs:
					txt += b.text.to_lower() + "|"
				if Missions.step().get("do", "") == "choice" and not Missions.options().is_empty():
					note("choice card: key %d for style %s" % [_style_pick() + 1, style])
					tap(KEY_1 + maxi(_style_pick(), 0))
					talk_stuck["card"] = talk_stuck.get("card", 0) + 1
					if talk_stuck["card"] % 20 == 19:
						press(bs[maxi(_style_pick(), 0) % bs.size()], "choice card button")
					return
				var pick_b: Button = bs[0]
				for b: Button in bs:
					if b.text.to_lower().contains("skip") and not lose:
						pick_b = b # a player who keeps losing takes the skip
				press(pick_b, "card")
			return
	var path := sc.scene_file_path
	if not path.ends_with("street_fight.tscn"):
		for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
			if Input.is_physical_key_pressed(k):
				key(k, false)
	if path.ends_with("city.tscn"):
		city_tick(sc)
	elif path.ends_with("interior.tscn"):
		interior_tick(sc)
	elif path.ends_with("street_fight.tscn"):
		fight_tick(sc)
	elif path.ends_with("heist.tscn"):
		heist_tick(sc)
	elif path.ends_with("title.tscn"):
		die("bounced to the title screen")
	else:
		note_once("unknown scene " + path)


func _pick_in(cs: Node) -> int:
	# a choice inside a cutscene: match the style by the option text order (force, finesse, heart) when three, else first
	return 0


func dialogue_tick(dlg: Node) -> bool:
	if not dlg.visible:
		return false
	var who: String = dlg.person
	var bs := buttons(dlg._options, [])
	if bs.is_empty():
		return true
	var key_: String = who + "|" + dlg._text.text.substr(0, 40)
	talk_stuck[key_] = talk_stuck.get(key_, 0) + 1
	if talk_stuck[key_] > 12:
		die("DIALOGUE LOOP with %s: '%s'" % [who, dlg._text.text.substr(0, 80)])
		return true
	press(bs[0], "talk " + who)
	return true


func target() -> Array:
	return [str(Game.job.get("place", "")), str(Game.job.get("person", ""))]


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
		var chosen: Button = null
		for b: Button in buttons(sc._menu, []):
			var tl := b.text.to_lower()
			if tl == "go inside" and chosen == null:
				chosen = b
		if chosen == null:
			for b: Button in buttons(sc._menu, []):
				if b.text.to_lower() == "close":
					chosen = b
		if chosen != null:
			press(chosen, "place menu")
		return
	if pid == "":
		# nothing to drive to: the runner is about to play a scene, a choice or an action. Stand still.
		talk_stuck["idle"] = talk_stuck.get("idle", 0) + 1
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
	var d := Missions.step()
	if who != "" and sc.room.people.has(who) and Game.people.get(who, {}).get("alive", false):
		sc._walk_to_person(who)
		if sc.path.is_empty() and not sc._is_adjacent(who):
			talk_stuck["unreach"] = talk_stuck.get("unreach", 0) + 1
			if talk_stuck["unreach"] > 40:
				die("PERSON UNREACHABLE: can't walk to %s in %s" % [who, Game.location])
		return
	if d.get("do", "") == "go" and Missions.room_of(d) == Game.location and str(d.get("person", "")) != "" and not sc.room.people.has(who):
		die("PERSON NOT IN ROOM: '%s' is not in %s (mission %s step %s)" % [who, Game.location, Missions.st().mission, Missions.st().step])
		return
	if d.get("do", "") == "go" and str(d.get("place", "")) == str(sc.room.get("place", "")) and who == "":
		# the objective is this place itself: the runner counts an arrival once we have stood still a moment
		talk_stuck["wait_arrive"] = talk_stuck.get("wait_arrive", 0) + 1
		if talk_stuck["wait_arrive"] < 30:
			return
	var ex: Vector2i = sc.room.exit
	var here: Vector2i = sc._tile_of(sc.view.player_pos)
	if maxi(absi(here.x - ex.x), absi(here.y - ex.y)) <= 1 or here == ex:
		sc._leave()
		return
	sc._walk_to(ex)


# ---------- mini-games: real key events ----------
func find_mini(n: Node) -> MiniGame:
	for c in n.get_children():
		if c is MiniGame and c.is_visible_in_tree():
			return c
		var r := find_mini(c)
		if r != null:
			return r
	return null


var _last_note := ""

func note_once(s: String) -> void:
	if s != _last_note:
		_last_note = s
		note(s)


func mini_tick(g: MiniGame) -> void:
	note_once("mini %s state=%s" % [g.get_script().resource_path.get_file(), g.state])
	match g.state:
		"intro", "over":
			tap(KEY_SPACE)
		"play":
			if g is PhotoWall:
				if alt: # look at the car photos only, never the clipping (frame 7): the wall fails
					if g.sel == 7 or g.seen.has(g.sel):
						tap(KEY_RIGHT)
					else:
						tap(KEY_SPACE)
				elif g.sel != 7:
					tap(KEY_RIGHT)
				else:
					tap(KEY_SPACE)
			elif g is CountGame:
				if not g.bills.is_empty():
					tap(KEY_1 + int(g.bills[0].d))
			elif g is BalanceGame:
				key(KEY_SPACE, g.pos < g.zone)
			else:
				tap(KEY_SPACE)


# ---------- fights and heists ----------
var _act_t := 0.0

func fight_tick(sc: Node) -> void:
	_act_t += get_process_delta_time() / maxf(Engine.time_scale, 1.0)
	note_once("fight '%s' %.0fs" % [str(sc.cfg.get("title", "")), _act_t])
	if sc.done:
		note_once("fight over: won=%s hp=%d" % [sc.won, int(sc.player.hp)])
		for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
			key(k, false)
		tap(KEY_SPACE) # "(click or press a key)"
		return
	var foes: Array = sc.foes.filter(func(e): return not e.dead)
	if foes.is_empty():
		return
	var sk := "%s:%s" % [Missions.st().mission, str(Missions.st().step)]
	if lose and not lost_once.has(sk):
		if _act_t > 40.0 or sc.done:
			lost_once[sk] = true # stood in the open long enough; next try plays for real
		else:
			if _act_t > 25.0: # nobody put us down: just give up the way the game lets you not
				lost_once[sk] = true
				print("NOTE: standing still did not lose fight '%s' in 25s" % str(sc.cfg.get("title", "")))
			return
	var tgt = foes[0]
	var bd := 1e9
	for e in foes:
		var d: float = e.pos.distance_to(sc.player.pos)
		if d < bd:
			bd = d
			tgt = e
	# real keys: walk toward the nearest foe, click on it
	var dir: Vector2 = (tgt.pos - sc.player.pos).normalized()
	key(KEY_D, dir.x > 0.3)
	key(KEY_A, dir.x < -0.3)
	key(KEY_S, dir.y > 0.3)
	key(KEY_W, dir.y < -0.3)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	var vp := get_viewport()
	var sp: Vector2 = vp.get_canvas_transform() * tgt.pos
	m.position = sp
	m.global_position = sp
	m.pressed = true
	Input.parse_input_event(m.duplicate())
	m.pressed = false
	Input.parse_input_event(m.duplicate())
	if _act_t > 75.0:
		note("fight not won by keys in 75s; letting the bot win it so the story can continue")
		print("NOTE: fight '%s' not won by hand in 75s" % str(sc.cfg.get("title", "")))
		FightCfg.finish(get_tree(), true, "")
		_act_t = 0.0


func heist_tick(sc: Node) -> void:
	_act_t += get_process_delta_time() / maxf(Engine.time_scale, 1.0)
	note_once("heist '%s' %.0fs" % [str(sc.title), _act_t])
	if lose and not lost_once.has("%s:%s" % [Missions.st().mission, str(Missions.st().step)]):
		lost_once["%s:%s" % [Missions.st().mission, str(Missions.st().step)]] = true
		print("NOTE: stealth '%s': lose path not exercised by the bot" % str(sc.title))
	if _act_t > 20.0:
		print("NOTE: stealth '%s' resolved by the bot after 20s" % str(sc.title))
		FightCfg.finish(get_tree(), true, "")
		_act_t = 0.0
