extends Node
## RELEASE GATE: Santo Perro campaign bot. From New Game, plays every main mission (m01 to the last) through the real
## mission runner (every choice, scene, fight, chase and ride step), saving and loading every few steps, once per ending
## (A, B, C, D) plus a timed-out run. Each ending then starts its Part 2 and runs 60 days of the business with a save/load
## round trip in the middle. Fails on: a soft lock, a step that differs after a load, an ending that is not reachable,
## negative money, runaway money, state lost over a save, a script error (the runner greps stderr).
## Env BOT_DAYS (default 60) sets the Part 2 length. Run: tools/run_tests.sh bot_perro_campaign
const LETTER := {"A": "the_terrace_saint", "B": "the_king_of_the_perro", "C": "the_ghost", "D": "the_bookkeeper"}
var ok := true
var days := int(OS.get_environment("BOT_DAYS")) if OS.get_environment("BOT_DAYS") != "" else 60

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	Game.save_slot = 3
	for e in ["A", "B", "C", "D", "timeout"]:
		var style := "heart" if e in ["A", "B", "timeout"] else "force"
		_campaign(e, style)
		if e != "timeout":
			_part2(e)
	Game.delete_slot(3)
	print("PERRO CAMPAIGN BOT ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)

func _pick(d: Dictionary, e: String, style: String) -> int:
	var opts := Missions.options()
	if d.get("key", "") == "ending_pick" and e in LETTER:
		for i in opts.size():
			if str(opts[i].get("value", "")) == e:
				return i
		check(false, "ending %s is not offered (menu %s)" % [e, opts.map(func(o): return str(o.get("value", "")))])
	for i in opts.size():
		if opts[i].get("style", "") == style:
			return i
	return 0

## New game, all four chapters. Ends with the ending flag set.
func _campaign(e: String, style: String) -> void:
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	var steps := 0
	var lost := false
	var seen := {}
	while not Missions.st().get("ended", false):
		steps += 1
		if steps > 4000:
			check(false, "%s: soft lock in %s step %d after 4000 steps" % [e, Missions.st().mission, int(Missions.st().step)])
			return
		if Missions.st().mission == "":
			Missions.ensure()
			if Missions.st().mission == "":
				check(false, "%s: no mission to run and the story is not over (done %d)" % [e, Missions.st().done.size()])
				return
		var d := Missions.step()
		seen[Missions.st().mission] = true
		if steps % 7 == 0: # a save and load must land on the very same step
			Game.save_game()
			var before := JSON.stringify(d)
			check(Game.load_game(), "%s: load works" % e)
			Missions.ensure()
			check(JSON.stringify(Missions.step()) == before, "%s: %s step %d differs after a load" % [e, Missions.st().mission, int(Missions.st().step)])
		var pick := -1
		match str(d.do):
			"choice":
				pick = _pick(d, e, style)
				if d.get("key", "") == "ending_pick" and e == "timeout":
					Missions.time_out()
					continue
			"go":
				check(Missions.objective().place != "", "%s: %s objective points nowhere" % [e, Missions.st().mission])
			"fight", "chase", "stealth":
				if not lost: # lose once on purpose: it can be tried again
					lost = true
					Missions.sim_step(-1, false)
					continue
				lost = false
		if Missions.sim_step(pick) == "":
			break
		if steps % 40 == 0:
			Game.sleep()
	check(Missions.st().get("ended", false), "%s: the story ends" % e)
	var want: String = LETTER.get(e, "the_bookkeeper")
	check(str(Missions.flag("ending")) == want, "%s: ending is %s, got %s" % [e, want, Missions.flag("ending")])
	check(seen.size() >= 20, "%s: only %d missions ran" % [e, seen.size()])
	print("  ", e, ": ", steps, " steps, ", seen.size(), " missions, ending ", Missions.flag("ending"))

## Part 2 for ending e: 60 days of the business, save/load in the middle.
func _part2(e: String) -> void:
	check(PerroBiz.start(e), "Part 2 starts from ending %s" % e)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var b: Dictionary = Game.facts.biz
	var start_money := Game.money
	for day in days:
		b = Game.facts.biz
		if Business.stock(b) < 5 and Game.money > 500:
			Business.buy(b, Game, "cigarettes", "solid", rng)
		Business.sell(b, Game, "D", "cigarettes", 3)
		Game.sleep()
		b = Game.facts.biz
		check(Game.money >= 0, "%s day %d: money went negative (%d)" % [e, day, Game.money])
		check(Game.money < 5000000, "%s day %d: runaway money %d" % [e, day, Game.money])
		check(float(b.heat) >= 0.0 and float(b.heat) < 1000.0, "%s day %d: heat insane" % [e, day])
		if day == days / 2:
			Game.save_game()
			var m := Game.money
			var d0 := Game.day
			check(Game.load_game(), "%s: Part 2 load works" % e)
			check(Game.money == m and Game.day == d0, "%s: money and day survive a Part 2 load" % e)
			check(Game.facts.biz.p2.ending == e, "%s: Part 2 remembers its ending" % e)
	print("  Part 2 ", e, ": $", start_money, " -> $", Game.money, " over ", days, " days")
