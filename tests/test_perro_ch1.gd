extends Node
## Santo Perro chapter 1 (content/perro/m01 to m06): every file is valid, and the chapter plays start to finish through the
## real runner with all-Force, all-Finesse, all-Heart and random picks, saving and loading at every step and losing every fight once.
## Run: tools/run_tests.sh perro_ch1
const IDS := ["m01", "m02", "m03", "m04", "m05", "m06"]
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
	await _cards()
	Game.delete_slot(3)
	print("PERRO CHAPTER 1 TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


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
		check(m.steps.any(func(s): return s.do == "choice" and s.options.size() > 1), "%s has a choice" % id)
		check(Perro.leaks(JSON.stringify(m)).is_empty(), "%s names the old family: %s" % [id, Perro.leaks(JSON.stringify(m))])


## Plays the chapter. Returns what happened, for the story checks.
func _play(style: String) -> Dictionary:
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	var log := {"path": [], "low": Game.money, "fights": 0}
	var lost := false
	for n in 600:
		if not Missions.st().mission in IDS:
			break
		var d := Missions.step()
		Game.load_game(3) # quit and continue
		Missions.ensure()
		check(JSON.stringify(Missions.step()) == JSON.stringify(d), "%s: same step after loading" % Missions.st().mission)
		var pick := -1
		if d.do == "choice" and style != "random":
			for i in Missions.options().size():
				if Missions.options()[i].get("style", "") == style:
					pick = i
			if pick < 0: # unstyled: push Pudge once, tell the truth, say sorry
				pick = Missions.options().size() - 1 if style == "force" else 0
			log.path.append("%s:%s" % [Missions.st().mission, Missions.options()[pick].text])
		if d.do == "go":
			check(Missions.objective().place != "", "%s: the objective points somewhere" % Missions.st().mission)
		if d.do == "fight" and not lost:
			lost = true
			Missions.sim_step(-1, false)
			check(Missions.step() == d and str(Missions.st().lost) != "", "a lost fight can be tried again and says why")
			continue
		if d.do == "fight":
			log.fights += 1
		lost = false
		Missions.sim_step(pick)
		log.low = mini(log.low, Game.money)
	check(IDS.all(func(id): return id in Missions.st().done), "%s run finishes all six: done %s, stuck in %s step %d" % [style, Missions.st().done, Missions.st().mission, int(Missions.st().step)])
	check(log.low >= 0, "%s: never below zero cash (%d)" % [style, log.low])
	check(["goods", "fronts", "guns", "hire"].all(func(f): return Missions.unlocked(f)), "business opened up step by step")
	check(Missions.flag("precious") and Missions.flag("deluca_special") and Missions.flag("terrace_saint"), "guns and the name")
	return log


func _check_story(style: String, log: Dictionary) -> void:
	print(style, " | cash $", Game.money, " | fights ", log.fights, " | ", " > ".join(log.path))
	for k in ["edie_cards", "pudge_solution", "kee_solution", "fake_king", "clipboard", "landlord", "fish_solution", "shop_solution"]:
		check(str(Missions.flag(k)) == style, "%s remembered as %s, got %s" % [k, style, Missions.flag(k)])
	check(Missions.flag("m02_style") == style and Missions.flag("m03_style") == style, "vote styles")
	check(Missions.flag("pudge_ally") == (style == "heart"), "only heart makes Pudge an ally")
	check(log.fights >= 3, "every way of playing has real fights")


## Mama Edie's table by keyboard.
func _cards() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var g := PokerEdie.new()
	layer.add_child(g)
	g.rng.seed = 7
	await get_tree().process_frame
	var got := [-9.0]
	g.done.connect(func(s): got[0] = s)
	for k in [KEY_SPACE, KEY_1, KEY_3, KEY_SPACE, KEY_SPACE, KEY_SPACE, KEY_SPACE, KEY_2, KEY_SPACE, KEY_SPACE, KEY_SPACE]:
		var e := InputEventKey.new()
		e.keycode = k as Key
		e.pressed = true
		g._input(e)
		var all: Array = g.hands.you + g.hands.edie + g.hands.tre
		var seen := {}
		for c in all:
			seen[c] = true
		check(seen.size() == all.size(), "no card is on the table twice")
	check(got[0] >= 0.5, "the card game ends and never blocks the story (%s)" % got[0])
	layer.queue_free()
