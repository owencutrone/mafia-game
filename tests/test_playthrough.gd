extends Node
## Crawler: for each playable family, follow the job marker from New game, always picking the
## first option (and trying the others when stuck), sleeping when told to. Reports where it stalls.
## Then runs the Part 2 loop for 8 weeks with every business, turf and report action, saving
## and loading halfway. Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func crawl(g: String) -> void:
	Game.new_game(g, "wheelman")
	Game.facts.intro_seen = true
	var last := ""
	var stuck := 0
	var titles := []
	for step in 400:
		if Game.chapter() >= 3:
			break
		var who: String = Game.job.get("person", "")
		var title: String = Game.job.get("title", "")
		if title != last:
			titles.append(title)
			last = title
			stuck = 0
		else:
			stuck += 1
		if stuck > 25:
			break
		if Game.job.get("place", "") == "home" or who == "":
			Game.sleep()
			Game.facts.erase("wait_to")
			continue
		if not Game.people.has(who) or not Game.people[who].alive:
			print("  dead or unknown job person: ", who)
			break
		if Game.job.get("run", false):
			Game.item = Game.job.get("item", "")
		var r: Dictionary = Game.talk(who, "")
		for depth in 8:   # follow the conversation down its options
			var opts: Array = r.get("options", [])
			if opts.is_empty():
				break
			r = Game.talk(who, opts[(stuck + depth) % opts.size() if depth == 0 else 0][1])
		if stuck > 10:
			Game.respect += 20   # grind: pretend the player did free runs
	print("%s: chapter %d, story %d, last job '%s' (%d jobs seen)" % [g, Game.chapter(), Game.story, last, titles.size()])
	check(Game.chapter() >= 2, g + " reaches chapter 2 by following jobs (stalled at '%s')" % last)

func part2() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	Game.new_game("romano", "")
	Game.money = 1500
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	if Game.crew == null:
		Game.crew = Crew.new()
	for id in ["tony", "paulie", "vince"]:
		Game.crew.hire_known(id)
	var panel := BusinessPanel.new()
	add_child(panel)
	for day in 56:
		b = Game.facts.biz
		var man := panel._man()
		var g: String = Business.GOODS.keys()[day % 4]
		match day % 7:
			0: Business.buy(b, Game, g, "cheap", rng)
			1: BizOptions.steal(b, Game, g, man, rng) if man != "" else ""
			2: Business.sell(b, Game, "H", g, 3)
			3: BizOptions.runner(b, Game, "D", g, 3, man, rng) if man != "" else ""
			4: Turf.push(b, Game, "S", [man], rng) if man != "" else ""
			5: Turf.hit(b, Game, "hernandez", "street", man, rng) if man != "" else ""
			6: BizOptions.fence(b, Game, g)
		for t in ["sell", "buy", "home", "turf", "report"]:
			panel.tab = t
			panel._build()
		Game.sleep()
		Game.facts.erase("wait_to")
		if day == 28:
			check(Game.save_game() and Game.load_game(), "save/load mid part 2")
			check(Game.facts.has("biz") and Game.facts.biz.has("turf"), "biz and turf survive load")
	print("Part 2 after 8 weeks: day %d, cash $%d, heat %d, debt %d, turf %s" % [Game.day, Game.money, roundi(float(Game.facts.biz.heat)), int(Game.facts.biz.debt), Turf.yours(Game.facts.biz)])
	print("\n".join(Turf.report(Game.facts.biz, Game)))

func _ready() -> void:
	await get_tree().process_frame
	for g in (["romano", "kim", "hernandez"] if Game.MULTI_FAMILY else ["romano"]):
		crawl(g)
	part2()
	print("PASS: playthrough" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
