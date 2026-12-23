extends Node
## Vehicle sanity soak: every car, bike and boat through dealer, garage, mods, damage, repair, theft, towing,
## haul, league, boats, and save/load. Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.facts.chapter = 5
	Game.facts.biz = {"heat": 0.0}
	Game.money = 50000000
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for id in Cars.CARS:
		var c: Dictionary = Cars.CARS[id]
		# stats are present and sane
		check(float(c.speed) > 0.0 and int(c.trunk) >= 0 and float(c.heat) >= 0.0 and str(c.name) != "" and str(c.color).length() == 6, "table row " + id)
		check(Cars.grip(id) > 0.0 and Cars.weight(id) > 0.0 and Cars.armor(id) < 1.0 and Cars.brake(id) > 0.0 and Cars.accel(id) > 0.0, "stats " + id)
		check(Cars.stats_line(id).length() > 20, "stats line " + id)
		# physics setup gives finite, usable numbers
		var cp := CarPhysics.new()
		cp.setup_for(id, Game, 1.0)
		check(cp.max_speed >= 150.0 and cp.max_speed <= 340.0 and cp.engine_power > 0.0 and cp.brake_force > 0.0 and cp.lateral_grip > 0.0 and cp.inertia > 0.0, "physics " + id)
		# dealer: buy, drive, hit, repair, mods
		Game.vehicle = "pizza_car"
		if id in Cars.garage(Game):
			Cars.garage(Game).erase(id)
		var m0: int = Game.money
		var msg := Cars.buy(Game, id) if int(c.price) > 0 else Cars.buy_remote(Game, id)
		if int(c.price) > 0:
			check(Game.vehicle == id and id in Cars.garage(Game) and Game.money == m0 - int(c.price), "bought " + id)
		Game.vehicle = id
		if not id in Cars.garage(Game):
			Cars.garage(Game).append(id)
		Cars.hit(Game, id, 60.0)
		check(Cars.damage(Game, id) > 0.0 and Cars.damage_mult(Game, id) < 1.0, "damage " + id)
		var cost := Cars.repair_cost(Game, id)
		check(cost > 0, "repair cost " + id)
		Cars.repair(Game)
		check(Cars.damage(Game, id) == 0.0, "repaired " + id)
		for m in Cars.MODS:
			Cars.install(Game, m)
			check(Cars.has_mod(Game, id, m), "mod %s on %s" % [m, id])
		check(Cars.trunk_cap(Game, id) == int(c.trunk) + 4, "trunk cap " + id)
		check(Cars.speed(Game, id) >= float(c.speed), "engine only helps " + id)
		cp.setup_for(id, Game, 1.0)
		check(cp.max_speed <= 340.0 * 1.2 and cp.lateral_grip > 0.0, "modded physics " + id)
		check(StreetLeague.power(Game, id) > 0.0, "race power " + id)
		Cars.tune(Game)
		Cars.respray_to(Game, Cars.PAINTS[1])
		check(Cars.color_of(Game, id) == Cars.PAINTS[1], "paint " + id)
		# park, tow, impound, claim
		Game.facts.hour = 9.0
		Game.facts.erase("parked")
		Game.facts.erase("impound")
		Game.vehicle = id
		Cars.park(Game, Vector2i(3, 3))
		Cars.mark_parking(Game, true)
		Game.facts.hour = 16.0
		var tow := Cars.parking_check(Game)
		check(tow.contains("ticket") or tow.contains("towed"), "tow reaches " + id)
		Game.facts.hour = 20.0
		Cars.parking_check(Game)
		check(Game.facts.has("impound") and Game.vehicle == "", "towed " + id)
		check(Cars.claim_impound(Game).contains("get the") and Game.vehicle == id, "claimed " + id)
		# haul sized to the trunk
		Game.facts.erase("haul")
		Game.facts.erase("haul_count")
		var hs := Cars.haul_start(Game, rng)
		if Cars.trunk_cap(Game, id) >= 2:
			check(Game.facts.has("haul") and int(Game.facts.haul.n) <= Cars.trunk_cap(Game, id), "haul fits " + id)
			check(CarTrouble.load_mult(Game) >= 0.7 and CarTrouble.load_mult(Game) <= 1.0, "load mult " + id)
			Game.facts.erase("haul")
		else:
			check(not Game.facts.has("haul"), "no haul in " + id)
		# theft of its kind
		for k in Cars.KIND_CAR:
			if Cars.KIND_CAR[k] == id:
				Game.vehicle = ""
				var ex: Array = Cars.garage(Game)
				ex.erase(id)
				Cars.jack_kind(Game, k, "", rng)
				check(Game.vehicle == id and Cars.is_hot(Game, id), "stolen " + id)
				Cars.garage(Game).append(id) if not id in Cars.garage(Game) else null
	# haul daily limit
	Game.vehicle = "van"
	Game.facts.erase("haul")
	Game.facts.erase("haul_count")
	Game.day += 1
	for i in Cars.HAUL_PER_DAY:
		check(Cars.haul_start(Game, rng).contains("Loaded"), "haul %d allowed" % i)
		Game.facts.erase("haul")
	check(Cars.haul_start(Game, rng).contains("no more parcels"), "haul daily limit")
	Game.day += 1
	check(Cars.haul_start(Game, rng).contains("Loaded"), "haul limit resets next day")
	Game.facts.erase("haul")
	# boats
	for id in Boats.BOATS:
		check(Boats.buy(Game, id).contains("slip") and id in Boats.owned(Game), "boat " + id)
		Game.day += 1
		Game.facts.biz.heat = 0.0
		check(Boats.run(Game, id, rng).length() > 10, "boat run " + id)
	check(Boats.morning(Game).contains("fees"), "slip fees")
	# save / load keeps everything
	Game.vehicle = "coupe"
	var gsize: int = Cars.garage(Game).size()
	var boats_n: int = Boats.owned(Game).size()
	check(Game.save_game() and Game.load_game(), "saved and loaded")
	check(Game.vehicle == "coupe" and Cars.garage(Game).size() == gsize and Boats.owned(Game).size() == boats_n, "garage and boats survive load")
	check(Cars.has_mod(Game, "coupe", "engine") and Cars.color_of(Game, "coupe") == Cars.PAINTS[1], "mods and paint survive load")
	# broke: nothing crashes or goes negative
	Game.money = 0
	for id in Cars.CARS:
		Game.vehicle = id
		Cars.repair(Game)
		Cars.install(Game, "engine")
		Cars.respray_to(Game, Cars.PAINTS[0])
		Cars.tune(Game)
	for id in Boats.BOATS:
		Boats.buy(Game, id)
	check(Game.money >= 0, "never negative when broke")
	# on foot: all the vehicle entry points are safe
	Game.vehicle = ""
	Game.facts.erase("parked")
	Cars.repair(Game)
	Cars.install(Game, "tires")
	Cars.respray(Game)
	check(Cars.parking_check(Game) == "" and Cars.next_owned(Game).length() > 0, "on foot is safe")
	print("VEHICLE SOAK ", "PASS" if ok else "FAIL")
	get_tree().quit()
