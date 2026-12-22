extends Node
## Sascha's card shop, Dooho Kim's deals and Rayven's parrot run (scripts/world/cameos.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	for id in ["sascha", "dkim", "rayven"]:
		check(Game.PEOPLE.has(id) and Game.people.has(id), id + " exists")
		check(Schedule.home_of(id) != "", id + " has a home room")
	check(City.PLACE_DEFS.has("cardshop") and Interiors.ROOMS.has("cardshop"), "card shop on the map with a room")
	# cards
	Game.money = 1000
	Game.day = 6
	var r: Dictionary = Game.talk("sascha")
	check(r.options.size() >= 4, "sascha menu")
	for i in 12:
		Game.talk("sascha", "pack")
	check(int(Cameos.cards(Game).packs) == 12 and Game.money < 1000, "packs bought")
	var n := 0
	for c in Cameos.SET:
		n += Cameos.count(Game, c[0])
	check(n == 36, "3 cards per pack (%d)" % n)
	var before: int = Game.money
	Game.talk("sascha", "dupes")
	check(Game.money >= before, "selling dupes does not cost money")
	# complete the set
	for c in Cameos.SET:
		if Cameos.count(Game, c[0]) == 0:
			Cameos._add(Game, c[0], 1)
	var m: int = Game.money
	var rr: Dictionary = {"text": "", "options": []}
	Cameos._check_set(Game, rr)
	check(Game.money == m + Cameos.SET_BONUS, "set bonus paid once")
	Cameos._check_set(Game, rr)
	check(Game.money == m + Cameos.SET_BONUS, "set bonus not paid twice")
	var shelf: Array = Cameos.shelf(Game.day)
	check(shelf.size() == 3, "shelf has 3 singles")
	Game.money = 5000
	var rs: Dictionary = Game.talk("sascha", "buy:" + str(shelf[0]))
	check(Game.money < 5000, "bought a single")
	# dooho jr
	Game.money = 600
	var rd: Dictionary = Game.talk("dkim")
	check(rd.options.size() == 2, "dk menu")
	Game.talk("dkim", "tip")
	check(Game.money > 600, "dk tip paid")
	var m2: int = Game.money
	Game.talk("dkim", "tip")
	check(Game.money == m2, "one tip a day")
	Game.talk("dkim", "invest:100")
	check(Game.money == m2 - 100 and Cameos.dk(Game).deals.size() == 1, "invested")
	Game.day += 3
	Game.talk("dkim")
	check(Cameos.dk(Game).deals.is_empty(), "deal resolved")
	# rayven parrot run
	Game.job = {}
	Game.talk("rayven", "parrot")
	check(Game.job.get("run", false) and Game.job.get("boss", "") == "rayven", "parrot run set")
	var dest: String = Game.job.person
	var pm: int = Game.money
	Game.talk(dest)
	Game.talk(dest, "deliver_run")
	check(Game.money > pm, "parrot run paid")
	check(not Game.facts.has("run_boss"), "no free-runs chain for rayven")
	for c in ["", "pack", "shelf", "sell", "dupes", "binder", "buy:nope"]: # you can always leave the card shop
		check(Game.talk("sascha", c).options.any(func(o): return o[1] == "bye"), "sascha has a goodbye after '%s'" % c)
	print("PASS" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
