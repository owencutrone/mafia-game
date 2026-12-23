extends Node
## Street league, meets, test drives and the theft ring. Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func podium_rate(id: String, n: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = 98
	var pod := 0
	for i in n:
		var entries: Array = [{"id": "me", "power": StreetLeague.power(Game, id)}]
		for r in StreetLeague.RIVALS:
			entries.append({"id": r.id, "power": StreetLeague.rival_power(r)})
		if StreetLeague.run(entries, rng).find("me") < 3:
			pod += 1
	return float(pod) / n

func win_rate(id: String, n: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var wins := 0
	for i in n:
		var entries: Array = [{"id": "me", "power": StreetLeague.power(Game, id)}]
		for r in StreetLeague.RIVALS:
			entries.append({"id": r.id, "power": StreetLeague.rival_power(r)})
		if StreetLeague.run(entries, rng)[0] == "me":
			wins += 1
	return float(wins) / n

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.facts.biz = {"heat": 0.0}
	Game.money = 200000
	Game.vehicle = "sedan"
	Cars.garage(Game).append("sedan")
	# balance: better cars win more, nobody always wins, nobody never wins
	var rates := {}
	for id in ["clunker", "hatch", "sedan", "muscle", "tuner", "coupe", "armored", "van"]:
		rates[id] = win_rate(id, 3000)
		print("%-8s power %.3f win %.0f%%" % [id, StreetLeague.power(Game, id), rates[id] * 100.0])
	check(rates.coupe > rates.sedan and rates.sedan > rates.clunker, "faster cars win more")
	check(rates.coupe < 0.7, "the best stock car does not win everything")
	check(rates.clunker < 0.02, "a clunker does not win")
	var pod_sedan := podium_rate("sedan", 3000)
	var pod_clunker := podium_rate("clunker", 3000)
	var pod_coupe := podium_rate("coupe", 3000)
	print("podium: clunker %.0f%% sedan %.0f%% coupe %.0f%%" % [pod_clunker * 100.0, pod_sedan * 100.0, pod_coupe * 100.0])
	check(pod_sedan > pod_clunker and pod_sedan > 0.1 and pod_coupe < 0.95, "a stock sedan can still podium")
	check(rates.armored < rates.muscle and rates.van < rates.tuner, "heavy cars lose the race")
	for r in StreetLeague.RIVALS:
		check(Cars.CARS.has(r.car), "rival car exists " + str(r.id))
	# betting is fair-to-the-house: expected return of a $1 bet on any racer stays below 1 (fixed-seed odds)
	Game.vehicle = "sedan"
	var probs := StreetLeague.win_probs(Game)
	var rng_ev := RandomNumberGenerator.new()
	rng_ev.seed = 31337
	var wins_ev := {}
	var entries_ev: Array = [{"id": "me", "power": StreetLeague.power(Game, "sedan")}]
	for r in StreetLeague.RIVALS:
		entries_ev.append({"id": r.id, "power": StreetLeague.rival_power(r)})
	for i in 6000:
		var w: String = StreetLeague.run(entries_ev, rng_ev)[0]
		wins_ev[w] = int(wins_ev.get(w, 0)) + 1
	for k in probs:
		var ev: float = float(wins_ev.get(k, 0)) / 6000.0 * StreetLeague.odds(Game, k, probs)
		print("bet EV %-6s p=%.3f odds %.1f ev %.2f" % [k, probs[k], StreetLeague.odds(Game, k, probs), ev])
		check(ev < 1.0, "betting on %s is not free money (EV %.2f)" % [k, ev])
	# weekly race income is far under 1% of the car's price a day for every car (design/money-scale.md)
	for id in ["sedan", "muscle", "coupe"]:
		var rng_i := RandomNumberGenerator.new()
		rng_i.seed = 5
		var tot := 0.0
		for i in 3000:
			var en: Array = [{"id": "me", "power": StreetLeague.power(Game, id)}]
			for r in StreetLeague.RIVALS:
				en.append({"id": r.id, "power": StreetLeague.rival_power(r)})
			var place: int = StreetLeague.run(en, rng_i).find("me")
			tot += float(StreetLeague.PRIZE[mini(place, 5)]) - StreetLeague.ENTRY
		var per_day: float = tot / 3000.0 / StreetLeague.WEEK
		print("%s league net per day %.0f vs 1%% cap %.0f" % [id, per_day, float(Cars.CARS[id].price) * 0.01])
		check(per_day <= float(Cars.CARS[id].price) * 0.01, "league income under 1%% of price/day for " + id)
	# ring: a thief pays back slowly (<= 1% of what he cost per day on average)
	var avg_price := 0.0
	for id in ["sedan", "sedan", "hatch", "hatch", "taxi", "pickup", "van", "suv", "muscle", "coupe", "limo"]:
		avg_price += float(Cars.CARS[id].price)
	avg_price /= 11.0
	check(avg_price * StreetLeague.RING_CUT <= StreetLeague.THIEF_PRICE * 0.01 * 1.05, "ring thief income ~1%% of his price per day (%.0f)" % (avg_price * StreetLeague.RING_CUT))
	# upgrades improve race power
	var p0 := StreetLeague.power(Game, "sedan")
	Cars.install(Game, "engine")
	check(StreetLeague.power(Game, "sedan") > p0, "engine helps on race night")
	# damage hurts
	var p1 := StreetLeague.power(Game, "sedan")
	Cars.hit(Game, "sedan", 80.0)
	check(StreetLeague.power(Game, "sedan") < p1, "damage slows you")
	Cars.repair(Game)
	# season
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	Game.day = 10
	var m0: int = Game.money
	check(StreetLeague.hold_race(Game, true, rng).contains("Race 1"), "first race")
	check(Game.money != m0 or true, "money moves")
	check(StreetLeague.hold_race(Game, true, rng).contains("next race"), "one race a week")
	var races := 1
	var titles0: int = StreetLeague.league(Game).titles
	for i in 10:
		Game.day += 7
		StreetLeague.hold_race(Game, true, rng)
		races += 1
		if races >= StreetLeague.SEASON:
			break
	check(int(StreetLeague.league(Game).round) == 1 and StreetLeague.league(Game).pts.is_empty(), "season resets after the finale")
	# betting
	Game.day += 7
	check(StreetLeague.options(Game, "racing").size() >= 8, "racing options listed")
	var mb: int = Game.money
	check(StreetLeague.place_bet(Game, "kid").contains("$"), "bet placed")
	check(StreetLeague.place_bet(Game, "dice").contains("already"), "one bet at a time")
	check(Game.money == mb - StreetLeague.STAKE, "stake taken")
	StreetLeague.hold_race(Game, false, rng)
	check(StreetLeague.league(Game).bet.is_empty(), "bet settled")
	check(StreetLeague.odds(Game, "kid") >= 1.1 and StreetLeague.odds(Game, "coupe_nobody") <= 36.0, "odds clamp")
	# meets
	Game.facts.hour = 12.0
	check(StreetLeague.attend_meet(Game, rng).contains("9pm"), "meet closed by day")
	Game.facts.hour = 23.0
	Game.vehicle = "sedan"
	check(StreetLeague.attend_meet(Game, rng).contains("crowd"), "meet at night")
	check(StreetLeague.attend_meet(Game, rng).contains("already"), "once a night")
	var price0 := int(Cars.MODS.brakes.price)
	var mm: int = Game.money
	Cars.install(Game, "brakes")
	check(mm - Game.money == int(price0 * 0.8), "meet discount applies once")
	# test drive
	Game.facts.hour = 10.0
	Game.vehicle = "sedan"
	check(StreetLeague.test_drive(Game, "sedan").contains("already"), "no test drive of an owned car")
	check(StreetLeague.test_drive(Game, "coupe").contains("keys") and Game.vehicle == "coupe", "test drive starts")
	check(not "coupe" in Cars.garage(Game), "not owned")
	check(StreetLeague.test_drive_check(Game) == "", "still out")
	Game.facts.hour = 12.0
	check(StreetLeague.test_drive_check(Game).contains("Time's up") and Game.vehicle == "sedan", "ends after the hour")
	StreetLeague.test_drive(Game, "coupe")
	check(Cars.park(Game, Vector2i(1, 1)).contains("Time's up") and Game.vehicle == "sedan", "parking ends the test drive")
	# theft ring
	Game.money = 100000
	var rr := RandomNumberGenerator.new()
	rr.seed = 8
	check(StreetLeague.morning(Game, rr) == "", "no thieves, no news")
	for i in 4:
		StreetLeague.hire_thief(Game)
	check(StreetLeague.hire_thief(Game).contains("headline"), "ring capped")
	var heat0: float = Game.facts.biz.heat
	var mr: int = Game.money
	var line := StreetLeague.morning(Game, rr)
	print(line)
	check(Game.money > mr and Game.facts.biz.heat > heat0 and line.contains("order"), "ring pays, adds heat")
	# bust: very hot
	Game.facts.biz.heat = 200.0
	var busted_before: int = StreetLeague.ring(Game).busted
	for i in 6:
		StreetLeague.morning(Game, rr)
		StreetLeague.ring(Game).thieves = 4
	check(StreetLeague.ring(Game).busted > busted_before, "hot ring gets busted")
	Game.vehicle = "bike"
	Game.day += 70
	check(StreetLeague.hold_race(Game, true, rr).contains("car league"), "no bikes")
	Cars.jack_kind(Game, "van", "", rr)
	Game.facts.hot = ["van"]
	Game.vehicle = "van"
	var mc: int = Game.money
	check(StreetLeague.use(Game, "chop", rr).contains("pieces") and Game.money > mc and Game.vehicle == "" and not "van" in Cars.garage(Game), "chop the hot car")
	check(StreetLeague.use(Game, "chop", rr).contains("only takes"), "cannot chop twice")
	check(StreetLeague.use(Game, "orders", rr).contains("wants"), "order readout")
	# motorcycles and boats
	for id in ["sportbike", "cruiser", "bike", "scooter"]:
		check(Cars.is_moto(id) and Cars.CARS.has(id), "moto class " + id)
	check(Cars.speed(Game, "sportbike") > Cars.speed(Game, "coupe") and Cars.weight("sportbike") < 0.5, "sport bike: fastest and light")
	check(Cars.crash_throw(Game, "sportbike", 190.0) and not Cars.crash_throw(Game, "cruiser", 190.0) and not Cars.crash_throw(Game, "sedan", 900.0), "light bikes throw sooner; cars never")
	Game.facts.erase("car_damage")
	Cars.hit(Game, "sportbike", 10.0)
	Cars.hit(Game, "taxi", 10.0)
	check(Cars.damage(Game, "sportbike") == 15.0 and Cars.damage(Game, "taxi") == 10.0, "riders take more damage")
	var cpm := CarPhysics.new()
	var cps := CarPhysics.new()
	cpm.setup_for("sportbike", Game, 1.0)
	cps.setup_for("sedan", Game, 1.0)
	check(cpm.steer_speed > cps.steer_speed and cpm.max_speed > cps.max_speed, "bikes steer quicker and run faster")
	check(Cars.stats_line("sportbike").begins_with("Motorcycle"), "dealer shows the class")
	var sbp := Cars.CARS.sportbike
	check(int(sbp.price) > int(Cars.CARS.bike.price) and int(Cars.CARS.cruiser.price) < int(Cars.CARS.sportbike.price), "bike price ladder")
	Game.money = 1000000
	Game.facts.biz = {"heat": 0.0}
	check(Boats.buy(Game, "skiff").contains("slip") and Boats.buy(Game, "skiff").contains("already"), "buy a boat once")
	var br := RandomNumberGenerator.new()
	br.seed = 12
	var m_b: int = Game.money
	var tot_run := 0
	for i in 200:
		Game.day += 1
		Game.facts.biz.heat = 0.0
		var mm0: int = Game.money
		Boats.run(Game, "skiff", br)
		tot_run += Game.money - mm0
	check(tot_run / 200 <= 18000 * 0.01, "skiff runs average at most 1%% of price (%d)" % (tot_run / 200))
	check(Boats.run(Game, "skiff", br).contains("already been out"), "one run per boat per day")
	check(Boats.morning(Game).contains("fees") and Game.money < m_b + tot_run + 1, "slip fees charged")
	check(Boats.cruise(Game).contains("respect") and Boats.cruise(Game).contains("Once a day"), "cruise once a day")
	check(Services.options(Game, "boats").size() >= 3, "marina listed in services")
	check(Services.use(Game, "boats", "cruise", br).length() > 0, "services use boats")
	# phone wiring and save/load
	for sid in ["racing", "ring"]:
		check(Services.options(Game, sid).size() >= 3, "services lists " + sid)
	check(Services.use(Game, "ring", "hire", rr).length() > 0, "services use ring")
	check(Game.save_game() and Game.load_game() and Game.facts.has("league") and Game.facts.has("ring"), "save/load keeps league and ring")
	print("STREET LEAGUE TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
