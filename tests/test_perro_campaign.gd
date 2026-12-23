extends Node
## Santo Perro campaign, start to finish, from New game (no screens, so it runs by default and fast): missions m01 to m26 in the
## order the runner hands them out, for every kind of player (Force, Finesse, Heart, random), losing every fight/chase/stealth
## once first (the retry card), saving and reloading between steps, until the story ends. Then each of the four endings is picked
## in a Heart run and hands over to Part 2. Fails on: a stuck step, a mission that never ends, an objective that points nowhere,
## a step that changes after a reload, a missing ending. The real-screen version is tests/test_bot_perro.gd (BOT_ENDING=A to D).
## Run: tools/run_tests.sh perro_campaign
const LETTER := {"A": "the_terrace_saint", "B": "the_king_of_the_perro", "C": "the_ghost", "D": "the_bookkeeper"}
var ok := true


func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.save_slot = 3
	for style in ["force", "finesse", "heart", "random"]:
		var r := _play(style, "")
		check(r.ended, "%s: the story ends (stuck in %s step %s after %d steps)" % [style, r.mission, str(r.step), r.n])
		check(r.done >= 26, "%s: all 26 main missions done, got %d" % [style, r.done])
		check(str(r.ending) != "", "%s reaches an ending" % style)
		print("  %s: ending %s, menu %s, %d steps, proofs %s" % [style, r.ending, r.menu, r.n, Missions.st().proofs])
	for e in LETTER:
		var r := _play("heart", e)
		check(Missions.flag("ending") == LETTER[e], "ending %s picked, got %s (menu %s)" % [e, Missions.flag("ending"), r.menu])
		check(PerroBiz.start(e), "Part 2 starts from ending %s" % e)
	Game.delete_slot(3)
	print("PERRO CAMPAIGN TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


func _index(d: Dictionary, style: String, want: String) -> int:
	var opts := Missions.options()
	if d.get("key", "") == "ending_pick" and want != "":
		for i in opts.size():
			if str(opts[i].get("value", "")) == want:
				return i
	if style == "random":
		return randi() % opts.size()
	for i in opts.size():
		if opts[i].get("style", "") == style:
			return i
	return 0


func _play(style: String, ending: String) -> Dictionary:
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	var lost := false
	var menu: Array = []
	var n := 0
	while n < 4000 and not Missions.st().ended:
		n += 1
		var d := Missions.step()
		if d.is_empty():
			Missions.ensure()
			if Missions.step().is_empty():
				break
			continue
		if n % 7 == 0:
			var before := JSON.stringify(d)
			Game.save_game()
			Game.load_game(3)
			Missions.ensure()
			check(JSON.stringify(Missions.step()) == before, "%s: same step after loading (%s)" % [style, Missions.st().mission])
			d = Missions.step()
		var pick := -1
		match str(d.do):
			"choice":
				pick = _index(d, style, ending)
				if d.get("key", "") == "ending_pick":
					menu = Missions.options().map(func(o): return str(o.value))
			"go":
				check(Missions.objective().get("place", "") != "" or d.get("room", "") != "", "%s: %s step %s objective points somewhere" % [style, Missions.st().mission, str(Missions.st().step)])
			"fight", "chase", "stealth", "mini":
				if not lost:
					lost = true
					Missions.sim_step(-1, false)
					if d.do != "mini": # a mini-game may let you through
						check(Missions.step() == d and str(Missions.st().lost) != "", "%s: a lost %s can be tried again" % [style, d.do])
					continue
				lost = false
		Missions.sim_step(pick)
	return {"ended": Missions.st().ended, "mission": Missions.st().mission, "step": Missions.st().step, "n": n, "done": Missions.st().done.filter(func(id): return not Missions.all()[id].get("side", false)).size(), "ending": Missions.flag("ending"), "menu": menu}
