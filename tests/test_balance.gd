extends Node
## Balance simulation: a sensible player runs Part 2 for 20 weeks from the LEAVE start.
## Cash must neither starve (stuck in debt) nor snowball absurdly. Also checks rival AI and endings.
## Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func best_market(b: Dictionary, g: String) -> String:
	var best := "H"
	for d in Business.MARKETS:
		if Business.price(b, d, g) > Business.price(b, best, g):
			best = d
	return best

func run(seed_v: int, stayed: bool) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	seed(seed_v)
	Game.new_game("romano", "")
	Game.money = 45000 if stayed else 1500
	Game._start_outfit(stayed)
	Game.crew = Crew.new(); Game.crew.hire_known("vince")
	Game.people.vince.alive = true
	var weekly := []
	for day in 140:
		var b: Dictionary = Game.facts.biz
		# buy the good with the best margin we can afford, sell 6 a day, upgrade when rich
		var g := "booze" if day % 2 == 0 else "fakes"
		while Game.money > Business.buy_cost(g, "solid") + 300 and Business.stock(b) + Business.BUY_LOT <= int(Business.storage(b).cap) and Business.stock_of(b, g) < 12:
			Business.buy(b, Game, g, "solid", rng)
		Business.sell(b, Game, best_market(b, g), g, 6)
		if Game.crew.is_available("vince", Game.day):
			BizOptions.runner(b, Game, "H" if best_market(b, g) != "H" else "X", g, 6, "vince", rng)
		if Game.money > 8000 and int(b.storage) < Business.STORAGE.size() - 1 and Game.money > int(Business.STORAGE[int(b.storage) + 1].price) * 2:
			Business.upgrade(b, Game)
		for d in ["S", "B", "E"]:   # buy quiet corners when there's spare cash
			if Game.money > 3000 and Turf.owner(b, d) == "":
				Turf.buy_in(b, Game, d)
		if int(b.debt) > 0:
			Business.repay(b, Game)
		if HeatCase.stage(b) >= 2:
			HeatCase.lay_low(b, Game)
		Game.sleep()
		Game.facts.erase("wait_to")
		if day % 7 == 6:
			weekly.append(Game.money - int(Game.facts.biz.debt))
	return weekly

func _ready() -> void:
	await get_tree().process_frame
	for start in [[1, false], [2, false], [3, true]]:
		var w := run(start[0], start[1])
		print("%s start, seed %d, net worth by week: %s" % ["STAY" if start[1] else "LEAVE", start[0], str(w)])
		print("  raids %d, case %s, turf %s, ending %s" % [int(HeatCase.case(Game.facts.biz).raids), HeatCase.stage_name(Game.facts.biz), str(Turf.yours(Game.facts.biz)), Game.facts.biz.get("ending", "-")])
		check(w[7] >= w[0] * 2, "net worth at least doubles by day 56 (seed %d: %d -> %d)" % [start[0], w[0], w[7]])
		check(w[-1] > w[1], "grows over 20 weeks (seed %d)" % start[0])
		check(w[-1] < 2000000, "does not snowball past $2M in 20 weeks (seed %d)" % start[0])
		if not start[1]:
			check(w[3] > 0, "the leave start survives its first month (seed %d)" % start[0])
	# rival gangs move on their own
	var b: Dictionary = Game.facts.biz
	var rng := RandomNumberGenerator.new(); rng.seed = 8
	var news := []
	for wk in 10:
		news.append_array(RivalAI.week(b, Game, rng))
	print("rival news sample: ", news.slice(0, 5))
	check(news.size() >= 5, "rivals act (%d events in 10 weeks)" % news.size())
	# endings
	for d in ["S", "D", "E", "B", "U", "M"]:
		Turf.state(b).districts[d] = {"owner": "you", "hold": 50}
	check("skyline" not in Endgame.available(b, Game) and "city_hall" not in Endgame.available(b, Game), "tower/city hall endings locked at start")
	check(Endgame.next_step(b, Game) != "", "report names a next step")
	Tower.tw(b).open = true; Tower.tw(b).floors = ["law", "bank", "broker", "media"].map(func(k: String) -> Dictionary: return {"kind": k, "built": true})
	Politics.pol(b).wins = 2; Politics.pol(b).office = true
	check("skyline" in Endgame.available(b, Game) and "city_hall" in Endgame.available(b, Game), "skyline and city hall endings unlock")
	check("nightlife" not in Endgame.available(b, Game), "nightlife locked until all clubs owned")
	for cid in Nightclub.CLUBS:
		Nightclub.st(b).clubs[cid] = Nightclub.new_club("you")
	check("nightlife" in Endgame.available(b, Game), "nightlife empire unlocks with all clubs")
	check(Endgame.progress(b, Game).size() >= 6, "progress lines cover the new endings")
	check("kingpin" in Endgame.available(b, Game), "kingpin available with 6 districts")
	check(Endgame.take(b, Game, "kingpin") == "Kingpin" and b.ending == "kingpin", "take an ending")
	var panel := BusinessPanel.new(); add_child(panel)
	panel.visible = true; panel.tab = "report"; panel._build()
	await get_tree().process_frame
	check(panel.get_child_count() > 0, "ending screen builds")
	print("PASS: balance" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
