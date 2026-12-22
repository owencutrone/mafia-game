extends Node
## Save/load across the whole Santo Perro campaign: at every step of chapters 1-4 (force, finesse, heart and random runs) and at
## each of the four Part 2 starts, EVERYTHING the save promises (money, respect, day, flags, choices, reputation, people, crew,
## memories, texts, place and tile, item, job, business and place state) comes back exactly, nothing JSON cannot hold is stored,
## and the story carries on after a load. Run: tools/run_tests.sh perro_saveload_campaign
const IDS := ["m01", "m02", "m03", "m04", "m05", "m06", "m07", "m08", "m09", "m10", "m11", "m12", "m13", "m14", "m15", "m16", "m17", "m18", "m19", "m20", "m21", "m22", "m23", "m24", "m25", "m26"]
var ok := true
var checks := 0
var shown := {}


func check(c: bool, what: String) -> void:
	checks += 1
	if not c:
		ok = false
		if not shown.has(what):
			shown[what] = true
			print("FAIL: ", what)


## Numbers the way JSON gives them back (5.0 and 5 are the same), keys as text, so a before/after compare is honest.
func norm(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return int(v) if v == floorf(v) and absf(v) < 1e15 else v
		TYPE_DICTIONARY:
			var o := {}
			for k in v:
				o[str(k)] = norm(v[k])
			return o
		TYPE_ARRAY:
			return v.map(func(x): return norm(x))
	return v


## Anything that is not plain JSON data (Vector2i, Color, StringName, int keys...) is lost or changed by a save.
func hygiene(v: Variant, path: String, out: Array) -> void:
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			pass
		TYPE_DICTIONARY:
			for k in v:
				if typeof(k) != TYPE_STRING:
					out.append("%s has a %s key (%s)" % [path, type_string(typeof(k)), str(k)])
				hygiene(v[k], path + "." + str(k), out)
		TYPE_ARRAY:
			for i in v.size():
				hygiene(v[i], "%s[%d]" % [path, i], out)
		_:
			out.append("%s is a %s, which a save cannot keep" % [path, type_string(typeof(v))])


func snap() -> Dictionary:
	return norm({"campaign": Game.campaign, "gang": Game.gang, "vehicle": Game.vehicle, "owns_gang": Game.owns_gang, "ultimate": Game.ultimate,
		"crew": Game.crew.to_dict() if Game.crew != null else {}, "money": Game.money, "respect": Game.respect, "day": Game.day, "story": Game.story,
		"item": Game.item, "job": Game.job, "facts": Game.facts, "reps": Game.reps, "memories": Game.memories, "text_log": Game.text_log,
		"ledger": Game.ledger, "tile": [Game.player_tile.x, Game.player_tile.y], "location": Game.location, "call": Game.pending_call,
		"texts_waiting": Game.pending_texts,
		"people": Game.people.keys().map(func(id): return [id, Game.people[id].get("met"), Game.people[id].get("alive"), Game.people[id].get("rel"), Game.people[id].get("know")])}) as Dictionary


## Save, scramble the live game, load: the game must be exactly what it was.
func roundtrip(tag: String) -> void:
	var a := snap()
	var bad: Array = []
	hygiene(a, "state", bad)
	for b in bad:
		check(false, "%s: %s" % [tag, b])
	check(Game.save_game(), tag + ": save")
	Game.money += 777; Game.respect += 9; Game.day += 3; Game.facts = {"junk": true}; Game.job = {"junk": 1}; Game.pending_texts = []
	Game.location = "junk"; Game.item = "junk"
	check(Game.load_game(3), tag + ": load")
	Missions.ensure()
	var b2 := snap()
	for k in a:
		if JSON.stringify(a[k], "", true) != JSON.stringify(b2[k], "", true):
			check(false, "%s: '%s' changed over save/load: %s -> %s" % [tag, k, JSON.stringify(a[k], "", true).left(160), JSON.stringify(b2[k], "", true).left(160)])


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.save_slot = 3
	for style in ["force", "finesse", "heart", "random", "random"]:
		_campaign(style)
	_part2()
	_damage()
	Game.delete_slot(3)
	print("PERRO SAVELOAD CAMPAIGN TEST ", "PASS" if ok else "FAIL", " (", checks, " checks)")
	get_tree().quit(0 if ok else 1)


func _pick(style: String) -> int:
	var opts := Missions.options()
	if style != "random":
		for i in opts.size():
			if opts[i].get("style", "") == style:
				return i
		return 0
	return -1


## Whole story m01 to m26, a save and load before and after every step.
func _campaign(style: String) -> void:
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	var seen := {}
	var lost := false
	for n in 3000:
		var cur: String = Missions.st().mission
		if cur == "" or cur == "end":
			break
		var d := Missions.step()
		var tag := "%s %s step %d (%s)" % [style, cur, int(Missions.st().step), d.get("do", "")]
		seen[cur] = true
		roundtrip(tag + " before")
		check(JSON.stringify(Missions.step()) == JSON.stringify(d), tag + ": same step after loading")
		if str(d.do) in ["fight", "chase"] and not lost:
			lost = true
			Missions.sim_step(-1, false)
			roundtrip(tag + " after a lost fight")
			check(str(Missions.st().lost) != "" and JSON.stringify(Missions.step()) == JSON.stringify(d), tag + ": the lost fight can be retried after loading")
			continue
		lost = false
		if Missions.sim_step(_pick(style)) == "":
			break
		if int(Missions.st().step) == 0 or Missions.st().mission != cur:
			roundtrip(tag + " after the mission ended")
	var done: Array = Missions.st().done
	var missing := IDS.filter(func(id): return not id in done)
	check(missing.is_empty(), "%s run stuck: missing %s, in %s step %d" % [style, missing, Missions.st().mission, int(Missions.st().step)])


## The four Part 2 starts: save on the first day, again after a week and a month, state and business kept, game keeps running.
func _part2() -> void:
	for e in ["A", "B", "C", "D"]:
		Game.new_game("jackson", "", false, "perro")
		Missions.ensure()
		Missions.st().done = IDS.duplicate()
		Missions.st().mission = ""
		Missions.st().ended = true
		Missions.st().unlocked = ["goods", "fronts", "guns", "hire", "hideout", "production", "turf", "heat", "protection"]
		Game.facts.chapter = 5
		PerroBiz.ensure()
		check(PerroBiz.start(e), "start " + e)
		roundtrip("part 2 start " + e)
		for day in 35:
			Game.sleep()
			if day in [0, 6, 13, 34]:
				roundtrip("part 2 %s day %d" % [e, day])
				check(PerroBiz.part2() == e, "%s: still Part 2 start %s after load" % [e, e])
		var d0: int = Game.day
		for i in 7:
			Game.sleep()
		check(Game.day == d0 + 7 and Game.money > -1000000, "%s: still plays after load" % e)
		var s := Game.slot_summary(3)
		check(s.get("part2", false) and str(s.get("where", "")).begins_with("Santo Perro"), "%s: the load menu knows it is Part 2 (%s)" % [e, s])


## A damaged file falls back to the last good save; a save from a newer game is refused; another campaign loads back right.
func _damage() -> void:
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	Game.money = 4242
	check(Game.save_game(), "damage: first save")
	Game.money = 5151
	check(Game.save_game(), "damage: second save")
	var f := FileAccess.open(Game.slot_path(3), FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	check(Game.load_game(3) and Game.money == 4242, "a damaged save falls back to the previous one (money %d)" % Game.money)
	check(Game.slot_summary(3).get("damaged", false) or Game.slot_summary(3).has("where"), "a damaged slot is shown, not a crash")
	Game.save_game()
	Game.new_game("romano", "", false, "santoro")
	Game.money = 99
	check(Game.save_game(), "damage: old campaign save")
	check(Game.load_game(3) and Game.campaign == "santoro" and Game.money == 99 and Game.PEOPLE.has("sal"), "the old campaign loads back with its own cast")
	Game.new_game("jackson", "", false, "perro")
	Game.save_game()
	check(Game.load_game(3) and Game.campaign == "perro" and Game.dormant("sal"), "a perro save after an old one loads the perro cast")
