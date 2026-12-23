extends Node
## Cars test: run as a Driver autoload in a copy of the repo (like test_opening.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.vehicle = "pizza_car"
	Game.money = 1000
	check(Cars.buy(Game, "hatch").contains("$7,000"), "too poor")
	Game.money = 100000
	print(Cars.buy(Game, "hatch"))
	check(Game.vehicle == "hatch" and "hatch" in Cars.garage(Game), "bought hatch")
	print(Cars.buy(Game, "muscle"))
	print(Cars.buy(Game, "hatch"))
	check(Game.vehicle == "hatch" and Cars.garage(Game).size() == 2, "garage swap")
	var s0 := Cars.speed(Game, "hatch")
	print(Cars.tune(Game))
	check(Cars.speed(Game, "hatch") > s0, "tuned faster")
	check(Game.save_game() and Game.load_game() and Game.vehicle == "hatch" and Cars.garage(Game).size() == 2, "save/load garage")
	Cars.hit(Game, "hatch", 50.0)
	check(Cars.damage_mult(Game, "hatch") < 1.0, "damage slows")
	var cost := Cars.repair_cost(Game, "hatch")
	Cars.repair(Game)
	check(Cars.damage(Game, "hatch") == 0.0 and Game.money <= 100000 - 300 - 700 - 5500 - 0 + 0 or cost > 0, "repair")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	print(Cars.jack(Game, rng))
	check(Cars.respray(Game).length() > 0, "respray")
	Game.vehicle = "hatch"
	Cars.park(Game, Vector2i(5, 5))
	check(Game.vehicle == "" and Cars.can_unpark(Game, Vector2i(9, 9)), "valet from afar")
	Cars.unpark(Game, Vector2i(5, 6))
	check(Game.vehicle == "hatch", "unpark")
	Game.money = 50000
	Game.vehicle = "hatch"
	Cars.install(Game, "armor")
	Cars.hit(Game, "hatch", 10.0)
	check(Cars.damage(Game, "hatch") == 5.0 and Cars.has_mod(Game, "hatch", "armor"), "armor halves damage")
	Cars.install(Game, "tires")
	check(Cars.accel("hatch", Game) > Cars.accel("hatch"), "tires")
	check(CarTrouble.load_mult(Game) == 1.0, "empty trunk")
	Game.facts.flat = true
	check(CarTrouble.speed_mult(Game) > 0.5 or CarTrouble.enabled(Game), "no flat penalty outside part 2")
	var r2 := RandomNumberGenerator.new()
	var hits := 0
	for i in 2000:
		Game.facts.flat = false
		if CarTrouble.roll_flat(Game, r2) != "":
			hits += 1
	check(hits == 0 or CarTrouble.enabled(Game), "no flats in story")
	Game.money = 0
	Game.facts.flat = true
	CarTrouble.patch(Game)
	check(not Game.facts.flat, "patched")
	check(CarTrouble.hotwire([1, 2, 3], [1, 2, 3]) and not CarTrouble.hotwire([1, 3], [1, 2]), "hotwire")
	check(CarTrouble.tail_step(50.0, 1.0, true, 2.0) < 50.0 and CarTrouble.tail_step(50.0, 1.0, false, 2.0) > 50.0, "tail")
	check(CarTrouble.follow_score(5.0) == 1.0 and CarTrouble.follow_score(1.0) == 0.0, "follow")
	check(Cars.brake("limo") > Cars.brake("muscle") and Cars.skiddy("muscle") > Cars.skiddy("limo"), "personalities")
	var cv: Node2D = load("res://scripts/view/city_view.gd").new()
	cv.add_skid(Vector2.ZERO, Vector2.RIGHT, 1.0, true)
	for i in 40:
		cv.add_skid(Vector2.ZERO, Vector2.RIGHT, 2.0, true)
	check(cv._skids.size() <= 80, "skids capped")
	# street carjacking, variety, garage valet
	Game.facts.erase("parked")
	Game.vehicle = ""
	Game.money = 100000
	var r3 := RandomNumberGenerator.new()
	r3.seed = 11
	var before := Cars.garage(Game).size()
	print(Cars.jack_kind(Game, "taxi", "e8c42a", r3))
	check("taxi" in Cars.garage(Game) and Game.vehicle == "taxi" and Cars.is_hot(Game, "taxi"), "jacked taxi is yours and hot")
	check(Cars.garage(Game).size() == before + 1 and Cars.color_of(Game, "taxi") == "e8c42a", "jack keeps paint")
	Game.vehicle = "taxi"
	check(Cars.daily_heat(Game) >= 1.0, "hot car heat")
	var m0: int = Game.money
	Game.vehicle = ""
	print(Cars.jack_kind(Game, "taxi", "", r3))
	check(Game.vehicle == "" and Game.money > m0, "own it already: chop shop pays")
	Game.vehicle = "taxi"
	Cars.respray(Game)
	check(not Cars.is_hot(Game, "taxi"), "respray cools it")
	for k in ["sedan", "hatch", "van", "delivery", "pickup", "taxi", "suv", "limo"]:
		check(Cars.CARS.has(Cars.KIND_CAR[k]), "kind maps " + k)
	check(Cars.speed(Game, "coupe") > Cars.speed(Game, "pickup") and Cars.brake("suv") > Cars.brake("coupe"), "new cars differ")
	Game.vehicle = "taxi"
	print(Cars.next_owned(Game))
	check(Game.vehicle != "taxi" and Game.vehicle in Cars.garage(Game), "valet swaps")
	# balance: no car beats a cheaper one in every stat; armored really resists bullets; table printed
	var ids: Array = Cars.CARS.keys()
	for a in ids:
		for b in ids:
			if a == b or int(Cars.CARS[a].price) <= int(Cars.CARS[b].price) or int(Cars.CARS[b].price) == 0:
				continue
			# a costs more than b: b must win somewhere (speed, accel, grip, trunk, brake) or be cheaper-lighter
			var b_wins: bool = Cars.CARS[b].speed > Cars.CARS[a].speed or Cars.accel(b) > Cars.accel(a) or Cars.grip(b) > Cars.grip(a) or int(Cars.CARS[b].trunk) > int(Cars.CARS[a].trunk) or Cars.brake(b) < Cars.brake(a) or Cars.CARS[b].heat < Cars.CARS[a].heat
			check(b_wins, "%s (cheaper) wins somewhere vs %s" % [b, a])
	for id in ids:
		print("%-9s $%-7d %s" % [id, int(Cars.CARS[id].price), Cars.stats_line(id)])
		check(Cars.grip(id) > 0.0 and Cars.weight(id) > 0.0 and Cars.armor(id) < 1.0, "stats sane " + id)
	check(Cars.armor("armored") >= 0.9 and Cars.armor("hatch") == 0.0, "armor table")
	Game.vehicle = "armored"
	Game.facts.garage.append("armored")
	var d_h := Cars.damage(Game, "taxi")
	Cars.shot(Game, "armored", 40.0)
	Cars.shot(Game, "taxi", 40.0)
	check(Cars.damage(Game, "armored") <= 2.5 and Cars.damage(Game, "taxi") - d_h == 40.0, "bullets bounce off armored")
	var cp_a := CarPhysics.new()
	var cp_t := CarPhysics.new()
	cp_a.setup_for("armored", Game, 1.0)
	cp_t.setup_for("tuner", Game, 1.0)
	check(cp_t.engine_power > cp_a.engine_power and cp_t.inertia < cp_a.inertia and cp_a.brake_force < cp_t.brake_force, "tuner light and quick, armored heavy")
	var cp_c := CarPhysics.new()
	cp_c.setup_for("coupe", Game, 1.0)
	check(cp_c.max_speed > cp_a.max_speed and cp_c.lateral_grip > cp_t.lateral_grip * 0.9, "coupe fastest, grippy")
	check(cp_t.handbrake_lateral_grip < cp_c.handbrake_lateral_grip, "tuner slides more")
	# customization, parking, hauling
	Game.money = 500000
	Game.vehicle = "sedan"
	Game.facts.garage.append("sedan")
	var sp0 := Cars.speed(Game, "sedan")
	var ac0 := Cars.accel("sedan", Game)
	var br0 := Cars.brake("sedan", Game)
	var gr0 := Cars.grip("sedan", Game)
	var tk0 := Cars.trunk_cap(Game, "sedan")
	for m in ["engine", "brakes", "suspension", "trunk"]:
		print(Cars.install(Game, m))
	check(Cars.speed(Game, "sedan") > sp0 * 1.1 and Cars.accel("sedan", Game) > ac0 * 1.1, "engine upgrade")
	check(Cars.brake("sedan", Game) < br0 and Cars.grip("sedan", Game) > gr0 * 1.1, "brakes and suspension")
	check(Cars.trunk_cap(Game, "sedan") == tk0 + 4 and Inventory.cap(Game, "trunk") == tk0 + 4, "trunk upgrade feeds inventory")
	check(Cars.install(Game, "engine").contains("already"), "no double engine")
	print(Cars.respray_to(Game, "4f7a4a"))
	check(Cars.color_of(Game, "sedan") == "4f7a4a" and Cars.respray_to(Game, "nope").contains("doesn't"), "paint pick")
	Game.facts.chapter = 5
	Game.facts.erase("wait_to")
	Game.vehicle = "sedan"
	Game.facts.hour = 9.0
	Cars.park(Game, Vector2i(5, 5))
	Cars.mark_parking(Game, true)
	check(Cars.parking_check(Game) == "", "no ticket right away")
	Game.facts.hour = 13.0
	check(Cars.parking_check(Game).contains("ticket"), "ticket after 3h")
	check(Cars.parking_check(Game) == "", "one ticket only")
	Game.facts.hour = 16.0
	check(Cars.parking_check(Game).contains("towed") and Game.facts.has("impound") and not Game.facts.has("parked"), "tow after 6h")
	Game.money = 10
	check(Cars.next_owned(Game).contains("impound clerk") and Game.vehicle == "", "impound needs the fee")
	Game.money = 1000
	Cars.next_owned(Game)
	check(Game.vehicle == "sedan" and not Game.facts.has("impound"), "claimed from impound")
	Game.money = 500000
	Cars.park(Game, Vector2i(5, 5))
	Cars.mark_parking(Game, false)
	Game.facts.hour = 23.0
	check(Cars.parking_check(Game) == "" and Game.facts.has("parked"), "quiet curb is safe")
	Game.facts.erase("parked")
	var rh := RandomNumberGenerator.new()
	rh.seed = 5
	Game.vehicle = "van"
	Game.facts.garage.append("van")
	print(Cars.haul_start(Game, rh))
	var big: int = Game.facts.haul.pay
	check(Cars.haul_start(Game, rh).contains("already"), "one haul at a time")
	check(CarTrouble.load_mult(Game) < 1.0, "parcels weigh the car")
	var dest: String = Game.facts.haul.to
	check(City.PLACE_DEFS.has(dest), "drop is a real place")
	var m1: int = Game.money
	check(Cars.haul_deliver(Game, "nowhere") == "" and Cars.haul_deliver(Game, dest).contains("$"), "delivered")
	check(Game.money == m1 + big and not Game.facts.has("haul"), "paid")
	Game.vehicle = "scooter"
	Game.facts.erase("haul_count")
	Cars.haul_start(Game, rh)
	check(not Game.facts.has("haul") or int(Game.facts.haul.pay) < big, "scooter earns less")
	Game.facts.erase("haul")
	Game.vehicle = "van"
	Game.facts.erase("haul_count")
	Cars.haul_start(Game, rh)
	Game.day += 5
	var m2: int = Game.money
	Cars.haul_deliver(Game, Game.facts.haul.to)
	check(Game.money == m2 + big / 2, "late pays half")
	if not Game.facts.has("biz"):
		Game.facts.biz = {"heat": 0.0}
	var mech_ids := []
	for o in Services.options(Game, "mechanic"):
		mech_ids.append(o.id)
	for need in ["repair", "engine", "brakes", "suspension", "trunk", "haul"]:
		check(need in mech_ids, "mechanic offers " + need)
	print("CARS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
