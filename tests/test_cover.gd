extends Node
## Cover (scripts/world/cover.gd): disguises, fake plates, known car, safehouse, witnesses, call-off, decay, and a bot "heat run".
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.facts["biz"] = Business.start(false, 5000)
	var b: Dictionary = Game.facts.biz
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	Game.money = 100000
	b.heat = 60.0
	check(is_equal_approx(Cover.factor(Game), 1.0) and Pursuit.stars_for_heat(Cover.effective(Game, 60.0)) == 4, "no cover: 4 stars at heat 60")
	check(Services.options(Game, "cover").size() == 9, "cover service lists 9 options")

	# disguise lowers stars, wears out
	var m0: int = Game.money
	Cover.use(Game, "wear:fake_id", rng)
	check(Game.money == m0 - 3800, "disguise costs money")
	check(Pursuit.stars_for_heat(Cover.effective(Game, 60.0)) <= 2, "fake ID: 60 heat reads as <=2 stars (%.1f)" % Cover.effective(Game, 60.0))
	check(Cover.lose_rate(Game) > 1.4, "disguise loses cops faster")
	for i in 5:
		Cover.end_day(Game); Game.day += 1
	check(Cover.disguise_cover(Game) == 0.0 and str(Cover.st(Game).worn) == "", "disguise wears out after its days")

	# known car after a chase starts; swapping cars helps
	Game.vehicle = "sedan" if Cars.CARS.has("sedan") else Cars.CARS.keys()[0]
	var car1: String = Game.vehicle
	Cover.chase_started(Game)
	check(Cover.car_known(Game) and Cover.factor(Game) > 1.2, "cops know your car")
	var other: String = ""
	for k in Cars.CARS:
		if k != car1:
			other = k
			break
	Game.vehicle = other
	check(not Cover.car_known(Game) and Cover.lose_rate(Game) >= 1.4, "switching cars clears it and speeds losing cops")
	Game.vehicle = car1
	Game.day += 3
	check(not Cover.car_known(Game), "the car is forgotten after %d days" % Cover.KNOWN_CAR_DAYS)

	# fake plates
	Cover.use(Game, "fakeplates", rng)
	check(Cover.plates_on(Game) and Cars.daily_heat(Game) == 0.0, "fake plates: no daily car heat")
	check(Cover.use(Game, "fakeplates", rng) == "Plates are already swapped.", "no double plates")

	# witness: disguise cuts odds; identified voids cover
	var seen := 0
	var seen_dis := 0
	for i in 400:
		var r := RandomNumberGenerator.new()
		r.seed = i
		Cover.st(Game).id_until = -1
		Cover.st(Game).worn = ""
		if Cover.witness(Game, r, "jack", 1.0) != "": seen += 1
		Cover.st(Game).id_until = -1
		Cover.st(Game).worn = "fake_id"; Cover.st(Game).wear_left = 5
		r.seed = i
		if Cover.witness(Game, r, "jack", 1.0) != "": seen_dis += 1
	check(seen > seen_dis and seen > 120 and seen < 240, "witnesses see you more without a disguise (%d vs %d of 400)" % [seen, seen_dis])
	Cover.st(Game).id_until = -1; Cover.st(Game).worn = ""
	b.heat = 20.0
	var r2 := RandomNumberGenerator.new()
	r2.seed = 1
	var got := ""
	while got == "":
		got = Cover.witness(Game, r2, "jack", 3.0)
	check(Cover.identified(Game) and float(b.heat) >= 28.0, "witness names you and adds heat")
	Cover.use(Game, "wear:cap", rng)
	check(Cover.disguise_cover(Game) == 0.0, "a named man's disguise does not work")
	check(Cover.use(Game, "witness", rng) != "", "pay the witness")
	for i in 30:
		if not Cover.identified(Game): break
		Cover.use(Game, "witness", rng)
	check(not Cover.identified(Game), "paying eventually clears the witness")

	# call-off
	check(Cover.why_not(Game, "calloff") != "", "no call-off without a chase")
	Game.facts["chase_stars"] = 3
	check(Cover.calloff_price(Game) >= 7500, "call-off price scales with stars")
	var ok_n := 0
	for i in 60:
		Game.money = 100000; Game.facts.erase("call_off"); Game.facts["chase_stars"] = 2; Cover.st(Game).bribes = []
		var rr := RandomNumberGenerator.new(); rr.seed = i
		Cover.use(Game, "calloff", rr)
		if Game.facts.has("call_off"): ok_n += 1
	check(ok_n > 25 and ok_n < 58, "call-off mostly works but can fail (%d/60)" % ok_n)
	Cover.st(Game).bribes = [Game.day, Game.day]
	check(Cover.calloff_price(Game) == int(2.0 * Cover.CALLOFF_PER_STAR * 2.0), "recent bribes make it dearer")
	Cover.st(Game).bribes = []
	Game.facts.erase("chase_stars"); Game.facts.erase("call_off")

	# decay: safehouse + laying low cools faster than nothing; balanced (not instant)
	var plain := _decay(30.0, false, false)
	var safe := _decay(30.0, true, false)
	var both := _decay(30.0, true, true)
	check(safe < plain and both < safe, "safehouse and laying low cool heat faster (%.1f %.1f %.1f)" % [plain, safe, both])
	check(both > 1.0, "but not instantly (%.1f after 3 days)" % both)

	# HUD tags and new witness kinds
	Cover.st(Game).id_until = -1; Cover.st(Game).plates_until = Game.day + 1; Cover.st(Game).known_car = ""
	check("FAKE PLATES" in Cover.hud_tags(Game), "HUD shows fake plates")
	Cover.chase_started(Game)
	check("CAR KNOWN" in Cover.hud_tags(Game) or Game.vehicle == "", "HUD shows known car")
	var hseen := 0
	for i in 200:
		var rh := RandomNumberGenerator.new(); rh.seed = i
		Cover.st(Game).id_until = -1
		if Cover.witness(Game, rh, "heist", 1.6) != "": hseen += 1
	check(hseen > 60 and hseen < 180, "a loud heist is often witnessed (%d/200)" % hseen)
	# investigation: leads build a case, a warrant lands, burning leads stops it, repeat offenders get a bounty
	var cs := Cover.st(Game)
	cs.leads = 0; cs.inv = 0.0; cs.warrant_until = -1; cs.named = []; cs.worn = ""; cs.id_until = -1; cs.plates_until = -1; cs.known_car = ""
	b.heat = 10.0
	Cover.add_lead(Game, 3)
	var got_warrant := false
	for i in 6:
		Game.day += 1
		var m := Cover.end_day(Game)
		if Cover.warrant(Game):
			got_warrant = true
			break
	check(got_warrant and float(b.heat) >= 20.0 and "WARRANT" in Cover.hud_tags(Game), "open leads become a warrant (heat %.1f)" % float(b.heat))
	cs.warrant_until = -1; cs.leads = 0; cs.inv = 0.0
	Cover.add_lead(Game, 2)
	check(Cover.why_not(Game, "burn") == "", "can burn leads when there are some")
	for i in 20:
		Cover.add_lead(Game, 2)
		Cover.use(Game, "burn", rng)
		if int(cs.leads) == 0: break
	check(int(cs.leads) == 0, "burning clears the leads")
	for i in 8:
		Game.day += 1
		Cover.end_day(Game)
	check(not Cover.warrant(Game), "no leads, no warrant")
	cs.named = [Game.day, Game.day - 2, Game.day - 3]
	check(Cover.bounty(Game) == 2 * Cover.BOUNTY_EACH, "repeat offender bounty (%d)" % Cover.bounty(Game))
	var f0 := Cover.factor(Game)
	Cover.use(Game, "bounty", rng)
	check(Cover.bounty(Game) == 0 and Cover.factor(Game) < f0, "paying the bounty makes cops look less hard")
	cs.named = []
	# JSON round trip keeps the state usable
	var back = JSON.parse_string(JSON.stringify(Cover.st(Game)))
	Game.facts["cover"] = back
	check(Cover.factor(Game) > 0.0 and Cover.status(Game) != "", "state survives JSON")
	print("TEST test_cover ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)

func _decay(h0: float, safehouse: bool, low: bool) -> float:
	var b: Dictionary = Game.facts.biz
	var s := Cover.st(Game)
	s.safe_until = Game.day + 5 if safehouse else -1
	if low:
		HeatCase.lay_low(b, Game)
	else:
		HeatCase.case(b).low_until = -1
	s.plates_until = -1; s.id_until = -1
	var h := h0
	for i in 3:
		h = maxf(0.0, h * Business.HEAT_KEEP * Cover.keep_mult(Game) - Business.HEAT_FADE)
	return h
