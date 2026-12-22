extends Node
## Save/load at every step of the Santoro opening and free runs: job, story, chapter, facts and scene flags survive,
## and the story still progresses after a load (no soft-lock, no scene replayed).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func snap() -> Dictionary:
	return {"job": Game.job.duplicate(true), "story": Game.story, "ch": Game.chapter(), "money": Game.money, "resp": Game.respect,
		"seen": Game.facts.get("scenes_seen", {}).duplicate(), "item": Game.item, "day": Game.day}

func roundtrip(tag: String) -> void:
	var a := snap()
	check(Game.save_game(), tag + " save")
	check(Game.load_game(), tag + " load")
	var b := snap()
	for k in a:
		check(JSON.stringify(a[k], "", true) == JSON.stringify(b[k], "", true), "%s: '%s' changed over save/load: %s -> %s" % [tag, k, str(a[k]).left(80), str(b[k]).left(80)])

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "wheelman")
	Game.facts.card_shown = 1
	Game.facts.scenes_seen = {"story_c1_dish_pit": true}
	roundtrip("fresh")
	var seq := [["lucia", ""], ["lucia", "humble"], ["lucia", "car"], ["lucia", "take"], ["sal", ""], ["sal", "give"], ["tony", ""], ["tony", "go"], ["park", ""], ["park", "take"], ["tony", ""], ["tony", "give"],
		["paulie", ""], ["paulie", "go"], ["gino", ""], ["gino", "pay"], ["paulie", ""], ["dom", ""]]
	var i := 0
	for s in seq:
		Game.talk(s[0], s[1])
		roundtrip("after %s/%s (#%d)" % [s[0], s[1], i])
		i += 1
		var due: String = StoryScenes.next()
		if due != "":
			Game.facts.get_or_add("scenes_seen", {})["story_" + due] = true
			roundtrip("after scene " + due)
	check(Game.story >= 8, "story advanced through save/load (story %d)" % Game.story)
	# a scene seen before save is never due again after load
	for id in Game.facts.get("scenes_seen", {}).keys():
		check(StoryScenes.next() != str(id).trim_prefix("story_"), "scene %s replays after load" % id)
	# free runs: save mid-run
	Game.story = 12; Game.facts.chapter = 2; Game.facts.card_shown = 2
	Game.job = {"title": "Run to Tal", "place": "bathhouse", "person": "tal", "run": true, "pay": 50, "item": "a case", "boss": "sal"}
	Game.item = "a case"
	roundtrip("mid free run")
	check(Game.job.get("run", false) and Game.item == "a case", "run job and carried item survive load")
	Game.talk("tal", ""); Game.talk("tal", "deliver_run")
	check(not Game.job.get("run", false), "run completes after load")
	# heist job state and chapter flags
	Game.facts.chapter = 4; Game.facts.card_shown = 4; Game.facts.hideout = "warehouse"
	Game.job = {"title": "The heist", "place": "docks", "person": "vince", "heist": 2}
	roundtrip("heist step 2")
	check(int(Game.job.get("heist", -1)) == 2, "heist step survives load")
	Game.facts.chapter = 5
	roundtrip("part 2 start")
	print("PASS: saveload flow" if ok else "FAILED")
	get_tree().quit()
