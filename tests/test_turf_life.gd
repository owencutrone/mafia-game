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
	# the view spawns, hunts and draws
	var city := City.new()
	var view: Node2D = load("res://scripts/view/city_view.gd").new()
	view.set_city(city)

	view.player_pos = Vector2(20 * 48.0, 12 * 48.0)
	view.turf_owners = TurfLife.owners()
	view.gang_wants = TurfLife.car_wants([], "X")
	for i in 5:
		view._gang_t = 0.0
		view._sync_gang_cars(0.1)
	var gc: Array = view._cars.filter(func(c): return c.get("gang", false))
	check(gc.size() == view.gang_wants.size() and gc.size() > 0, "gang cars spawned for turf (%d)" % gc.size())
	check(gc.all(func(c): return c.get("gang_id", "") != ""), "gang cars know their gang")
	view.gang_wants = []
	for i in 5:
		view._gang_t = 0.0
		view._sync_gang_cars(0.1)
	check(view._cars.filter(func(c): return c.get("gang", false)).is_empty(), "cars leave when the heat is off")
	for i in 3:
		await get_tree().process_frame
	print("PASS: turf_life" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
