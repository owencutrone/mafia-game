extends Node
## Hideout upgrades, the detective's case, and save/load of every Part 2 / casino state.
## Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	Game.new_game("romano", "")
	Game.money = 50000
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	Game.crew = Crew.new(); Game.crew.hire_known("tony"); Game.crew.hire_known("vince")
	print(HeatCase.buy(b, Game, "lookout"))
	check(HeatCase.has(b, "lookout") and HeatCase.buy(b, Game, "lookout").begins_with("You already"), "upgrade bought once")
	# heat builds the case through the stages, with warnings
	b.heat = 120.0
	var warned := []
	for d in 40:
		b.heat = 120.0
		Game.day += 1
		var m := HeatCase.end_day(b, Game, rng)
		if m != "": warned.append(m)
		if HeatCase.stage(b) >= 3: break
	print("\n".join(warned))
	check(HeatCase.stage(b) == 3 and warned.size() >= 3, "case climbs with warnings (stage %d)" % HeatCase.stage(b))
	# responses
	print(HeatCase.lay_low(b, Game))
	var p0 := float(HeatCase.case(b).points)
	Game.day += 1; HeatCase.end_day(b, Game, rng)
	check(float(HeatCase.case(b).points) < p0, "laying low cools the case")
	b.lots = [{"good": "booze", "qty": 10, "quality": 3, "bad": false, "sup": "x"}]
	var f := HeatCase.frame(b, Game, "hernandez", "tony", rng)
	print(f)
	check(Business.stock(b) == 7, "framing plants 3 boxes")
	Game.crew.members.tony.hurt_until_day = -1
	print(HeatCase.pay_off(b, Game, rng))
	# raid: compartments keep 20 boxes, the safe keeps the cash
	HeatCase.buy(b, Game, "compartments"); HeatCase.buy(b, Game, "safe")
	b.lots = [{"good": "booze", "qty": 10, "quality": 3, "bad": false, "sup": "x"}]
	var cash := Game.money
	print(HeatCase.raid(b, Game))
	check(Business.stock(b) == 10 and Game.money == cash, "compartments and safe protect you")
	b.hideout_up = []
	b.lots = [{"good": "booze", "qty": 10, "quality": 3, "bad": false, "sup": "x"}]
	print(HeatCase.raid(b, Game))
	check(Business.stock(b) == 0 and Game.money < cash, "no upgrades: raid takes stock and cash")

	# save/load keeps every new system
	b.hideout_up = ["safe", "security"]
	BizOptions.stash(b, "booze", 0, "trunk")
	Turf.state(b)
	Turf.deal(b, Game, "santos", "partnership")
	Casino.state(Game).rel = 25
	Poker.sit(Game, "floor"); Poker.deal(Game, rng)
	var before := JSON.stringify(Game.facts, "", true)
	check(Game.save_game(), "saved")
	Game.facts = {}
	check(Game.load_game(), "loaded")
	var after := JSON.stringify(Game.facts, "", true)
	check(Game.facts.biz.hideout_up == ["safe", "security"], "hideout saved")
	check(Game.facts.biz.has("case") and Game.facts.biz.has("turf"), "case and turf saved")
	check(int(Game.facts.casino.rel) == 25, "casino saved")
	check(Game.facts.has("poker") and Game.facts.poker.seats.size() == 5, "poker table saved")
	Poker.act(Game, "fold", 0, rng)   # a loaded table still plays
	check(HeatCase.stage(Game.facts.biz) >= 0 and Turf.report(Game.facts.biz, Game).size() > 3, "loaded state works")
	# the tab builds
	var panel := BusinessPanel.new(); add_child(panel)
	panel.visible = true; panel.tab = "heat"; panel._build()
	await get_tree().process_frame
	check(panel.get_child_count() > 0, "heat tab builds")
	print("PASS: heat case" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
