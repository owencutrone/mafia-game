extends Node
## Nightclub test: run as a Driver autoload in a copy of the repo. Buys each club, runs nights, checks balance and rivals.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _run(id: String, nights: int, setup: Callable) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	Game.new_game("romano", "")
	Game._start_outfit(true)
	Game.money = 3000000
	var b: Dictionary = Game.facts.biz
	Game.day = 10
	Nightclub.buy(b, Game, id)
	setup.call(b, id)
	var start: int = Game.money
	for i in nights:
		Game.day += 1
		Nightclub.end_day(b, Game, rng)
		if i % 7 == 6:
			Nightclub.week(b, Game, rng)
		Nightclub.st(b).pending = {}
		Nightclub.st(b).erase("pending_poach")
		Nightclub.st(b).erase("pending_offer")
	print("%s: %d nights, net %d, buzz %.0f (%s)" % [id, nights, Game.money - start, float(Nightclub.club(b, id).buzz), Nightclub.tier_word(float(Nightclub.club(b, id).buzz))])
	return Game.money - start

func _ready() -> void:
	await get_tree().process_frame
	load("res://scripts/ui/nightlife_panel.gd")
	for id in Nightclub.CLUBS:
		var none := func(b, i): pass
		var basic := func(b, i):
			Nightclub.book(b, i, "wend", "gloria" if Nightclub.CLUBS[i].genre != "disco" else "ricky")
			Nightclub.hire_bouncer(b, Game, i)
			Nightclub.hire_bartender(b, Game, i)
		var star := func(b, i):
			Nightclub.book(b, i, "wend", "cleo")
			Nightclub.book(b, i, "week", "nova")
			Nightclub.set_genre(b, i, "disco")
			Nightclub.hire_bouncer(b, Game, i)
			Nightclub.hire_bartender(b, Game, i)
			Nightclub.hire_bartender(b, Game, i)
		print("-- idle")
		_run(id, 30, none)
		print("-- decent")
		var n: int = _run(id, 30, basic)
		check(n > 0, id + " decent play is profitable")
		print("-- stars")
		_run(id, 30, star)
	# rivals
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Game.new_game("romano", "")
	Game._start_outfit(true)
	Game.money = 3000000
	var b: Dictionary = Game.facts.biz
	Game.day = 10
	check(Nightclub.buy(b, Game, "rust").begins_with("The papers"), "buy")
	check(Nightclub.rivals(b).size() == 2, "two rivals")
	check(Nightclub.buy(b, Game, "rust").begins_with("You already"), "no dupes")
	var rid: String = Nightclub.rivals(b)[0]
	print(Nightclub.attack(b, Game, rid, "rumour", rng))
	print(Nightclub.buy(b, Game, rid))
	check(Nightclub.mine(b).size() == 2, "bought a rival out")
	print(Nightclub.contract(b, Game, "rust", "cleo") if false else "")
	Nightclub.st(b).pending_poach = {"club": "rust", "slot": "wend", "dj": "gloria", "rival": Nightclub.rivals(b)[0]}
	Nightclub.club(b, "rust").slots.wend = "gloria"
	print(Nightclub.counter_poach(b, Game, false))
	for i in 40:
		Game.day += 1
		var m := Business.end_day(b, Game, rng) if false else Nightclub.end_day(b, Game, rng)
		Nightclub.st(b).pending = {}
	check(Backroom.club(b).get("name", "") != "", "backroom informed")
	check(Fronts.external_cap(b) > 0, "wash capacity registered")
	print("ladder ", Nightclub.st(b).ladder, " log ", Nightclub.st(b).log.slice(-2))
	var panel := BusinessPanel.new()
	add_child(panel)
	panel.tab = "nightlife"
	for sub in ["tonight", "door", "book", "bar", "vip", "staff", "rival"]:
		panel.nsub = sub
		panel._build()
		await get_tree().process_frame
	check(panel.get_child_count() > 0, "nightlife panel builds every sub-tab")
	Nightclub.st(b).clubs.clear()
	panel._build()
	await get_tree().process_frame
	# save-safe
	JSON.stringify(b.nc)
	print("NIGHTCLUB TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
