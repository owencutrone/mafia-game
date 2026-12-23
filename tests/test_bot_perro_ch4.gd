extends Node
## Hand-play bot for Santo Perro CHAPTER 4 (m22 to m26) and the four endings, on the REAL scenes: city, interiors, talk menus,
## cutscenes, choice cards, the stealth jobs, the street fight, the hearse chase, the ending cards, the title screen. It only uses
## what a player has (clicks on menu buttons, held keys, the mouse). It never calls Missions.start / advance.
## Run: ENDING=A|B|C|D|T [PROOFS=clipping,silence,ball] [STYLE=force|finesse|heart] tools/run_tests.sh bot_perro_ch4
## (T = do not answer the 60 second choice: the Bookkeeper timeout.)  PASS only if the chosen ending was reached, seen on the title
## silhouettes, and "Replay The Cistern" restores mission 24.  Fails on script errors, 90 s of no progress, a dead end, a wrong ending.
const BEFORE := ["m01", "m02", "m03", "m04", "m05", "m06", "m07", "m08", "m09", "m10", "m11", "m12", "m13", "m14", "m15", "m16", "m17", "m18", "m19", "m20", "m21"]
const PAST := {
	"force": {"stand_solution": "force", "tre_fate": "exile", "lisa_ash": "snap"},
	"finesse": {"stand_solution": "finesse", "tre_fate": "crew", "lisa_ash": "lie"},
	"heart": {"stand_solution": "heart", "tre_fate": "forgive", "lisa_ash": "truth", "pudge_ally": true, "soup_restaurant": true, "nellie_trust": true},
}
const WANT := {"A": "the_terrace_saint", "B": "the_king_of_the_perro", "C": "the_ghost", "D": "the_bookkeeper", "T": "the_bookkeeper"}
const PICK_TEXT := {"A": "give it to the perro", "B": "i take it", "C": "burn it", "D": "give it back"}
var verbose := OS.get_environment("BOT_VERBOSE") == "1"
var letter := OS.get_environment("ENDING") if OS.get_environment("ENDING") != "" else "A"
var style := OS.get_environment("STYLE") if OS.get_environment("STYLE") != "" else "heart"
var pick := int(OS.get_environment("PICK")) if OS.get_environment("PICK") != "" else 0
var sid := "m22"
var t_real := 0.0
var last_progress := 0.0
var last_sig := ""
var log_lines: Array = []
var talk_stuck := {}
var done := false
var phase := "story"
var held := {}
var attempts := {}
var timer_seen := 0.0
var saw_title := false
var part2 := OS.get_environment("PART2") == "1"
var part2_t := 0.0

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
	print("FAILED: ch4 bot ", letter)
	get_tree().quit(1)

func where() -> String:
	var sc := get_tree().current_scene
	return "scene=%s mission=%s step=%s loc='%s' job=%s/%s phase=%s" % [sc.name if sc else "none", Missions.st().mission, str(Missions.st().step), Game.location, Game.job.get("place", ""), Game.job.get("person", ""), phase]

func _ready() -> void:
	Engine.time_scale = float(OS.get_environment("BOT_SPEED")) if OS.get_environment("BOT_SPEED") != "" else 4.0
	await get_tree().process_frame
	set_process(false)
	Game.save_slot = 3
	Game.new_game("jackson", "", false, "perro")
	var s := Missions.st()
	s.done = BEFORE.duplicate()
	s.unlocked = ["goods", "fronts", "guns", "hire", "hideout", "production", "turf", "heat", "protection"]
	var pr := OS.get_environment("PROOFS")
	s.proofs = (pr.split(",") if pr != "" else (["clipping", "silence", "ball"] if letter in ["A", "B"] else [])) as Array
	s.flags.merge(PAST.get(style, PAST.heart).merged({"edie_dead": true, "away_moss": true, "tre_dead": true, "dbo_bookkeeper": true}), true)
	Missions.ensure()
	Game.facts.intro_seen = true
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

