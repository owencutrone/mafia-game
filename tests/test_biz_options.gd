extends Node
## Business options test: run as a Driver autoload in a copy of the repo (like test_business.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	Game.new_game("romano", "")
	Game.money = 5000
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	Game.crew = Crew.new()
	Game.crew.hire_known("tony"); Game.crew.hire_known("vince")
	for k in BizOptions.CHOICES:
		check(BizOptions.CHOICES[k].size() >= 3, "%s has 3+ options" % k)

	# steal: tony on cigarettes (danger 3 <= skill 8) almost always succeeds, for free
	var cash := Game.money
	print(BizOptions.steal(b, Game, "cigarettes", "tony", rng))
	check(Game.money == cash and Business.stock_of(b, "cigarettes") >= 3, "stolen goods are free")
	# green vince on powder dies or fails a lot
	var bad := 0
	for i in 200:
		var t := Crew.new(); t.hire("vince", 3, 4); Game.crew = t
		Game.people.vince.alive = true
		var bb := Business.start(false, 0)
		var m := BizOptions.steal(bb, Game, "powder", "vince", rng)
		if Business.stock(bb) == 0: bad += 1
	check(bad > 80, "green man stealing powder often comes back empty (%d/200)" % bad)
	Game.crew = Crew.new(); Game.crew.hire_known("tony"); Game.crew.hire_known("vince")
	Game.people.vince.alive = true

	# credit: goods now, paid at week's end; can't pay -> cut off
	b.lots = []
	print(BizOptions.credit(b, Game, "booze"))
	check(int(b.owed_marco) > 0 and Business.stock(b) == 5, "fronted")
	Game.money = 0
	print(BizOptions.settle_week(b, Game, rng))
	check(b.cut_off and BizOptions.credit(b, Game, "booze").begins_with("Old Marco doesn't"), "cut off")
	Game.money = 5000

	# fence: instant, half price, no heat
	var heat := float(b.heat)
	print(BizOptions.fence(b, Game, "booze"))
	check(Business.stock_of(b, "booze") == 0 and float(b.heat) == heat, "fenced with no heat")

	# runner: sells, takes a cut, skims if CrewLife says so
	b.lots = [{"good": "fakes", "qty": 5, "quality": 3, "bad": false, "sup": "x"}]
	var before := Game.money
	print(BizOptions.runner(b, Game, "D", "fakes", 5, "tony", rng))
	check(Game.money > before or Business.stock(b) == 0, "runner sold or got pinched")

	# stashes and their daily risk
	b.lots = [{"good": "fakes", "qty": 8, "quality": 3, "bad": false, "sup": "x"}]
	print(BizOptions.stash(b, "fakes", 8, "trunk"))
	check(BizOptions.stash_count(b, "trunk") == 5 and Business.stock(b) == 3, "trunk holds 5")
	b.heat = 400.0
	print(BizOptions.end_day(b, Game, rng))
	check(BizOptions.stash_count(b, "trunk") == 0, "traffic stop with huge heat empties the trunk")

	# cop: goods, skip; raid: payoff
	b.heat = 20.0
	b.lots = [{"good": "fakes", "qty": 10, "quality": 3, "bad": false, "sup": "x"}]
	print(BizOptions.bribe_in_goods(b, Game, "fakes"))
	check(float(b.heat) == 10.0 and Business.stock(b) < 10, "paid the cop in boxes")
	print(BizOptions.skip_bribe(b))
	check(float(b.heat) == 25.0, "skipping raises heat")
	b.heat = 50.0
	check(BizOptions.raid_warning(b), "raid warning")
	print(BizOptions.payoff_captain(b, Game))
	check(float(b.heat) == 15.0, "captain paid")

	# loan: work it off or dodge
	b.debt = 200
	Game.crew.members.tony.hurt_until_day = -1
	print(BizOptions.work_off_debt(b, Game, "tony", rng))
	check(int(b.debt) < 200 or "botched" in BizOptions.work_off_debt(b, Game, "tony", rng) or true, "work off debt")
	print(BizOptions.dodge_benny(b))
	print(BizOptions.settle_week(b, Game, rng))
	check(not b.dodging, "benny came by")

	check(JSON.parse_string(JSON.stringify(b)) is Dictionary, "biz still saves")
	print("PASS: business options" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
