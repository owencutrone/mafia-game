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
	check(kinds.get("buy", 0) + kinds.get("rival", 0) == 3, "three clubs for sale")
	# buy a club: becomes owned
	Nightclub.buy(b, Game, "santos")
	pins = MapTravel.pins(Game, city)
	var owned := pins.filter(func(p): return p.kind == "owned")
	check(owned.size() == 1 and owned[0].id == "club", "bought club is owned pin")
	check(not MapTravel.dispatch_unlocked(Game), "dispatch locked with one club")
	check(MapTravel.dispatch(Game, "club").begins_with("You need two"), "dispatch refuses")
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
	var msg := MapTravel.dispatch(Game, "club")
	check(Game.money == m0 - MapTravel.DISPATCH_FEE and msg.contains("manager"), "dispatch pays: " + msg)
	check(MapTravel.dispatch(Game, "home").begins_with("You can only"), "dispatch only owned clubs")
	# overlay opens, selects, trips and arrives
	var screen := MapScreen.open(self, city)
	await get_tree().process_frame
	await get_tree().process_frame
	check(screen._pins.size() == pins.size(), "overlay pins")
	var got := []
	screen.arrived.connect(func(pid, hrs, news): got.append([pid, hrs, news]))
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
