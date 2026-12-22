extends Node
## Chapter framework test: run as a Driver autoload in a copy of the repo (like test_opening.gd).
## Plays chapters 2-3 for every playable gang, then the leave and the stay endings.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func boss() -> String:
	return Game.FACTIONS[Game.gang].boss

func lessons() -> void:
	for n in 12:
		var r: Dictionary = Game.talk(boss(), "")
		var has := false
		for o in r.options:
			if o[1] == "ch:lesson":
				has = true
		if not has:
			return
		Game.respect = max(Game.respect, 160 if Game.chapter() == 3 else 80)
		r = Game.talk(boss(), "ch:lesson")
		check(Game.job.has("lesson"), "lesson gives practice job " + Game.gang)
		var p: String = Game.job.person
		Game.talk(p, "")
		Game.talk(p, "deliver_run")

func play(g: String, stay: bool) -> void:
	Game.new_game(g, "wheelman")
	Game.story = 12
	Game.respect = 30
	Game.facts.scenes_seen = {"story_c2_napkin_map": true, "story_c2_nonna_night": true} # the Santoro scenes that gate chapter 2
	Game.talk(boss(), "")
	check(Game.chapter() == 2, g + " ch2 starts")
	check(not Game.knows_district("B"), g + " boonies unknown at first")
	lessons()
	check(Game.chapter() == 3, g + " ch3 starts (got %d)" % Game.chapter())
	check(Game.knows_district("B"), g + " boonies learned")
	Game.facts.scenes_seen["story_c3_gun_range"] = true # the Santoro range comes before the offer
	lessons()
	check(Game.facts.has("choice_ready"), g + " choice ready")
	var r: Dictionary = Game.talk(boss(), "")
	check(r.options[0][1] == "ch:choice", g + " choice option comes first")
	Game.talk(boss(), "ch:choice")
	var before := Game.money
	if not stay:
		Game.talk(boss(), "ch:leave")
		check(Game.chapter() == 5 and Game.owns_gang and Game.facts.hideout == "trailer", g + " leave -> trailer")
		check(Game.money - before < 50000, g + " leave is poor")
		return
	Game.talk(boss(), "ch:stay")
	check(Game.chapter() == 4 and Game.job.has("heist"), g + " stay -> heist")
	for i in 3:
		var p: String = Game.job.person
		r = Game.talk(p, "")
		if not r.options.is_empty():
			Game.talk(p, "loud")
	check(Game.chapter() == 5 and Game.facts.hideout == "warehouse" and Game.money - before > 30000, g + " heist pays")

func _ready() -> void:
	await get_tree().process_frame
	for g in (["romano", "kim", "hernandez"] if Game.MULTI_FAMILY else ["romano"]):
		play(g, false)
		play(g, true)
	check(Game.save_game() and Game.load_game() and Game.chapter() == 5, "save/load chapter")
	Game.new_game("romano", "")
	var nb := Territory.neighbors(City.new())
	check(Game.knowledge("H", nb) == 2 and Game.knowledge("B", nb) == 0, "fog: home known, boonies unknown")
	Game.explore("B")
	check(Game.knowledge("B", nb) == 2, "fog: driving there reveals it")
	print("CHAPTERS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
