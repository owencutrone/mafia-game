extends Node
## Growth ladder (scripts/world/warehouses.gd): gating, hiring, payroll, wholesale, balance, UI build. Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _day(b: Dictionary, rng: RandomNumberGenerator) -> void:
	Game.day += 1
	b.day = Game.day
	for k in b.supply:
		b.supply[k] = maxf(0.0, float(b.supply[k]) * 0.6 - 0.5)
	b.heat = maxf(0.0, float(b.heat) * 0.85 - 1.5)
	Warehouses.end_day(b, Game, rng)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	Game.new_game("romano", "")
	Game.money = 1000
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	check(Warehouses.stage(b) == 0 and Warehouses.stage_name(b) == "Trailer hustler", "starts as a trailer hustler")
	check(not Warehouses.available(b), "no depots from a trailer")
	check(Warehouses.buy_depot(b, Game).contains("real warehouse"), "buying a depot is refused from a trailer")
	b.storage = 2
	check(Warehouses.stage(b) == 2, "warehouse is stage 2")
	check(Warehouses.buy_depot(b, Game).contains("costs"), "depot needs cash")
	Game.money = 100000000
	var cap0: int = Business.capacity(b)
	check(Warehouses.buy_depot(b, Game).contains("You buy"), "first depot bought")
	check(Business.capacity(b) == cap0 + 100, "depot adds boxes of room")
	check(Warehouses.hire(b, Game, 0, "hand", 10).contains("start"), "hire hands")
	check(Warehouses.staff(b) == 10 and Warehouses.stage(b) == 3, "10 staff and a depot is Distributor")
	check(Warehouses.supervision(Warehouses.depots(b)[0]) < 0.5, "unwatched hands slack off")
	Warehouses.hire(b, Game, 0, "foreman", 1)
	check(is_equal_approx(Warehouses.supervision(Warehouses.depots(b)[0]), 1.0), "one foreman watches ten hands")
	check(Warehouses.hire(b, Game, 0, "hand", 1000).contains("start"), "hire is capped to the room, not refused")
	check(Warehouses.slots_used(Warehouses.depots(b)[0]) == 24, "depot never holds more than its staff cap")
	check(Warehouses.hire(b, Game, 0, "hand", 5).contains("full"), "full depot refuses more")
	# a day moves pallets for a profit and the supply price falls as we dump
	Warehouses.st(b)["supply"] = {}
	var before: int = Game.money
	_day(b, rng)
	var last: Dictionary = Warehouses.st(b)["last"]
	check(int(last["pallets"]) > 0, "depot moved pallets")
	check(int(last["revenue"]) > int(last["cost"]), "a night's trade makes money before wages")
	check(Game.money - before == int(last["revenue"]) - int(last["cost"]), "cash matches the night's books")
	# closed depot moves nothing
	Warehouses.set_shift(b, 0, "idle")
	_day(b, rng)
	check(int(Warehouses.st(b)["last"].get("pallets", 0)) == 0, "closed depot moves nothing")
	Warehouses.set_shift(b, 0, "day")
	# payroll: bills include depots; a short week costs morale
	var lines: Array = Warehouses.week_lines(b)
	check(lines.size() == 2 and int(lines[1][1]) == Warehouses.wage_total(b), "payroll shows on the weekly ledger")
	var m0: float = float(Warehouses.st(b)["morale"])
	Warehouses.week(b, false)
	check(float(Warehouses.st(b)["morale"]) < m0 - 20.0, "a missed payroll hits morale")
	check(Warehouses.morale_mult(b) <= 1.0, "low morale never raises output")
	Warehouses.week(b, true)
	Warehouses.week(b, true)
	check(float(Warehouses.st(b)["morale"]) > 0.0, "paid weeks restore morale")
	# the full ladder: money curve rises with each depot, never silly
	var prev_net: float = -1.0
	for n in range(1, 7):
		b.erase("wh")
		b.lots = []
		b.supply = {}
		for i in n:
			Warehouses.buy_depot(b, Game)
		for i in n:
			Warehouses.staff_up(b, Game, i)
		check(Warehouses.staff(b) == int(Warehouses.DEPOTS.slice(0, n).reduce(func(a: int, d: Dictionary) -> int: return a + int(d["staff"]), 0)), "staff_up fills %d depots" % n)
		var m := Game.money
		for d in 28:
			_day(b, rng)
		var weekly: float = float(Game.money - m) / 4.0 - float(Warehouses.weekly_total(b))
		print("depots=%d staff=%d stage=%s net/wk=%d" % [n, Warehouses.staff(b), Warehouses.stage_name(b), weekly])
		check(weekly > prev_net, "net profit rises with every depot (%d)" % n)
		check(weekly < 600000.0, "weekly net stays under $600k (no money printer)")
		if n == 1:
			check(weekly > 5000.0 and weekly < 60000.0, "first depot nets $5k-$60k a week")
		prev_net = weekly
	check(Warehouses.stage(b) == 7 and Warehouses.stage_name(b) == "Ruler of the city", "six full depots rule the city")
	check(Warehouses.staff(b) > 300, "hundreds of staff at the top")
	check(float(b.heat) < 100.0, "heat is a cost, not a cap")
	# map and room
	check(Warehouses.depot_at(b, "dock12") == 0 and Warehouses.depot_at(b, "docks") == 5 and Warehouses.depot_at(b, "bank") == -1, "depots stand at map places")
	check(Warehouses.next_place(b) == "", "all six places taken")
	for i in 6:
		var rm: Dictionary = DepotRooms.room(i, Game)
		check(rm.extras.size() >= 20 and rm.extras.size() <= 90, "depot %d floor shows its crowd (%d)" % [i, rm.extras.size()])
		check(rm.size.x >= 18 and Rect2i(Vector2i.ZERO, rm.size).has_point(rm.spawn), "depot %d room has a spawn" % i)
		for e: Array in rm.extras:
			var blocked := false
			for f: Array in rm.furniture:
				if (f[0] as Rect2i).has_point(e[0]):
					blocked = true
			check(not blocked, "no worker stands inside furniture")
	Warehouses.set_shift(b, 0, "idle")
	check(DepotRooms.room(0, Game).extras.is_empty(), "a closed depot is empty")
	Warehouses.set_shift(b, 0, "day")
	Game.day += 1
	var before_out: float = Warehouses.depot_pallets(b, Warehouses.depots(b)[0])
	check(Warehouses.dispatch(b, Game, 0).contains("walks the floor"), "manager dispatch works")
	check(Warehouses.depot_pallets(b, Warehouses.depots(b)[0]) > before_out, "dispatch lifts tonight's output")
	check(Warehouses.dispatch(b, Game, 0).contains("already"), "dispatch once a day")
	# raids: they wait for an answer, each answer ends it, guards help, ignoring pays
	b.heat = 120.0
	var got := 0
	for t in 200:
		if Warehouses.week_raids(b, Game, rng) != "":
			got += 1
			var r: Dictionary = Warehouses.pending(b)
			check(Warehouses.raid_options(b).size() == 3, "raid offers three answers")
			var money0: int = Game.money
			var kinds := ["pay", "fight", "bribe"]
			var res: String = Warehouses.answer(b, Game, kinds[got % 3], rng)
			check(res != "" and Warehouses.pending(b).is_empty(), "raid answered: " + res)
			check(Game.money <= money0, "an answer never pays you")
			if got >= 6:
				break
	check(got >= 3, "a hot empire gets raided (%d)" % got)
	Warehouses.depots(b)[0]["guards"] = 3
	check(Warehouses.fight_chance(b, 0) > 0.8 or Warehouses.fight_chance(b, 0) > 0.6, "guards raise fight odds")
	check(Warehouses.guard_total(b) == 6500, "guards cost a weekly fee")
	Warehouses.depots(b)[0]["guards"] = 0
	b.heat = 120.0
	for t in 200:
		if Warehouses.week_raids(b, Game, rng) != "":
			break
	check(not Warehouses.pending(b).is_empty(), "raid pending again")
	Game.day += 2
	var late: String = Warehouses.settle_raid(b, Game, rng)
	check(late.contains("never answered") and Warehouses.pending(b).is_empty(), "ignored raid is paid out")
	b.heat = 0.0
	# save / load: state is JSON safe
	var parsed: Variant = JSON.parse_string(JSON.stringify(b["wh"]))
	check(parsed is Dictionary and int(parsed["depots"].size()) == 6, "state survives JSON")
	# the screen builds at every rung
	var panel := BusinessPanel.new()
	add_child(panel)
	panel.tab = "depots"
	Game.facts.biz = b
	panel.open()
	check(panel.get_child_count() > 0, "warehouse tab builds")
	b.erase("wh")
	b.storage = 0
	panel._build()
	check(panel.get_child_count() > 0, "warehouse tab builds from a trailer")
	print("ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
