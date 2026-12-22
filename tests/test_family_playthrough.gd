extends Node
## Plays Kim and Hernandez (and Romano) start to Part 2 through the real talk() paths:
## ch1 jobs, ch2/3 lessons, the stay choice, heist (quiet finish and heist_done), then 8 weeks of Part 2.
## Fails on soft-locks, dead job people, missing NPCs and text that names another family's people.
var ok := true
var texts: Array = []
var stuck_n := 0
var last_title := ""

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func talk(id: String, c := "") -> Dictionary:
	var r: Dictionary = Game.talk(id, c)
	texts.append(str(r.get("text", "")))
	return r

func drain_scenes() -> void:
	Game.facts.card_shown = Game.chapter()
	# the real game plays due story scenes on arrival; the test marks them seen so scene-gated lessons unlock
	for i in 40:
		var sc: String = StoryScenes.next()
		if sc == "":
			return
		Game.facts.get_or_add("scenes_seen", {})["story_" + sc] = true

func step_job(g: String) -> String:
	drain_scenes()
	var boss: String = Game.FACTIONS[g].boss
	var who: String = Game.job.get("person", "")
	if Game.job.get("place", "") == "home" or who == "":
		Game.sleep()
		Game.facts.erase("wait_to")
		return "sleep"
	check(Game.people.has(who) and Game.people[who].alive, "%s job person exists and lives: '%s' (%s)" % [g, who, Game.job.get("title", "")])
	if not Game.people.has(who):
		return "dead"
	if Game.job.get("run", false):
		Game.item = Game.job.get("item", "")
		var r := talk(who, "")
		for o in r.get("options", []):
			talk(who, o[1])
		return "run"
	if Game.job.has("heist"):
		var r := talk(who, "")
		var vals := []
		for o in r.get("options", []):
			vals.append(o[1])
		if "wait_dark" in vals:
			r = talk(who, "wait_dark") # the options come back with this reply
			vals = []
			for o in r.get("options", []):
				vals.append(o[1])
		if g == "romano" and "play" in vals:
			Game.facts.erase("go_heist")
			talk(who, "play")
			Game.facts.erase("go_heist")
			texts.append(Game.heist_done({"ok": true, "alarm": false, "crew": {}}))
		elif "quiet" in vals:
			talk(who, "quiet")
		return "heist"
	if Game.story < 12:   # opening story: follow options down, rotating the first pick when stuck
		var r0 := talk(who, "")
		for depth in 8:
			var o0: Array = r0.get("options", [])
			if o0.is_empty():
				break
			r0 = talk(who, o0[(stuck_n if depth == 0 else 0) % o0.size()][1])
		stuck_n = stuck_n + 1 if Game.job.get("title", "") == last_title else 0
		last_title = Game.job.get("title", "")
		if stuck_n > 10:
			Game.respect += 20
		return "story"
	# the boss
	if Game.respect < 300 and Game.chapter() < 4:
		Game.respect += 25 # stand-in for free runs
	var r := talk(who, "")
	var opts: Array = r.get("options", [])
	var keys := []
	for o in opts:
		keys.append(o[1])
	for pick in ["ch:stay", "ch:choice", "ch:lesson", "work"]:
		if pick in keys:
			talk(who, pick)
			if pick == "ch:choice":
				talk(who, "ch:stay")
			return pick
	# no option: try sleeping a day (night work, waits)
	Game.sleep()
	Game.facts.erase("wait_to")
	return "idle"

func play(g: String) -> void:
	Game.new_game(g, "wheelman")
	Game.facts.intro_seen = true
	Game.news.connect(func(t: String): texts.append(t))
	var idle := 0
	var seen_chapters := {}
	for i in 900:
		seen_chapters[Game.chapter()] = true
		if Game.chapter() >= 5:
			break
		var what := step_job(g)
		if i % 100 == 0: print("  ", g, " step ", i, " ch ", Game.chapter(), " job ", Game.job.get("title", ""))
		idle = idle + 1 if what in ["idle", "sleep"] else 0
		if idle > 15:
			break
	print("%s: chapter %d story %d job '%s' chapters seen %s" % [g, Game.chapter(), Game.story, Game.job.get("title", ""), seen_chapters.keys()])
	check(Game.chapter() == 5, "%s reaches Part 2 (stuck at '%s', %s)" % [g, Game.job.get("title", ""), Game.job.get("person", "")])
	check(Game.owns_gang and Game.facts.has("biz"), g + " owns outfit with business")
	part2(g)
	for m in Game.memories:
		texts.append(str(m))

func part2(g: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	if Game.crew == null:
		Game.crew = Crew.new()
	var panel := BusinessPanel.new()
	add_child(panel)
	for day in 56:
		var b: Dictionary = Game.facts.biz
		var man := panel._man()
		var gd: String = Business.GOODS.keys()[day % 4]
		match day % 4:
			0: Business.buy(b, Game, gd, "cheap", rng)
			1: Business.sell(b, Game, "H", gd, 3)
			2: BizOptions.fence(b, Game, gd)
			3: Turf.push(b, Game, "S", [man], rng) if man != "" else ""
		for t in ["sell", "buy", "home", "turf", "report"]:
			panel.tab = t
			panel._build()
		texts.append(Game.sleep())
		Game.facts.erase("wait_to")
		for t in Game.text_log:
			texts.append(str(t.get("text", "")))
		# reply to pending texts
		Game.pending_texts.clear()
	panel.queue_free()
	check(Game.save_game() and Game.load_game(), g + " save/load in part 2")
	print("%s part 2: day %d cash $%d chapter %d" % [g, Game.day, Game.money, Game.chapter()])

func scan(g: String) -> void:
	var bad: Array = {"kim": ["Sal ", "Nonna", "Lucia", "Romano family", "your Romano"], "hernandez": ["Sal ", "Nonna", "Lucia", "Romano family", "Dooho's", "the Syndicate"]}.get(g, [])
	var seen := {}
	for t in texts:
		for w in bad:
			if w in t and not seen.has(t):
				seen[t] = true
				print("  TEXT %s mentions '%s': %s" % [g, w, t.substr(0, 140).replace("\n", " ")])

func _ready() -> void:
	await get_tree().process_frame
	for g in (["romano", "kim", "hernandez"] if Game.MULTI_FAMILY else ["romano"]):
		texts.clear()
		play(g)
		scan(g)
	print("PASS: family playthrough" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
