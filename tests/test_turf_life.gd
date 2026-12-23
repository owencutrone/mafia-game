extends Node
## Gang turf alive on the map: owners follow Turf, moods follow feelings, gang cars follow turf and grudges,
## retaliation after a hit, lookouts, protection lines, and the view really spawns and draws it all.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	Game.new_game("romano", "")
	Game.money = 50000
	Game._start_outfit(false)
	Game.story = 5
	var b: Dictionary = Game.facts.biz
	Game.crew = Crew.new()
	Game.crew.hire_known("tony"); Game.crew.hire_known("paulie")
	# owners follow Turf, and shift after your actions
	var o := TurfLife.owners()
	check(o["X"] == "hernandez" and o["S"] == "", "start owners come from the map")
	Turf.buy_in(b, Game, "S")
	check(TurfLife.owners()["S"] == "you", "turf shifts after you buy a corner")
	check(TurfLife.protection_line("S") != "" and TurfLife.protection_line("X") == "", "your shops pay protection, theirs don't")
	# moods by standing
	Turf._change(b, "hernandez", -60)
	check(TurfLife.mood("hernandez") == "hostile", "wronged gang is hostile")
	Turf._change(b, "santos", 60)
	check(TurfLife.mood("santos") == "friend", "friend")
	check(TurfLife.react("hernandez", rng).line != "" and TurfLife.react("santos", rng).mood == "friend", "lookouts react by mood")
	# cars on rival turf, grudge cars anywhere, capped
	var in_x := TurfLife.car_wants([], "X")
	check(in_x.size() >= 1 and in_x[0].gang == "hernandez", "hostile turf sends its gang cars")
	check(TurfLife.car_wants([], "S").filter(func(w): return w.gang == "hernandez").size() >= 1, "grudge sends cars after you elsewhere")
	check(TurfLife.car_wants([], "D").size() <= TurfLife.MAX_CARS, "capped")
	var calm := TurfLife.car_wants([], "U")
	check(calm.filter(func(w): return w.gang == "santos").is_empty(), "friends send no cars")
	Turf._change(b, "kim", -70)
	check(TurfLife.car_wants([{"gang": "kim", "color": "2a9d8f"}, {"gang": "kim", "color": "2a9d8f"}], "X").size() <= TurfLife.MAX_CARS, "cap with vans")
	# lookout spots stay inside their block
	for by in City.BH:
		for bx in City.BW:
			for p: Vector2 in TurfLife.lookout_spots(bx, by):
				var blk := Rect2(Vector2(bx * City.BLOCK + City.RDW, by * City.BLOCK + City.RDW) * 48.0, Vector2.ONE * (City.BLOCK - City.RDW) * 48.0)
				check(blk.has_point(p), "lookout inside block %d,%d" % [bx, by])
	# war days, truces, grabs
	Turf._change(b, "kim", -100)
	var wd := 3
	check(TurfLife.war_gang(b, 4) == "", "no war on an ordinary day")
	check(TurfLife.war_gang(b, wd) != "", "a hated gang has a war day")
	Game.day = wd
	check(TurfLife.car_wants([], "D").size() == TurfLife.WAR_CARS, "war day fills the streets")
	var wg := TurfLife.war_gang(b, wd)
	Game.money = 50000
	Turf.deal(b, Game, wg, "truce")
	check(TurfLife.suppressed(b, wg) and TurfLife.war_gang(b, wd) != wg, "a truce ends the war day for that gang")
	var hold0: int = int(Turf.state(b).districts["M"].hold)
	var took := false
	for i in 8:
		Game.money = 50000
		Game.crew.members.tony.alive = true
		Turf.state(b).districts["M"].owner = "kim"
		Turf.state(b).districts["M"].hold = 60
		var line := TurfLife.grab(b, Game, "M", rng)
		check(line != "", "grab says something")
		if Turf.owner(b, "M") == "you" or int(Turf.state(b).districts["M"].hold) < 60:
			took = true
	check(took, "a grab sometimes cuts their hold")
	check(TurfLife.grab(b, Game, "S", rng).begins_with("This corner"), "can't grab your own corner")
	check(TurfLife.walker_tint("kim", 0).a > 0.0 and TurfLife.walker_tint("kim", 1).a == 0.0 and TurfLife.walker_tint("", 0).a == 0.0, "every third walker wears gang colours")
	# street events carry grab and truce, and resolve through the Director
	var evs: Array = StreetEvents.data().events.filter(func(e): return e.id in ["turf_grab", "turf_truce"])
	check(evs.size() == 2, "turf street events exist")
	Game.facts["gig_dist"] = "X"
	Turf.state(b).districts["X"].owner = "hernandez"
	Game.facts["event_card"] = {"id": "t", "title": "T", "text": "", "choices": [evs[0].choices[0].duplicate()]}
	check(Director.resolve(Game, 0) != "", "grab event resolves")
	# phone turf app builds
	var ph := PhoneScreen.new()
	add_child(ph)
	ph._app = "turf"
	ph._page()
	await get_tree().process_frame
	check(ph.get_child_count() > 0, "phone turf page builds")
	# the view spawns, hunts and draws
	var city := City.new()
	var view: Node2D = load("res://scripts/view/city_view.gd").new()
	view.set_city(city)

	view.player_pos = Vector2(20 * 48.0, 12 * 48.0)
	view.turf_owners = TurfLife.owners()
	view.gang_wants = TurfLife.car_wants([], "X")
	for i in 8:
		view._gang_t = 0.0
		view._sync_gang_cars(0.1)
	var gc: Array = view._cars.filter(func(c): return c.get("gang", false))
	check(gc.size() == view.gang_wants.size() and gc.size() > 0, "gang cars spawned for turf (%d)" % gc.size())
	check(gc.all(func(c): return c.get("gang_id", "") != ""), "gang cars know their gang")
	view.gang_wants = []
	for i in 8:
		view._gang_t = 0.0
		view._sync_gang_cars(0.1)
	check(view._cars.filter(func(c): return c.get("gang", false)).is_empty(), "cars leave when the heat is off")
	for i in 3:
		await get_tree().process_frame
	print("PASS: turf_life" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
