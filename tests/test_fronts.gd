extends Node
## Fronts, laundering, law, realty, sabotage test: run as a Driver autoload in a copy of the repo.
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
	Game.money = 20000000
	Game._start_outfit(true)
	var b: Dictionary = Game.facts.biz
	Game.crew = Crew.new()
	Game.crew.hire_known("tony"); Game.crew.hire_known("vince")
	var s := Fronts.st(b)
	# fronts
	for id in Fronts.FRONTS:
		check(Fronts.FRONTS[id].names.size() >= 3 and int(Fronts.FRONTS[id].cap) > 0, id + " data")
	print(Fronts.buy(b, Game, "laundromat", rng))
	check(Fronts.owned(b).size() == 1, "bought")
	print(Fronts.upgrade(b, Game, "laundromat"))
	check(Fronts.lvl(b, "laundromat") == 2, "upgraded")
	check(Fronts.buy(b, Game, "laundromat", rng).begins_with("You already"), "no dupes")
	print(Fronts.buy_building(b, Game, "laundromat"))
	print(Fronts.hire_guard(b, Game, "laundromat"))
	# laundering: dirty cash gets washed and fees are charged
	s.dirty = 100
	var before: int = Game.money
	var out := Fronts.end_day(b, Game, rng)
	print(out)
	check(int(s.dirty) == 0, "dirty washed")
	check(int(s.total_washed) >= 100, "total washed")
	# big pile raises scrutiny
	s.dirty = 20000
	s.scr = 0.0
	for i in 5:
		Fronts.end_day(b, Game, rng)
	check(float(s.scr) > 5.0 or not s.pending.is_empty(), "pile raises scrutiny")
	# audit decision
	s.scr = 80.0
	s.pending = {}
	Fronts.end_day(b, Game, rng)
	check(not s.pending.is_empty() and FxEvents.pending(b).id != "", "audit pending")
	for i in 4:
		check(FxEvents.by_id("audit").opts[i].has("m"), "audit option text")
	print(FxEvents.decide(b, Game, 0, rng))
	check(s.pending.is_empty(), "decided")
	# every event has 2+ options with messages
	for e in FxEvents.EVENTS:
		check(e.opts.size() >= 2, e.id + " options")
		for o in e.opts:
			check(o.has("t") and o.has("m"), e.id + " option fields")
	# every event can be started and each option decided
	for e in FxEvents.EVENTS:
		for i in e.opts.size():
			for k in ["vending", "pizzeria", "funeral", "nightclub", "freight", "carwash"]:
				if not s.fronts.has(k):
					s.fronts[k] = {"lvl": 1, "name": "T" + k, "shut": -1, "bld": false, "guard": false, "bought": 0}
			if not s.sources.has("brewery"):
				s.sources.append("brewery")
			Game.money = 20000000
			FxEvents.start(b, Game, e.id, "")
			var r := FxEvents.decide(b, Game, i, rng)
			check(r != "", e.id + " decide " + str(i))
	# legal
	for id in Legal.OFFICIALS:
		print(Legal.bribe(b, Game, id))
		check(Legal.official(b, id), id + " bribed")
	Game.money = 20000000
	Legal.hire_lawyer(b, Game, 2)
	Legal.hire_accountant(b, Game, 2)
	check(Legal.fee_rate(b) < 0.1, "accountant lowers fee")
	print(Legal.open_case(b, Game, "tax fraud", 2))
	var c: Dictionary = s.cases[s.cases.size() - 1]
	var p0 := Legal.win_chance(b, c)
	print(Legal.act(b, Game, s.cases.size() - 1, "bribe", rng))
	check(Legal.win_chance(b, c) >= p0, "bribe helps")
	print(Legal.act(b, Game, s.cases.size() - 1, "plead", rng))
	Legal.open_case(b, Game, "bribery", 3)
	Game.day += 6
	print(Legal.end_day(b, Game, rng))
	check(s.cases.is_empty(), "trial resolved")
	print(Legal.week(b, Game, rng))
	# week
	b.ledger = []
	s.week_clean = 1000
	print(Fronts.week(b, Game, rng))
	# realty
	Game.money = 20000000
	print(Fronts._realty_week(b, Game, rng))
	check(s.listings.size() == 3, "listings")
	print(Fronts.buy_prop(b, Game, 0))
	check(s.props.size() == 1, "prop bought")
	print(Fronts.renovate(b, Game, 0))
	print(Fronts.toggle_rent(b, 0))
	Fronts._realty_week(b, Game, rng)
	print(Fronts.sell_prop(b, Game, 0))
	# city hall: election, inflation
	var infl0: float = float(s.infl)
	CityHall.week(b, Game)
	check(float(s.infl) > infl0, "inflation creeps")
	Game.day = 56 - 10
	check(CityHall.campaigning(Game), "campaign window")
	check(CityHall.candidates(b, Game, rng).size() == 2, "two candidates")
	Game.money = 20000000
	print(CityHall.back(b, Game, 0, 1, rng))
	Game.day = 56
	print(CityHall.end_day(b, Game, rng))
	check(s.election.is_empty(), "election resolved")
	s.favors = 1
	print(CityHall.favor(b, Game))
	# skipped payoffs cause specific problems
	print(Legal.missed_payment(b, Game))
	# sources cut prices
	var base := Business.buy_cost("booze", "solid", {})
	Fronts.buy_source(b, Game, "brewery")
	check(Business.buy_cost("booze", "solid", b) < base, "source discount")
	# sabotage
	var g: String = Sabotage.rivals(Game)[0]
	print(Sabotage.act(b, Game, g, "tip", "", rng))
	print(Sabotage.act(b, Game, g, "supply", "", rng))
	s.strength[g] = 10.0
	print(Sabotage.buyout(b, Game, g, rng))
	s.grudge[g] = 100.0
	s.strength[g] = 80.0
	for i in 30:
		Sabotage._hit(b, Game, g, rng)
	print(Fronts.insure(b, Game))
	print(Sabotage.party(b, Game, s.fronts.keys()[0]))
	print(Sabotage.torch(b, Game, s.fronts.keys()[0], rng))
	# shells, offshore, stocks
	Game.money = 20000000
	print(Finance.buy_shell(b, Game, rng))
	check(Finance.shells(b) == 1 and Finance.extra_cap(b) == Finance.SHELL_CAP, "shell")
	var cash2: int = Game.money
	print(Finance.deposit(b, Game, 10000))
	check(int(Finance.fin(b).offshore) == 9500 and Game.money == cash2 - 10000, "offshore deposit")
	print(Finance.withdraw(b, Game, 5000))
	for i in 30:
		Finance.end_day(b, Game, rng)
	print(Finance.buy_stock(b, Game, "HST"))
	check(Finance.held(b, "HST") == 10, "bought stock")
	print(Finance.sell_stock(b, Game, "HST"))
	Finance.fin(b).tip["DSC"] = 3
	print(Finance.buy_stock(b, Game, "DSC"))
	print(Finance.week(b, Game))
	# staff and regulars
	var fid: String = s.fronts.keys()[0]
	print(Staff.hire(b, Game, fid, "manager", rng))
	check(Staff.has_role(s.fronts[fid], "manager"), "manager hired")
	print(Staff.chat(b, Game, fid, "manager"))
	s.fronts[fid].bought = Game.day - 30
	print(Staff.end_day(b, Game, rng))
	check(Staff.regulars(s.fronts[fid]).size() == 2, "regulars arrive")
	print(Staff.chat_regular(b, Game, fid, 0))
	print(Staff.week(b, Game, true))
	s.fronts[fid].staff[0].mood = 5.0
	for i in 20:
		Staff.end_day(b, Game, rng)
	# trade
	Game.money = 20000000
	b.lots = []
	b.storage = 3
	print(Trade.buy_truck(b, Game))
	print(Trade.ship(b, Game, "cigarettes", "port"))
	check(Trade.trd(b).ships.size() == 1, "shipping")
	check(Trade.ship(b, Game, "powder", "border").begins_with("You need") or Fronts.lvl(b, "freight") > 0, "border locked without freight")
	for i in 5:
		Game.day += 1
		print(Trade.end_day(b, Game, rng))
	print(Trade.week_lines(b))
	# money scale: fronts pay back slowly, flips are not free money, rooms fill
	for id in Fronts.FRONTS:
		check(float(Fronts.FRONTS[id].inc) / float(Fronts.FRONTS[id].price) <= 0.01, id + " income under 1% a day of its price")
	for id in Legal.OFFICIALS:
		check(int(Legal.OFFICIALS[id].week) <= 2500, id + " retainer in scale")
	for k in ["laundromat", "pizzeria", "funeral", "carwash", "vending", "freight"]:
		check(Interiors.ROOMS.has("front_" + k), "room " + k)
	var room: Dictionary = FrontRooms.fill(Interiors.ROOMS["front_" + fid].duplicate(), fid, Game)
	check(str(room.name).contains("(your"), "front room named")
	# external washing (nightclubs)
	var cap0 := Fronts.daily_cap(b, Game)
	Fronts.set_external_wash(b, "club_x", 3000)
	check(Fronts.daily_cap(b, Game) == cap0 + 3000, "external wash cap")
	Fronts.set_external_wash(b, "club_x", 0)
	check(Fronts.daily_cap(b, Game) == cap0, "external wash removed")
	# tower
	var tb := Business.start(true, 0)
	Game.facts.biz = tb
	var ts := Fronts.st(tb)
	Game.money = 20000000
	check(not Tower.offered(tb, Game), "tower not offered early")
	for i in 3:
		ts.props.append({"name": "x", "d": "D", "paid": 1000, "value": 100000, "reno": 0, "rented": false})
	check(Tower.offered(tb, Game), "tower offered at net worth")
	ts.dirty = Game.money - 100000
	check(Tower.buy_lot(tb, Game).contains("dirty"), "dirty cash cannot buy tower")
	ts.dirty = 0
	print(Tower.buy_lot(tb, Game))
	print(Tower.start_permit(tb, Game))
	for i in 15:
		Game.day += 1
		Tower.end_day(tb, Game, rng)
	check(int(Tower.tw(tb).stage) == 3, "permit done")
	print(Tower.start_frame(tb, Game, rng))
	for i in 29:
		Game.day += 1
		Tower.end_day(tb, Game, rng)
	check(int(Tower.tw(tb).stage) == 5, "frame done")
	for k in ["bank", "media", "law", "hidden"]:
		print(Tower.add_floor(tb, Game, k, rng))
		for i in 8:
			Game.day += 1
			Tower.end_day(tb, Game, rng)
	print(Tower.open_doors(tb, Game))
	for i in 8:
		Game.day += 1
		Tower.end_day(tb, Game, rng)
	check(Tower.is_open(tb), "tower open")
	check(Tower.wash_cap(tb) == Tower.MEGA_WASH + 10000, "mega wash cap with back office")
	check(float(Tower.rent_week(tb)) / 7.0 / float(Tower.tw(tb).spent) < 0.01, "tower income under 1% a day")
	print(Tower.week(tb, Game))
	# political campaign
	Game.facts.biz = tb
	Game.money = 20000000
	ts.dirty = 0
	Game.day = 100
	check(Politics.offered(tb, Game), "campaign offered")
	print(Politics.start(tb, Game, 0, rng))
	check(Politics.pol(tb).active, "campaign running")
	for i in 3:
		var acts: Array = Politics.actions(Game)
		print(Politics.act(tb, Game, acts[0][0], rng))
		Game.day += 14
	Game.day = 112 - 5
	Politics.pol(tb).polls = [90.0, 10.0]
	Game.day = 112
	print(CityHall.end_day(tb, Game, rng))
	check(not Politics.pol(tb).active, "campaign resolved")
	if Politics.pol(tb).office:
		print(Politics.favor(tb, Game, "contract", rng))
		print(Politics.favor(tb, Game, "chief", rng))
		check(float(Politics.pol(tb).owed) >= 2, "owed grows")
		for i in 8:
			Politics.favor(tb, Game, "audit", rng)
		check(not Politics.pol(tb).office, "pushed patron flips")
	else:
		check(false, "90 vs 10 poll should win")
	print(Politics.week(tb, Game, rng))
	Game.facts.biz = b
	# full days with everything on
	Game.money = 20000000
	for i in 40:
		Game.sleep()
	check(Game.money != 0, "ran 40 days")
	print("ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
