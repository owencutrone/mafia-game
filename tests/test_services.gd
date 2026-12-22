extends Node
## Phone services + Part 2 heist prep test: run as a Driver autoload (like test_biz_options.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Game.new_game("romano", "")
	Game.money = 10000
	Game._start_outfit(false)
	Game.crew = Crew.new()
	Game.crew.hire_known("tony")
	Game.crew.hire_known("vince")
	var b: Dictionary = Game.facts.biz
	check(Services.available(Game), "services need a business")
	for sid in Services.LIST:
		if sid in ["evidence", "payoffs", "van", "election"]:
			continue # their own pages (tests/test_director.gd)
		check(Services.options(Game, sid).size() >= 3, sid + " has 3+ options")
	# services change things
	b.heat = 30.0
	var cash := Game.money
	check(Services.use(Game, "cleaner", "quick", rng) != "" and b.heat == 25.0 and Game.money == cash - 150, "quick clean: -5 heat, $150")
	check(Services.options(Game, "cleaner")[0].ok == false, "cooldown blocks a second wipe-down")
	Services.use(Game, "fixer", "cop", rng)
	check(b.heat == 17.0, "beat cop -8 heat")
	check(not Services.options(Game, "lawyer")[1].ok, "no wiretap, no motion")
	Services.use(Game, "lawyer", "bail", rng)
	check(Services.svc(Game).bail, "bail fund set")
	Services.use(Game, "dealer", "drill", rng)
	check(Services.has_gear(Game, "drill"), "drill delivered")
	cash = Game.money
	check(not Services.options(Game, "dealer")[1].ok, "no gun yet, no vest")
	Game.facts.first_gun = true
	Services.use(Game, "dealer", "vest", rng)
	check(Shops.heist_hp(Game) == 4 and Game.money == cash - 250, "vest bought once, charged once")
	Services.use(Game, "taxi", "cab:docks", rng)
	check(Game.facts.taxi_to == "docks", "taxi sets destination")
	Game.money = 5
	check(not Services.options(Game, "dealer")[1].ok, "too poor for sights")
	Game.money = 10000
	# heist prep
	check(HeistJob.start(Game, "bank") != "", "plan the bank")
	var p := HeistJob.plan(Game)
	var blind := HeistJob.score(Game, p)
	HeistJob.prep(Game, "blueprints", rng)
	HeistJob.prep(Game, "safecracker", rng)
	HeistJob.prep(Game, "wheelman", rng)
	check(HeistJob.score(Game, p) < blind - 3.0, "prep lowers the risk")
	check(HeistJob.crack_scale(Game) == 0.4 and p.intel == 2 and p.ride == 3, "prep effects recorded")
	check(HeistJob.prep(Game, "wheelman", rng) != "", "can't hire the wheelman twice")
	# the scene reads the plan
	Game.facts.chapter = 4
	check(HeistJob.launch(Game) == "" and Game.facts.go_heist, "launch flags the heist")
	check(p.crew.size() == 2, "two men go along")
	get_tree().change_scene_to_file("res://scenes/heist.tscn")
	for i in 5:
		await get_tree().process_frame
	var h = get_tree().current_scene
	check(h.job and h.title == "First National Night Vault", "scene is the planned job")
	check(h.CRACK < h.CRACK_BASE * 0.5, "safecracker + drill speed the safe")
	check(h.floors[0].guards.size() == 2 and h.floors[1].guards.size() == 2, "intel removed guards")
	check(h.floors[0].guards.all(func(g): return g.tier == 1), "bank guards are tougher")
	# outcomes depend on prep and crew
	h.set_process(false)
	var before := Game.money
	h.crew[0].state = "fine"
	h.crew[0].down = true # left behind: bail fund gets him out
	h.crew[1].hp = 1 # hurt
	h._end(true, "")
	check(Game.money - before > 25000, "bank pays big")
	check(not Services.svc(Game).bail, "bail fund used")
	check(Services.svc(Game).gear.is_empty(), "gear consumed")
	check(HeistJob.plan(Game).is_empty() and Game.facts.heist_cd > Game.day, "plan cleared, cooldown set")
	check(not Game.crew.is_available(h.crew[1].id, Game.day), "wounded man laid up")
	check(HeistJob.start(Game, "jeweler").contains("buzzing"), "cooldown blocks the next job")
	# a failure costs the prep and kills nobody by itself
	Game.facts.heist_cd = 0
	HeistJob.start(Game, "jeweler")
	var res := {"ok": false, "alarm": true, "crew": {"vince": "dead"}}
	var msg := HeistJob.finish(Game, res, rng)
	check(not Game.crew.members.vince.alive and msg.contains("No money"), "failed job, dead man")
	print("SERVICES TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
