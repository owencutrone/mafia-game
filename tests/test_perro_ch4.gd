extends Node
## Santo Perro chapter 4 (content/perro/m22 to m26): every file is valid, and the chapter plays start to finish through the
## real runner (saving and loading at every step) for every kind of player, with 0 to 3 proofs. Endings A and B need two proofs,
## C and D need none, running out of time gives D, and each ending hands over to the matching Part 2 start.
## Run: tools/run_tests.sh perro_ch4
const IDS := ["m22", "m23", "m24", "m25", "m26"]
const BEFORE := ["m01", "m02", "m03", "m04", "m05", "m06", "m07", "m08", "m09", "m10", "m11", "m12", "m13", "m14", "m15", "m16", "m17", "m18", "m19", "m20", "m21"]
const PAST := {
	"force": {"stand_solution": "force", "tre_fate": "exile", "lisa_ash": "snap"},
	"finesse": {"stand_solution": "finesse", "tre_fate": "crew", "lisa_ash": "lie"},
	"heart": {"stand_solution": "heart", "tre_fate": "forgive", "lisa_ash": "truth", "pudge_ally": true, "soup_restaurant": true, "nellie_trust": true},
}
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
	_files()
	for style in PAST:
		_play(style, ["clipping", "silence", "ball"], {}, true)
		check(str(Missions.flag("ending")) != "false", "%s reaches an ending" % style)
	_proof_counts()
	_endings()
	_keep()
	for i in 10:
		_play("random", ["ball"] if i % 2 == 0 else ["ball", "silence"], {})
	Game.delete_slot(3)
	print("PERRO CHAPTER 4 TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


func _files() -> void:
	Game.new_game("jackson", "", false, "perro")
	for id in IDS:
		var m := Missions.mission(id)
		check(not m.is_empty(), "%s exists" % id)
		var bad := Missions.problems(m)
		check(bad.is_empty(), "%s: %s" % [id, bad])
		var used: Array = m.steps.filter(func(s): return s.do == "scene").map(func(s): return s.id)
		for s: String in m.scenes:
			check(s in used, "%s never shows the scene %s" % [id, s])
			for sh: Dictionary in m.scenes[s]:
				var at := "%s %s" % [id, s]
				check(not sh.has("place") or sh.place in CutStage.PLACES, "%s: no backdrop %s" % [at, sh.get("place", "")])
				check(not sh.has("say") or str(sh.get("text", "")).strip_edges() != "", "%s has an empty line" % at)
				check(not sh.has("say") or sh.say in ["", "you"] or Game.PEOPLE.has(sh.say), "%s: nobody called %s" % [at, sh.get("say", "")])
				check(not sh.has("sfx") or Audio.has_method(str(sh.sfx)), "%s: no sound %s" % [at, sh.get("sfx", "")])
				for who in sh.get("stage", []):
					check(who == "you" or Game.PEOPLE.has(who) or sh.get("looks", {}).has(who), "%s: nobody to draw for %s" % [at, who])
		check(Perro.leaks(JSON.stringify(m)).is_empty(), "%s names the old family: %s" % [id, Perro.leaks(JSON.stringify(m))])
	# year-later scenes: a line about Soup's restaurant must follow the soup_restaurant flag, not be told to everyone
	for sc in ["year_a", "year_b", "year_c", "year_d"]:
		for sh: Dictionary in Missions.mission("m26").scenes[sc]:
			var tx := str(sh.get("text", ""))
			if ("restaurant" in tx.to_lower() or "SOUP'S" in tx) and not sh.get("if", {}).has("soup_restaurant"):
				check(false, "%s tells everyone about Soup's restaurant: %s" % [sc, tx.substr(0, 50)])
	check(Chase.VEHICLES.has("hearse"), "the hearse can be driven")
	# hand-test findings (Dec 22): the stealth jobs need a real bank room (else they ran on the old default level), and the finale
	# fight and the hearse chase must stay winnable by a human-like player (bot: 54% fight, 80% chase).
	for id in ["m24", "m25"]:
		for st: Dictionary in Missions.mission(id).steps:
			if st.do == "stealth":
				var rid := str(st.cfg.get("room", ""))
				check(Interiors.ROOMS.has(rid) and Interiors.ROOMS[rid].has("heist"), "%s: the stealth job has no heist room (%s)" % [id, rid])
	for st: Dictionary in Missions.mission("m26").steps:
		if st.do == "fight":
			check(float(st.cfg.get("foe_acc", 1.0)) <= 0.7, "m26 finale fight is too deadly (foe_acc %s)" % str(st.cfg.get("foe_acc")))
		if st.do == "chase":
			check(int(st.cfg.get("cops", 0)) in [1, 2], "m26 hearse chase needs a cop cap of 1 or 2")


func _begin(style: String, proofs: Array) -> void:
	Game.new_game("jackson", "", false, "perro")
	var s := Missions.st()
	s.done = BEFORE.duplicate()
	s.unlocked = ["goods", "fronts", "guns", "hire", "hideout", "production", "turf", "heat", "protection"]
	s.proofs = proofs.duplicate()
	s.flags.merge(PAST.get(style, PAST.force).merged({"edie_dead": true, "away_moss": true, "tre_dead": true, "dbo_bookkeeper": true}), true)
	Missions.start("m22")


func _index(d: Dictionary, style: String, prefs: Dictionary) -> int:
	var opts := Missions.options()
	if prefs.has(d.get("key", "")):
		for i in opts.size():
			if opts[i].get("value", opts[i].get("style", "")) == prefs[d.key]:
				return i
	if style == "random":
		return randi() % opts.size()
	for i in opts.size():
		if opts[i].get("style", "") == style:
			return i
	return 0


## Plays chapter 4. Returns {seen, options: the ending menu}.
func _play(style: String, proofs: Array, prefs: Dictionary, reload := false) -> Dictionary:
	_begin(style, proofs)
	var log := {"seen": [], "menu": [], "lost": false}
	var lost := false
	for n in 400:
		if not Missions.st().mission in IDS:
			break
		var d := Missions.step()
		if reload:
			Game.load_game(3)
			Missions.ensure()
			check(JSON.stringify(Missions.step()) == JSON.stringify(d), "%s: same step after loading" % Missions.st().mission)
		var pick := -1
		match str(d.do):
			"choice":
				pick = _index(d, style, prefs)
				if d.get("key", "") == "ending_pick":
					log.menu = Missions.options().map(func(o): return str(o.value))
					if prefs.get("timeout", false):
						Missions.time_out()
						continue
			"go":
				check(Missions.objective().place != "", "%s: the objective points somewhere" % Missions.st().mission)
			"scene":
				log.seen.append("%s/%s" % [Missions.st().mission, d.id])
				check(Missions.shots(d.id).any(func(sh): return sh.has("say") or sh.has("title")), "%s %s has something to show" % [Missions.st().mission, d.id])
			"fight", "chase", "stealth":
				if not lost:
					lost = true
					Missions.sim_step(-1, false)
					check(Missions.step() == d and str(Missions.st().lost) != "", "a lost action can be tried again and says why")
					continue
				lost = false
		Missions.sim_step(pick)
	check(Missions.st().mission == "" and IDS.all(func(id): return id in Missions.st().done), "%s finishes chapter 4, stuck in %s step %d" % [style, Missions.st().mission, int(Missions.st().step)])
	check(Missions.st().ended, "the story is over")
	check(not Missions.flag("away_moss"), "Moss is back in the shop")
	return log


func _proof_counts() -> void:
	for set in [[], ["ball"], ["ball", "clipping"], ["clipping", "silence", "ball"]]:
		var log := _play("heart", set, {"second_chance": "none"})
		var want := ["C", "D"] if set.size() < 2 else ["A", "B", "C", "D"]
		check(log.menu == want, "%d proofs offer %s, got %s" % [set.size(), want, log.menu])
	# a Force player who never heard the coffee gets the second chance, and takes it
	var log := _play("force", ["ball"], {"second_chance": "sally"})
	check(Missions.flag("proof.silence") and "m22/sally" in log.seen, "the second chance finds the Silence")
	check(log.menu.has("A"), "ball and the Silence open the real endings")
	log = _play("force", ["ball"], {"second_chance": "none"})
	check(not Missions.flag("proof.silence") and not log.menu.has("A"), "turning it down leaves one proof")
	log = _play("force", ["ball", "silence"], {})
	check(not "m22/sally" in log.seen, "no second chance when the Silence is already in hand")


func _endings() -> void:
	for e in LETTER:
		_play("heart", ["clipping", "silence", "ball"], {"ending_pick": e})
		check(Missions.flag("ending") == LETTER[e], "ending %s is picked, got %s" % [e, Missions.flag("ending")])
		check(PerroBiz.start(e), "Part 2 starts from ending %s" % e)
		check(Game.facts.biz.p2.ending == e, "Part 2 remembers ending %s" % e)
	_play("heart", ["clipping", "silence", "ball"], {"timeout": true})
	check(Missions.flag("ending") == "the_bookkeeper", "running out of time gives the Bookkeeper, got %s" % Missions.flag("ending"))
	_play("heart", ["clipping", "silence", "ball"], {"ending_pick": "C"})
	check(Missions.flag("ending") == "the_ghost", "the Ghost")


## The checkpoint at the start of The Cistern replays the heist; seen endings are remembered for the title.
func _keep() -> void:
	DirAccess.remove_absolute(PerroKeep.CHECKPOINT)
	DirAccess.remove_absolute(PerroKeep.SEEN)
	_play("heart", ["clipping", "silence", "ball"], {})
	check(PerroKeep.has_checkpoint(), "starting The Cistern leaves a checkpoint")
	Game.new_game("jackson", "", false, "perro")
	check(PerroKeep.replay(), "the checkpoint loads")
	check(Missions.st().mission == "m24" and int(Missions.st().step) == 0 and "m23" in Missions.st().done, "it is the start of The Cistern, got %s" % Missions.st().mission)
	PerroKeep.mark_ending("the_ghost")
	check(PerroKeep.seen() == ["the_ghost"], "one silhouette lit, got %s" % [PerroKeep.seen()])
	DirAccess.remove_absolute(PerroKeep.CHECKPOINT)
	DirAccess.remove_absolute(PerroKeep.SEEN)
