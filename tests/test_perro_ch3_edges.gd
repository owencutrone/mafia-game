extends Node
## Chapter 3 edges (hand-test follow-up): every fight and chase can be lost three times, saved and continued while lost, then skipped
## (the skip counts as a win and is remembered), and each of Tre's three fates carries into Chapter 4's opening.
## Run: tools/run_tests.sh perro_ch3_edges
const IDS := ["m15", "m16", "m17", "m18", "m19", "m20", "m21"]
const BEFORE := ["m01", "m02", "m03", "m04", "m05", "m06", "m07", "m08", "m09", "m10", "m11", "m12", "m13", "m14"]
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	_run.call_deferred()

func _begin() -> void:
	Game.new_game("jackson", "", false, "perro")
	var s := Missions.st()
	s.done = BEFORE.duplicate()
	s.unlocked = ["goods", "fronts", "guns", "hire"]
	s.flags.merge({"edie_dead": true}, true)
	Missions.start("m15")

func _pick(style: String) -> int:
	var o := Missions.options()
	for i in o.size():
		if o[i].get("style", "") == style:
			return i
	return 0

func _run() -> void:
	Game.save_slot = 3
	var skips := 0
	for fate in [["force", "exile"], ["finesse", "crew"], ["heart", "forgive"]]:
		_begin()
		for n in 600:
			if not Missions.st().mission in IDS:
				break
			var d := Missions.step()
			var at := "%s step %d" % [Missions.st().mission, int(Missions.st().step)]
			if str(d.do) in ["fight", "chase"] and fate[0] == "heart":
				skips += 1
				Missions._live = false
				for k in 3:
					check(not Missions.can_skip(), "%s: no skip before three losses (%d)" % [at, k])
					Missions.sim_step(-1, false)
				check(Missions.can_skip() and str(Missions.st().lost) != "", "%s: skip offered after three losses, with a reason" % at)
				Game.save_game() # quit here...
				Game.load_game(3)
				Missions.ensure()
				check(Missions.step() == d or JSON.stringify(Missions.step()) == JSON.stringify(d), "%s: continue lands on the same fight" % at)
				check(Missions.can_skip(), "%s: the losses survive a save" % at)
				var mid: String = Missions.st().mission
				Missions.skip_action()
				check(Missions.flag(mid + "_skipped") == true, "%s: the skip is remembered" % at)
				continue
			Missions.sim_step(_pick(fate[0]) if str(d.do) == "choice" else -1)
		check(IDS.all(func(id): return id in Missions.st().done), "%s run finishes chapter 3" % fate[0])
		check(Missions.flag("tre_fate") == fate[1] and Missions.flag("tre_dead") == true and Missions.flag("tre_notebook") == true, "%s: Tre's fate %s remembered" % [fate[0], fate[1]])
		Game.save_game()
		Game.load_game(3)
		Missions.ensure()
		# into chapter 4
		check(Missions.next_main() == "m22", "%s: chapter 4 opens next, got %s" % [fate[0], Missions.next_main()])
		check(Missions.start("m22"), "m22 starts")
		var seen_text := ""
		for n in 200:
			if Missions.st().mission != "m22":
				break
			var d := Missions.step()
			if str(d.do) == "scene":
				for sh: Dictionary in Missions.shots(str(d.id)):
					seen_text += str(sh.get("text", "")) + "\n"
			Missions.sim_step(_pick(fate[0]) if str(d.do) == "choice" else -1)
			if "m22" in Missions.st().done:
				break
		check("m22" in Missions.st().done, "%s: m22 plays through" % fate[0])
		var want: String = {"forgive": "diner receipt", "exile": "bus ticket", "crew": "brass key"}[fate[1]]
		check(want in seen_text, "%s: m22 shows Tre's keepsake (%s)" % [fate[0], want])
		check(Missions.flag("away_moss") == false, "%s: Moss is back by chapter 4" % fate[0])
	check(skips >= 5, "found the fights and chases (%d)" % skips)
	Game.delete_slot(3)
	print("PASS: perro ch3 edges" if ok else "FAILED: perro ch3 edges")
	get_tree().quit(0 if ok else 1)