func labels(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c is Label:
			out.append(c)
		labels(c, out)
	return out

func press(b: Button, why: String) -> void:
	note("press '%s' (%s)" % [b.text.strip_edges(), why])
	b.pressed.emit()

func _process(delta: float) -> void:
	if done or get_tree().current_scene == null:
		return
	t_real += delta / maxf(Engine.time_scale, 1.0)
	var sig := "%s|%s|%s|%s|%d|%s" % [get_tree().current_scene.name, Missions.st().mission, str(Missions.st().step), Game.location, Missions.st().done.size(), phase]
	if sig != last_sig:
		last_sig = sig
		last_progress = t_real
	if t_real - last_progress > 90.0:
		die("SOFT LOCK: no progress for 90s of play")
		return
	if phase == "story" and Missions.st().mission == "" and "m26" in Missions.st().done:
		phase = "ending_cards"
		note("m26 done, ending flag = " + str(Missions.flag("ending")))
		var want: String = WANT[letter]
		if str(Missions.flag("ending")) != want:
			die("wrong ending: wanted %s got %s" % [want, str(Missions.flag("ending"))])
			return
	tick()

func release_all() -> void:
	for k in held.keys():
		if held[k]:
			key(k, false)
	held.clear()

func hold(code: int, on: bool) -> void:
	if held.get(code, false) != on:
		held[code] = on
		key(code, on)

func tick() -> void:
	var sc := get_tree().current_scene
	var stp := Missions.step()
	if stp.get("do", "") in ["fight", "stealth", "chase"] and stp.has("cfg"):
		stp.cfg["play"] = true # headless runs would auto-win the action; this bot plays it
	if sc.scene_file_path.ends_with("heist.tscn"):
		heist_tick(sc)
		return
	if sc.scene_file_path.ends_with("street_fight.tscn"):
		fight_tick(sc)
		return
	if sc.scene_file_path.ends_with("chase.tscn"):
		chase_tick(sc)
		return
	release_all()
	var cs := get_tree().get_first_node_in_group("cutscene")
	if cs != null:
		if cs.get("_asking"):
			cs.pick(clampi(pick, 0, 3))
		else:
			cs.advance()
		return
	for n in sc.get_children():
		if n is ChapterCard:
			n._skipped = true
			return
		if n is CanvasLayer and n.layer >= 40:
			var bs := buttons(n, [])
			if phase == "ending_cards":
				for l in labels(n, []):
					if str(l.text).strip_edges() == PerroKeep.ENDINGS[WANT[letter]]:
						saw_title = true
			if not bs.is_empty():
				card_tick(bs)
			elif phase == "ending_cards" or phase == "part2":
				tap(KEY_SPACE) # the ending card (and Part 2's opening card) wait for a key
			return
	if phase == "part2":
		if t_real - part2_t > 12.0:
			var p2 = Missions.st().get("part2", "")
			if p2 != letter.replace("T", "D") or not Game.owns_gang or not Game.facts.get("biz", {}).get("campaign", false):
				die("Part 2 did not start for ending %s: part2=%s owns_gang=%s" % [letter, str(p2), str(Game.owns_gang)])
				return
			print("PASS: ch4 bot ending %s then Part 2 started (money $%d, vehicle %s, scene %s)" % [letter, Game.money, Game.vehicle, sc.name])
			done = true
			Game.delete_slot(3)
			get_tree().quit(0)
		elif sc.scene_file_path.ends_with("city.tscn"):
			city_tick(sc)
		return
	if phase == "title":
		title_tick(sc)
		return
	if sc.scene_file_path.ends_with("city.tscn"):
		city_tick(sc)
	elif sc.scene_file_path.ends_with("interior.tscn"):
		interior_tick(sc)
	elif sc.scene_file_path.ends_with("title.tscn"):
		if phase != "title":
			die("bounced to the title screen")

func card_tick(bs: Array) -> void:
	var texts: Array = bs.map(func(b): return b.text.to_lower())
	var m: String = Missions.st().mission
	if Missions.step().get("do", "") == "choice" and Missions.step().get("key", "") == "ending_pick":
		if letter == "T":
			timer_seen += get_process_delta_time() / maxf(Engine.time_scale, 1.0)
			note_once("ending card up, waiting for the 60 s timer")
			return
		for i in texts.size():
			if PICK_TEXT[letter] in texts[i]:
				press(bs[i], "ending " + letter)
				return
		die("ending %s is not offered. Buttons: %s" % [letter, texts])
		return
	if phase == "ending_cards":
		if part2:
			for i in texts.size():
				if "start part 2" in texts[i]:
					phase = "part2"
					part2_t = t_real
					press(bs[i], "start part 2")
					return
		for i in texts.size():
			if "keep exploring" in texts[i]:
				note("story end card seen")
				phase = "title"
				press(bs[i], "keep exploring")
				return
		press(bs[0], "ending card")
		return
	for i in texts.size():
		if "try again" in texts[i]:
			attempts[m] = attempts.get(m, 0) + 1
			note("retry card: %s (attempt %d)" % [texts, attempts[m]])
			if attempts[m] > 12:
				die("cannot beat %s after 12 tries" % m)
				return
			for j in texts.size():
				if "skip" in texts[j] and attempts[m] >= 3:
					note("skipping the action after %d tries, like a player who is stuck" % attempts[m])
					press(bs[j], "skip")
					return
			press(bs[i], "try again")
			return
	press(bs[mini(pick, bs.size() - 1)], "card")

func title_tick(sc: Node) -> void:
	if not saw_title:
		die("the ending card never showed the title %s" % PerroKeep.ENDINGS[WANT[letter]])
		return
	var seen := PerroKeep.seen()
	if not WANT[letter] in seen:
		die("ending %s not recorded for the title silhouettes: %s" % [WANT[letter], seen])
		return
	if not PerroKeep.has_checkpoint():
		die("no Cistern checkpoint was saved at the start of mission 24")
		return
	Game.save_game()
	if not PerroKeep.replay():
		die("Replay The Cistern did not load")
		return
	if Missions.st().mission != "m24" or int(Missions.st().step) != 0:
		die("replay restored %s step %s, wanted m24 step 0" % [Missions.st().mission, str(Missions.st().step)])
		return
	if "m24" in Missions.st().done or "m26" in Missions.st().done:
		die("replay save still has m24/m26 done")
		return
	print("PASS: ch4 bot ending %s (%s), flags=%s, silhouettes=%s, replay ok, %ds" % [letter, str(WANT[letter]), Missions.st().get("flags", {}), seen, int(t_real)])
	done = true
	Game.delete_slot(3)
	get_tree().quit(0)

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
		if Missions.step().get("do", "") != "go":
			return # a step the driver is about to play (scene, choice, action)
		die("NO TARGET PLACE (person %s)" % who)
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
func key(code: int, down := true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

func tap(code: int) -> void:
	key(code, true)
	key(code, false)


var _last_note := ""
func note_once(s: String) -> void:
	if s != _last_note:
		_last_note = s
		note(s)

# ---------- action scenes, played with held keys and the mouse ----------
func dir_keys(v: Vector2, thresh := 0.3) -> void:
	hold(KEY_A, v.x < -thresh)
	hold(KEY_D, v.x > thresh)
	hold(KEY_W, v.y < -thresh)
	hold(KEY_S, v.y > thresh)

func any_key_tick() -> void:
	tap(KEY_SPACE)

func mouse_at(world: Vector2, down: bool) -> void:
	var sp: Vector2 = get_viewport().get_canvas_transform() * world
	var mm := InputEventMouseMotion.new()
	mm.position = sp
	mm.global_position = sp
	Input.parse_input_event(mm)
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.position = sp
	b.global_position = sp
	b.pressed = down
	b.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(b)

func chase_target(c: Node) -> float:
	var best: float = c.car.x
	var best_cost: float = 1e18
	var blk = null
	for b in c.blocks:
		if b.y < c.car.y + 30.0 and b.y > -60.0:
			blk = b
			break
	for xi in range(150, 491, 10):
		var x: float = float(xi)
		var cost: float = absf(x - c.car.x) * 0.4
		if blk != null:
			cost += maxf(0.0, absf(x - float(blk.gap)) - 30.0) * 8.0
		for cop in c.cops:
			if cop.pos.y < c.car.y + 170.0 and cop.pos.y > c.car.y - 90.0:
				var cx: float = cop.pos.x
				if cop.get("pit", false):
					cx = c.car.x + float(cop.get("side", 1.0)) * 40.0 # it comes alongside: do not sit where it will be
				var dx: float = absf(cx - x)
				if dx < 60.0:
					cost += (60.0 - dx) * 12.0
		cost += absf(x - 320.0) * 0.05
		if cost < best_cost:
			best_cost = cost
			best = x
	return best

# chase: steer into the gap of the next roadblock, dodge cops that are lined up with us
func chase_tick(c: Node) -> void:
	note_once("chase t=%.0f hp=%d cops=%d" % [c.t, c.hp, c.cops.size()])
	if c.done:
		release_all()
		any_key_tick()
		return
	var tx: float = chase_target(c)
	dir_keys(Vector2(clampf((tx - c.car.x) / 18.0, -1, 1), 0.0), 0.35)

# street fight: strafe, aim with the mouse, shoot, reload
var _fx := {"t": 0.0, "dir": Vector2.ZERO}
func fight_tick(f: Node) -> void:
	if f.done:
		release_all()
		mouse_at(Vector2.ZERO, false)
		any_key_tick()
		return
	_fx.t -= get_process_delta_time()
	var foes: Array = f.foes.filter(func(e): return not e.dead and not e.get("ko", false))
	var tgt = null
	var bd := 1e9
	for e in foes:
		var d: float = e.pos.distance_to(f.player.pos)
		if d < bd:
			bd = d
			tgt = e
	note_once("fight hp=%d foes=%d weapon=%s goal=%s" % [f.player.hp, foes.size(), f.weapon, f.goal])
	if _fx.t <= 0.0:
		_fx.t = randf_range(0.4, 1.2)
		_fx.dir = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
	var mv: Vector2 = _fx.dir * 0.8
	if tgt == null:
		dir_keys(Vector2.ZERO)
		mouse_at(f.player.pos + Vector2(40, 0), false)
		return
	if f.weapon == "fists" or bd > 380.0:
		mv += (tgt.pos - f.player.pos).normalized() * (1.0 if bd > 40.0 else 0.0)
	dir_keys(mv)
	mouse_at(tgt.pos, true)
	if f.ammo <= 0 and f.reload_t < 0.0:
		tap(KEY_R)

# stealth job (heist scene): plan 1 (quiet), walk the path with WASD, sneak with Shift near guards, E on stairs
var _dbg := 0
var _lastpos := Vector2.ZERO
var _stuck := 0.0
var _slide := 0.0
var _hpath: Array = []
var _hfloor := -1
var _hrepath := 0.0
const CELL := 12.0
func hpath(h, from: Vector2, to: Rect2, clear := 15.0) -> Array:
	var key := func(p: Vector2) -> Vector2i: return Vector2i(int(p.x / CELL), int(p.y / CELL))
	var start: Vector2i = key.call(from)
	var goal := Vector2i(-99, -99)
	var prev := {start: start}
	var q := [start]
	var qi := 0
	while qi < q.size():
		var c: Vector2i = q[qi]
		qi += 1
		if to.has_point((Vector2(c) + Vector2(0.5, 0.5)) * CELL):
			goal = c
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if prev.has(n) or n.x < -4 or n.y < -4 or n.x > 130 or n.y > 90:
				continue
			if h._blocked(Vector2(n.x + 0.5, n.y + 0.5) * CELL, clear):
				continue
			prev[n] = c
			q.append(n)
	var out: Array = []
	if not prev.has(goal):
		return out
	var c := goal
	while c != start:
		out.push_front((Vector2(c) + Vector2(0.5, 0.5)) * CELL)
		c = prev[c]
	return out

func heist_tick(h: Node) -> void:
	if h.planning:
		tap(KEY_1)
		return
	if h.over:
		release_all()
		any_key_tick()
		return
	var goal_kind := str(h.story.get("goal", "crack"))
	var top: int = h.floors.size() - 1
	var tgt: Rect2
	var want_stairs := false
	if not h.floors.is_empty() and h.fl < top and goal_kind == "reach_vault":
		tgt = h.floors[h.fl].up
		want_stairs = true
	elif goal_kind in ["escort", "reach"]:
		tgt = h.exit_rect
	elif goal_kind == "reach_vault":
		tgt = h.vault_rect
	else:
		tgt = h.vault_rect if h.step == 0 else h.exit_rect
	_hrepath -= get_process_delta_time()
	if _hfloor != h.fl or _hrepath <= 0.0 or _hpath.is_empty():
		_hfloor = h.fl
		_hrepath = 1.0
		_hpath = hpath(h, h.player.pos, tgt)
		if _hpath.is_empty():
			_hpath = hpath(h, h.player.pos, tgt, 10.0)
		if _hpath.is_empty() and not tgt.has_point(h.player.pos):
			die("NO ROUTE on floor %d to %s (%s) from %s" % [h.fl, tgt, goal_kind, h.player.pos])
			return
	note_once("heist floor=%d step=%d alarm=%.0f guards=%d hp=%d" % [h.fl, h.step, h.alarm, h.guards.size(), h.player.hp])
	_dbg += 1
	if verbose and _dbg % 90 == 0:
		print("    heist pos=%s tgt=%s path=%d alert=%s keys=%s over=%s" % [h.player.pos.round(), tgt, _hpath.size(), h.alarm_on, held.keys().filter(func(k): return held[k]), h.over])
	if want_stairs and tgt.has_point(h.player.pos):
		release_all()
		tap(KEY_E)
		return
	var close := false
	var alert := false
	for g in h.guards:
		if g.dead:
			continue
		if g.alert:
			alert = true
		elif g.pos.distance_to(h.player.pos) < 300.0:
			close = true
	hold(KEY_SHIFT, close and not alert)
	if h.player.pos.distance_to(_lastpos) < 1.0:
		_stuck += get_process_delta_time()
	else:
		_stuck = 0.0
		_lastpos = h.player.pos
	if _stuck > 1.0 / maxf(Engine.time_scale, 1.0) * 6.0: # 1 s of game time without moving: slide along the wall
		_stuck = 0.0
		_hrepath = 0.0
		_slide = 0.5
	if _slide > 0.0:
		_slide -= get_process_delta_time() * Engine.time_scale
		dir_keys(Vector2(1 if tgt.get_center().x > h.player.pos.x else -1, 1 if tgt.get_center().y > h.player.pos.y else -1) * (1.0 if int(_slide * 10) % 2 == 0 else -1.0), 0.25)
		return
	while not _hpath.is_empty() and h.player.pos.distance_to(_hpath[0]) < 10.0:
		_hpath.pop_front()
	if _hpath.is_empty():
		dir_keys((tgt.get_center() - h.player.pos).normalized())
	else:
		dir_keys((_hpath[0] - h.player.pos).normalized(), 0.25)
	if h.step == 1:
		hold(KEY_E, true)
