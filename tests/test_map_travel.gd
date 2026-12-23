extends Node
## Business city map logic (MapTravel) and the overlay: pins, trip time, street event, manager dispatch, M key.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL ", m)
func _ready() -> void:
	Game.new_game("romano")
	await get_tree().process_frame
	var city := City.new()
	Game.facts.known = City.DISTRICTS.keys()
	var b := Business.start(false, 50000)
	Game.facts.biz = b
	Game.money = 2000000
	var pins := MapTravel.pins(Game, city)
	check(pins.size() > 20, "many pins (%d)" % pins.size())
	var kinds := {}
	for p in pins:
		kinds[p.kind] = int(kinds.get(p.kind, 0)) + 1
	check(kinds.get("home", 0) == 1, "home pin")
	check(kinds.get("buy", 0) == 3 + Sites.SITES.size() + Fronts.FRONTS.size(), "clubs, sites and fronts for sale (%s)" % str(kinds))
	# buy a club: becomes owned
	Nightclub.buy(b, Game, "santos")
	pins = MapTravel.pins(Game, city)
	var owned := pins.filter(func(p): return p.kind == "owned")
	check(owned.size() == 1 and owned[0].id == "club" and owned[0].ref == ["club", "santos"], "bought club is owned pin")
	check(not MapTravel.dispatch_unlocked(Game), "dispatch locked with one club")
	check(MapTravel.dispatch(Game, ["club", "santos"]).begins_with("Own two"), "dispatch refuses")
	# trip time
	var est := MapTravel.estimate(city, city.places.home.door, "club")
	check(est.ok and est.hours >= MapTravel.MIN_HOURS, "estimate ok %s" % str(est))
	check(MapTravel.estimate(city, city.places.club.door, "club").tiles == 0, "already there")
	check(not MapTravel.estimate(city, Vector2i(0, 0), "club").ok, "no road from the forest")
	# street event
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen := 0
	var cash0 := Game.money
	for i in 200:
		var ev := MapTravel.street_event(Game, rng)
		if not ev.is_empty():
			seen += 1
			check(ev.text != "", "event text")
	check(seen > 30 and seen < 90, "events roughly 30%% (%d)" % seen)
	check(abs(Game.money - cash0) < 200 * 40, "event cash small")
	# second club unlocks dispatch
	Nightclub.buy(b, Game, "velvet")
	check(MapTravel.dispatch_unlocked(Game), "dispatch unlocked with two")
	var h0: float = Game.hour()
	var m0 := Game.money
	var msg := MapTravel.dispatch(Game, ["club", "santos"])
	check(Game.money == m0 - MapTravel.DISPATCH_FEE and msg.contains("manager"), "dispatch pays: " + msg)
	check(MapTravel.dispatch(Game, ["site", "farm"]).begins_with("You can only"), "dispatch only owned")
	# buy a site and a front from the map, dispatch to them, tiers grow
	var pins2 := MapTravel.pins(Game, city)
	var cellar: Dictionary = pins2.filter(func(p): return p.ref == ["site", "cellar"])[0]
	check(cellar.kind == "buy" and cellar.id != "", "cellar pin for sale")
	Game.facts.biz.day_unlock = true
	var rng2 := RandomNumberGenerator.new()
	var bm := MapTravel.buy(Game, cellar, rng2)
	check(Sites.owned(b).has("cellar") or bm == "Not for sale to you yet.", "buy site: " + bm)
	if not Sites.owned(b).has("cellar"):
		Sites.buy(b, Game, "cellar")
	var vend: Dictionary = pins2.filter(func(p): return p.ref == ["front", "vending"])[0]
	MapTravel.buy(Game, vend, rng2)
	if not Fronts.st(b).fronts.has("vending"):
		Fronts.buy(b, Game, "vending", rng2)
	check(MapTravel.empire(Game) == 4 and MapTravel.tier(Game) == 2, "empire 4 is tier 2")
	check(MapTravel.fee(Game) == 100, "tier 2 cheaper")
	b.heat = 40.0
	MapTravel.dispatch(Game, ["site", "cellar"])
	check(float(b.heat) == 28.0, "site dispatch cuts heat, tier 2 doubles")
	check(MapTravel.dispatch(Game, ["front", "vending"]).contains("books"), "front dispatch")
	check(MapTravel.interior_for(["front", "vending"]) == "front_vending" and MapTravel.interior_for(["club", "x"]) == "", "interior ids")
	Sites.buy(b, Game, "garage")
	Sites.buy(b, Game, "farm")
	check(MapTravel.tier(Game) == 3, "six properties is tier 3")
	check(MapTravel.dispatch_all(Game, MapTravel.pins(Game, city)).contains("6 visits"), "visit all")
	# overlay opens, selects, trips and arrives
	var screen := MapScreen.open(self, city)
	await get_tree().process_frame
	await get_tree().process_frame
	check(screen._pins.size() == pins.size(), "overlay pins")
	var got := []
	screen.arrived.connect(func(pid, hrs, news, _ref): got.append([pid, hrs, news]))
	Game.player_tile = city.places.home.door
	var idx := -1
	for i in screen._pins.size():
		if screen._pins[i].id == "club":
			idx = i
	screen._select(idx)
	screen._start_trip(idx)
	check(not screen._trip.is_empty(), "trip started")
	var t := 0.0
	while is_instance_valid(screen) and t < 6.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	check(got.size() == 1 and got[0][0] == "club" and got[0][1] > 0.0, "arrived at the club")
	get_tree().paused = false
	print("map travel test done, fails=", fails)
	get_tree().quit(1 if fails > 0 else 0)
