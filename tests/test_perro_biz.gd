extends Node
## Run as an autoload (Driver) in a copy of the project: godot --headless
## Santo Perro business: story-period unlocks, daily cap, no hazards; the four Part 2 starts survive 60 days and a save round trip.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _fresh() -> void:
	Game.new_game("jackson", "", false, "perro")
	Missions.reset()

func _ready() -> void:
	await get_tree().process_frame
	Settings.text_speed = 0
	# ---- story period
	_fresh()
	check(not Game.facts.has("biz"), "no business before the first unlock")
	Missions.st().unlocked.append("goods")
	PerroBiz.on_unlock("goods")
	var b: Dictionary = Game.facts.biz
	check(b.campaign and PerroBiz.quiet(b), "campaign business is quiet")
	check(BusinessPanel.tab_unlocked("sell", b, 1) and BusinessPanel.tab_unlocked("buy", b, 1), "goods opens Sell and Buy")
	check(not BusinessPanel.tab_unlocked("fronts", b, 40) and not BusinessPanel.tab_unlocked("turf", b, 40) and not BusinessPanel.tab_unlocked("hire", b, 40), "other tabs stay shut even late")
	check(not BusinessPanel.tab_unlocked("fronts", b, 40, true), "an alert cannot open a shut tab")
	Missions.st().unlocked.append("fronts")
	check(BusinessPanel.tab_unlocked("fronts", b, 1), "fronts opens by flag")
	check(Game.text_log.size() + Game.pending_texts.size() >= 1, "first-use text sent")
	# the story opens features under its own names (m10 says "nightlife", m16 "production"): every alias opens its tabs
	check(not BusinessPanel.tab_unlocked("nightlife", b, 40) and not BusinessPanel.tab_unlocked("house", b, 40), "club tabs shut before the story opens them")
	Missions.st().unlocked.append("nightlife")
	check(BusinessPanel.tab_unlocked("nightlife", b, 1) and BusinessPanel.tab_unlocked("house", b, 1), "story unlock 'nightlife' opens the club tabs")
	Missions.st().unlocked.append("production")
	check(BusinessPanel.tab_unlocked("make", b, 1) and BusinessPanel.tab_unlocked("home", b, 1), "story unlock 'production' opens the hideout tabs")
	# daily cap: chapter 1 is $300
	Game.facts.chapter = 1
	b.lots = [{"good": "cigarettes", "qty": 60, "sup": "solid", "bad": false, "cost": 10}]
	Game.money = 100
	var before: int = Game.money
	Business.sell(b, Game, "D", "cigarettes", 8)
	check(Game.money - before <= 300, "chapter 1 cap holds: +%d" % (Game.money - before))
	PerroBiz.spend_room(b, 10000)
	check(PerroBiz.room(b) == 0, "cap used up")
	var line := Business.sell(b, Game, "D", "cigarettes", 1)
	check("tapped out" in line, "sale refused once capped")
	# 21 quiet days: no bills, no loans, no raids, heat case stays asleep
	Game.money = 500
	b.heat = 90.0
	for i in 21:
		Game.sleep()
	check(Game.money >= 500 and int(b.debt) == 0, "no bills or loan shark in the story: %d" % Game.money)
	check(float(HeatCase.case(b).points) <= 0.1, "no detective case during the story")
	check(PerroBiz.part2() == "", "still the story")
	# ---- the four starts
	for e in ["A", "B", "C", "D", "E"]:
		_fresh()
		Game.money = 1234
		Missions.st().unlocked.append("goods")
		PerroBiz.on_unlock("goods")
		check(PerroBiz.start(e), "start " + e)
		var pb: Dictionary = Game.facts.biz
		check(PerroBiz.part2() == e and not PerroBiz.quiet(pb), e + ": part 2, hazards back on")
		check(BusinessPanel.tab_unlocked("fronts", pb, 1) and BusinessPanel.tab_unlocked("turf", pb, 1), e + ": every tab open")
		check(Game.money == {"A": 15000, "B": 60000, "C": 40, "D": 25000, "E": 300}[e], e + ": starting cash")
		check(Fronts.owned(pb).has("laundromat") == (e != "C" and e != "E"), e + ": laundromat only if not C or E")
		check((Game.crew.members.has("dice")) == (e in ["A", "B"]) and Game.crew.members.has("kee") == (e != "C"), e + ": crew")
		if e == "C":
			check(Turf.owner(pb, "J") == "hernandez", "C: El Triangulo holds the Terrace")
		var start_money: int = Game.money
		var seen_cut := false
		for day in 60:
			Game.sleep()
			if day % 15 == 14:
				var m: int = Game.money
				check(Game.save_game() and Game.load_game(), e + ": save round trip day %d" % day)
				check(Game.money == m and PerroBiz.part2() == e and Game.facts.biz.has("p2"), e + ": state survives the save")
		var p2: Dictionary = Game.facts.biz.p2
		check(int(p2.week) >= 8, e + ": the weekly rule ran (%d weeks)" % int(p2.week))
		check(Game.money > -1000000, e + ": money sane %d" % Game.money)
		match e:
			"D":
				check(bool(p2.peace), "D: the peace holds while nobody is attacked")
				var msg := PerroBiz.attacked(Game.facts.biz, "kim")
				check(msg != "" and not bool(Game.facts.biz.p2.peace), "D: attacking ends the peace")
			"B":
				check(str(p2.rebel) == "kim", "B: the first crew rebels after six weeks")
			"A":
				check(int(p2.paid_weeks) + int(p2.owed) >= 8, "A: the Foundation was billed")
	# ---- Sascha's card shop works in a perro game, every day of 60, and there is always a way out
	_fresh()
	Game.money = 100000
	Game.facts.biz = {}
	for day in range(1, 61):
		Game.day = day
		var r: Dictionary = Game.talk("sascha")
		var menu: Array = r.options.duplicate()
		check(menu.size() >= 2, "sascha menu on day %d" % day)
		for o in menu:
			var a: Dictionary = Game.talk("sascha", str(o[1]))
			var labels: Array = a.options.map(func(x): return str(x[0]))
			check("Goodbye" in labels or str(o[1]) == "bye", "sascha day %d: '%s' still has a Goodbye" % [day, str(o[0])])
	# Rayven and Dooho Kim still talk for themselves
	for id in ["rayven", "dkim"]:
		check(Game.talk(id).text != "", id + " talks")
	# ---- hires: Perro faces, not the old pool
	_fresh()
	var pool := Hiring.pool(Game)
	check(pool.size() == 3 and pool.all(func(id): return Hiring.PERRO_CANDIDATES.any(func(c): return c.id == id)), "perro hiring pool is the new faces")
	print("PASS: perro biz" if ok else "FAILED: perro biz")
	get_tree().quit(0 if ok else 1)
