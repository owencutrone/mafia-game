extends Node
## Santo Perro chapter 2 (content/perro/m07 to m14): every file is valid, and chapters 1 and 2 play start to finish through the
## real runner with all-Force, all-Finesse, all-Heart and random picks, saving and loading at every step and losing every action once.
## Then the photo wall by keyboard, and the fire's silence. Run: tools/run_tests.sh perro_ch2
const IDS := ["m07", "m08", "m09", "m10", "m11", "m12", "m13", "m14"]
const KEYS := ["gianni_solution", "klein_solution", "garage_solution", "marquee_deal", "elena_answer", "nellie_solution", "edie_move", "eulogy"]
const VALUES := {"garage_solution": {"force": "kill", "finesse": "maim", "heart": "let_go"}, "marquee_deal": {"force": "refuse", "finesse": "lie", "heart": "take"}}
var ok := true


func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.save_slot = 3
	_files()
	for style in ["force", "finesse", "heart"]:
		_check_story(style, _play(style))
	for i in 12:
		_play("random")
	_repast()
	await _photo_wall()
	await _fire()
	Game.delete_slot(3)
	print("PERRO CHAPTER 2 TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


## Walking into the Repast, everybody the mission sends you to is already standing there; and Edie's kitchen is gone.
func _repast() -> void:
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	check(Missions.interior_of("edie", "edie_kitchen") == "edie_kitchen", "Edie's kitchen is open before the fire")
	for n in 2000:
		if Missions.st().mission == "m14" and Missions.step().do == "go":
			break
		Missions.sim_step(0)
	var room: Dictionary = Interiors.ROOMS.funeral_home.duplicate()
	room.people = Schedule.people_in("funeral_home", Game)
	Missions.place_people(room, "funeral_home")
	var spots := {}
	for id in ["dice", "kee", "rayray", "soup", "moss"]:
		check(room.people.has(id), "%s is at the Repast" % id)
		spots[room.people.get(id)] = true
	check(spots.size() == 5, "nobody shares a tile at the Repast")
	check(Missions.interior_of("edie", "edie_kitchen") == "burning_walkup", "Edie's kitchen is gone after the fire")


func _files() -> void:
	Game.new_game("jackson", "", false, "perro")
	for id in IDS:
		var m := Missions.mission(id)
		check(not m.is_empty(), "%s exists" % id)
		check(Missions.problems(m).is_empty(), "%s: %s" % [id, Missions.problems(m)])
		var used: Array = m.steps.filter(func(s): return s.do == "scene").map(func(s): return s.id)
		for s: String in m.scenes:
			check(s in used, "%s never shows the scene %s" % [id, s])
			for sh: Dictionary in m.scenes[s]:
				check(not sh.has("say") or str(sh.get("text", "")).strip_edges() != "", "%s %s has an empty line" % [id, s])
				check(not sh.has("say") or sh.say in ["", "you"] or Game.PEOPLE.has(sh.say), "%s %s: nobody called %s" % [id, s, sh.get("say", "")])
				check(not sh.has("sfx") or Audio.has_method(str(sh.sfx)), "%s %s: no sound %s" % [id, s, sh.get("sfx", "")])
				check(not sh.has("place") or sh.place in CutStage.PLACES, "%s %s: no backdrop %s" % [id, s, sh.get("place", "")])
		for d: Dictionary in m.steps:
			if d.do == "stealth":
				check(Interiors.ROOMS.get(d.cfg.room, {}).has("heist"), "%s: no heist room %s" % [id, d.cfg.room])
			if d.do == "mini":
				check(ResourceLoader.exists(Missions.MINI_DIR + str(d.game) + ".gd"), "%s: no mini-game %s" % [id, d.game])
		check(m.steps.any(func(s): return s.do == "choice" and s.options.size() > 1), "%s has a choice" % id)
		check(Perro.leaks(JSON.stringify(m)).is_empty(), "%s names the old family: %s" % [id, Perro.leaks(JSON.stringify(m))])


func _play(style: String) -> Dictionary:
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	var log := {"path": [], "low": Game.money, "fights": 0, "alive_at_supper": false}
	var lost := false
	for n in 1500:
		var id := str(Missions.st().mission)
		if id == "" or id > "m14":
			break
		var d := Missions.step()
		if id in IDS:
			Game.load_game(3) # quit and continue
			Missions.ensure()
			check(JSON.stringify(Missions.step()) == JSON.stringify(d), "%s: same step after loading" % id)
		var pick := -1
		if d.do == "choice" and style != "random":
			for i in Missions.options().size():
				if Missions.options()[i].get("style", "") == style:
					pick = i
			if pick < 0:
				pick = Missions.options().size() - 1 if style == "force" else 0
			if id in IDS:
				log.path.append("%s:%s" % [id, Missions.options()[pick].text])
		if d.do == "go":
			check(Missions.objective().place != "", "%s: the objective points somewhere" % id)
			check(str(d.get("person", "")) == "" or Game.people[d.person].alive, "%s: %s is alive to talk to" % [id, d.get("person", "")])
		if d.do == "scene" and d.id == "arrive":
			log.alive_at_supper = Game.people.edie.alive
		if d.do in ["fight", "stealth"] and not lost:
			lost = true
			Missions.sim_step(-1, false)
			check(Missions.step() == d and str(Missions.st().lost) != "", "%s: a lost %s can be tried again and says why" % [id, d.do])
			continue
		if d.do == "fight" and id in IDS:
			log.fights += 1
		lost = false
		# missing the clipping is a real way to play: random runs do it half the time
		var win: bool = not (str(d.get("game", "")) == "photo_wall" and style == "random" and randf() < 0.5)
		if d.do == "mini" and not win:
			Missions.sim_step(-1, false)
			check(not Missions.flag("proof.clipping") and str(Missions.st().mission) == "m11", "a missed clipping never blocks")
			continue
		Missions.sim_step(pick, win)
		log.low = mini(log.low, Game.money)
	check(IDS.all(func(x): return x in Missions.st().done), "%s run finishes the chapter: done %s, stuck in %s step %d" % [style, Missions.st().done, Missions.st().mission, int(Missions.st().step)])
	check(log.low >= 0, "%s: never below zero cash (%d)" % [style, log.low])
	check(["law", "casino", "nightlife", "carwash", "supply", "deliveries"].all(func(f): return Missions.unlocked(f)), "business opened up step by step")
	check(log.alive_at_supper and not Game.people.edie.alive and Missions.flag("edie_dead"), "Mama Edie is at supper, and gone after the fire")
	check(Game.people.tre.alive, "Tre lives to Chapter 3")
	check(not Missions.flag("biz_closed"), "business opens again after the Repast")
	check("SINCE THE FIRE" in Missions.day_label(), "the day label counts up (%s)" % Missions.day_label())
	return log


func _check_story(style: String, log: Dictionary) -> void:
	print(style, " | cash $", Game.money, " | fights ", log.fights, " | ", " > ".join(log.path))
	for k in KEYS:
		var want: String = VALUES.get(k, {}).get(style, style)
		check(str(Missions.flag(k)) == want, "%s remembered as %s, got %s" % [k, want, Missions.flag(k)])
	check(bool(Missions.flag("lied_to_elena")) == (style == "finesse"), "only the polite lie is a lie")
	check(Missions.flag("proof.clipping"), "the clipping was found")
	check(log.fights >= 6, "every way of playing has real fights")


func _key(node: Node, k: int) -> void:
	var e := InputEventKey.new()
	e.keycode = k as Key
	e.pressed = true
	node._input(e)


## Four wrong frames end it without the clipping; the right one ends it with.
func _photo_wall() -> void:
	for find in [false, true]:
		var layer := CanvasLayer.new()
		add_child(layer)
		var g := PhotoWall.new()
		layer.add_child(g)
		await get_tree().process_frame
		_key(g, KEY_SPACE) # start
		for i in (PhotoWall.CLIP if find else 4):
			if not find:
				_key(g, KEY_SPACE)
				_key(g, KEY_SPACE) # looking twice at the same frame costs nothing
			_key(g, KEY_RIGHT)
		if find:
			_key(g, KEY_SPACE)
		check(g.state == "over" and (g.score >= 0.5) == find, "photo wall: find=%s ends right (%s, %s)" % [find, g.state, g.score])
		layer.queue_free()


## No HUD, no sound, no way for a stray key to cut it short, and everything given back after.
func _fire() -> void:
	var hud := Node.new()
	add_child(hud)
	await FireWatch.play_mission(hud, {"part": "begin"})
	check(get_tree().get_nodes_in_group(FireWatch.GROUP).size() == 1, "a black sheet covers the city")
	var got := [false]
	var go := func():
		await FireWatch.play_mission(hud, {"part": "silence", "secs": 1.0})
		got[0] = true
	go.call()
	await get_tree().process_frame
	await get_tree().process_frame
	check(AudioServer.is_bus_mute(0), "the silence is silent")
	check(get_tree().get_nodes_in_group(FireWatch.GROUP).size() == 1, "still one sheet")
	var w: FireWatch = hud.find_children("*", "FireWatch", true, false)[0]
	_key(w, KEY_ESCAPE)
	_key(w, KEY_SPACE)
	check(not got[0], "keys do not cut it short")
	await get_tree().create_timer(1.5).timeout
	check(got[0], "it ends by itself")
	await get_tree().process_frame
	check(not AudioServer.is_bus_mute(0), "sound comes back")
	hud.queue_free()
