extends Node
## Santo Perro chapter 3 (content/perro/m15 to m21): every file is valid, and the chapter plays start to finish through the
## real runner with all-Force, all-Finesse, all-Heart (saving and loading at every step) and random picks, losing every fight once.
## Also: the crew vote counts what the player did (and can be lost), Tre's three last nights, and 0 to 3 proofs carried right.
## Run: tools/run_tests.sh perro_ch3
const IDS := ["m15", "m16", "m17", "m18", "m19", "m20", "m21"]
const BEFORE := ["m01", "m02", "m03", "m04", "m05", "m06", "m07", "m08", "m09", "m10", "m11", "m12", "m13", "m14"]
## What chapters 1 and 2 leave behind for each way of playing.
const PAST := {
	"force": {"pudge_solution": "force", "kee_solution": "force", "clipboard": "force", "gianni_solution": "force", "garage_solution": "kill", "marquee_deal": "refuse"},
	"finesse": {"pudge_solution": "finesse", "kee_solution": "finesse", "clipboard": "finesse", "gianni_solution": "finesse", "garage_solution": "maim", "marquee_deal": "lie", "lied_to_elena": true},
	"heart": {"pudge_solution": "heart", "kee_solution": "heart", "clipboard": "heart", "gianni_solution": "heart", "garage_solution": "let_go", "marquee_deal": "refuse"},
}
## Choices with no style: which value to pick. Anything not listed takes the first option.
const LISTEN := {"silence_pick": "coffee", "dinner_look": "pictures", "silence_again": "coffee"}
const DEAF := {"silence_pick": "number", "dinner_look": "eat", "silence_again": "sorry"}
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
		_check_story(style, _play(style, PAST[style], LISTEN, true))
	_votes()
	_proofs()
	for i in 12:
		_play("random", PAST[PAST.keys()[i % 3]], {})
	Game.delete_slot(3)
	print("PERRO CHAPTER 3 TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


func _files() -> void:
	Game.new_game("jackson", "", false, "perro")
	for id in IDS:
		var m := Missions.mission(id)
		check(not m.is_empty(), "%s exists" % id)
		var bad := Missions.problems(m).filter(func(p): return not (p.contains("requires m14") and not Missions.all().has("m14"))) # chapter 2 lands separately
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
		check(m.steps.any(func(s): return s.do == "choice" and s.options.size() > 1), "%s has a choice" % id)
		check(Perro.leaks(JSON.stringify(m)).is_empty(), "%s names the old family: %s" % [id, Perro.leaks(JSON.stringify(m))])


## A game standing at the start of chapter 3, with this past behind it.
func _begin(past: Dictionary) -> void:
	Game.new_game("jackson", "", false, "perro")
	var s := Missions.st()
	s.done = BEFORE.duplicate()
	s.unlocked = ["goods", "fronts", "guns", "hire"]
	s.flags.merge(past.merged({"edie_dead": true}), true)
	Missions.start("m15")


func _index(d: Dictionary, style: String, prefs: Dictionary) -> int:
	var opts := Missions.options()
	if prefs.has(d.get("key", "")):
		for i in opts.size():
			if opts[i].get("value", opts[i].get("style", "")) == prefs[d.key]:
				return i
	for i in opts.size():
		if opts[i].get("style", "") == style:
			return i
	return -1 if style == "random" else 0


## Plays the chapter. prefs = {choice key: value}, else the option with this style. reload = save and load at every step.
func _play(style: String, past: Dictionary, prefs: Dictionary, reload := false) -> Dictionary:
	_begin(past)
	var log := {"path": [], "low": Game.money, "actions": 0, "seen": [], "opens": []}
	var lost := false
	for n in 600:
		if not Missions.st().mission in IDS:
			break
		var d := Missions.step()
		if reload: # quit and continue
			Game.load_game(3)
			Missions.ensure()
			check(JSON.stringify(Missions.step()) == JSON.stringify(d), "%s: same step after loading" % Missions.st().mission)
		var pick := -1
		match str(d.do):
			"choice":
				pick = _index(d, style, prefs)
				if pick >= 0:
					log.path.append("%s:%s" % [Missions.st().mission, Missions.options()[pick].text])
			"go":
				check(Missions.objective().place != "", "%s: the objective points somewhere" % Missions.st().mission)
			"scene":
				log.seen.append("%s/%s" % [Missions.st().mission, d.id])
				check(Missions.shots(d.id).any(func(sh): return sh.has("say")), "%s %s has something to say to this player" % [Missions.st().mission, d.id])
			"fight", "chase":
				if not lost:
					lost = true
					Missions.sim_step(-1, false)
					check(Missions.step() == d and str(Missions.st().lost) != "", "a lost fight can be tried again and says why")
					continue
				log.actions += 1
				lost = false
		Missions.sim_step(pick)
		log.low = mini(log.low, Game.money)
	check(IDS.all(func(id): return id in Missions.st().done), "%s run finishes all seven: done %s, stuck in %s step %d" % [style, Missions.st().done, Missions.st().mission, int(Missions.st().step)])
	check(log.low >= 0, "%s: never below zero cash (%d)" % [style, log.low])
	check(["hideout", "production", "turf", "heat", "protection"].all(func(f): return Missions.unlocked(f)), "business opened up step by step")
	check(Missions.flag("boss") and Missions.flag("dbo_bookkeeper") and Missions.flag("proof.ball"), "every run ends with the chair, the ball and D-Bo")
	check(not Game.people.tre.alive and Game.people.moss.alive, "Tre is gone and Moss is not")
	check(str(Missions.flag("tre_fate")) in ["forgive", "exile", "crew"], "Tre's last night is remembered")
	return log


func _check_story(style: String, log: Dictionary) -> void:
	print(style, " | cash $", Game.money, " | fights ", log.actions, " | proofs ", Missions.st().proofs, " | vote ", Missions.flag("vote_won_by"), " | ", " > ".join(log.path))
	for k in ["stand_solution", "moss_solution", "vote_solution", "gianni_corridor", "table_solution", "show_solution", "dbo_solution"]:
		check(str(Missions.flag(k)) == style, "%s remembered as %s, got %s" % [k, style, Missions.flag(k)])
	check(str(Missions.flag("tre_fate")) == {"force": "exile", "finesse": "crew", "heart": "forgive"}[style], "Tre's fate for %s" % style)
	var last := {"force": "m20/x_two", "finesse": "m20/c_two", "heart": "m20/f_two"}
	for k in last:
		check((last[k] in log.seen) == (k == style), "%s sees only its own last night" % style)
	check(log.actions == 6, "%s: six fights and chases, got %d" % [style, log.actions])


## Five ballots, three to win. Tre and Dice are always his; Pudge, the clipboard and the garage decide the rest.
func _votes() -> void:
	var clean := {"pudge_solution": "heart", "clipboard": "heart", "garage_solution": "let_go"}
	for c in [
		[{}, "force", "crew"], [{"pudge_solution": "force"}, "force", "crew"], [{"pudge_solution": "force", "clipboard": "force"}, "force", "crew"],
		[{"garage_solution": "kill"}, "force", "crew"], [{"pudge_solution": "force", "clipboard": "force", "garage_solution": "kill"}, "force", "kee"],
		[{"pudge_solution": "force", "clipboard": "force", "garage_solution": "kill"}, "finesse", "crew"],
		[{"pudge_solution": "force", "clipboard": "force", "garage_solution": "kill"}, "heart", "crew"]]:
		var log := _play("heart", clean.merged(c[0], true), {"vote_solution": c[1]})
		check(Missions.flag("vote_won_by") == c[2], "vote with %s and %s: want %s, got %s" % [c[0], c[1], c[2], Missions.flag("vote_won_by")])
		check(("m16/night" in log.seen) == (c[2] == "kee"), "the lost vote plays its own night")


func _proofs() -> void:
	_play("force", PAST.force, DEAF)
	check(Missions.st().proofs == ["ball"], "deaf to everything: only the ball, got %s" % [Missions.st().proofs])
	check(not Missions.enough_proof(), "one is not enough")
	_play("heart", PAST.heart, LISTEN)
	check(Missions.st().proofs.size() == 3, "listening finds all three, got %s" % [Missions.st().proofs])
	_play("heart", PAST.heart, {"silence_pick": "who", "silence_again": "coffee", "dinner_look": "eat"})
	check(Missions.st().proofs == ["silence", "ball"], "the second chance at dinner works, got %s" % [Missions.st().proofs])
	_begin(PAST.heart)
	Missions.apply({"proof": "clipping"})
	Missions.start("m18")
	for n in 40: # already have the photograph: it is there to look at, and is not counted twice
		if Missions.step().get("key", "") == "dinner_look":
			break
		Missions.sim_step(0)
	check(Missions.options().size() == 3, "three things to do at the table")
	Missions.choose(0)
	check(str(Missions.step().id) == "ph_old" and Missions.st().proofs == ["clipping"], "the framed copy is the same photograph")
