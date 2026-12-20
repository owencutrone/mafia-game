extends Node
## Balance sim 3: bots with different strategies play Part 2 for 12 weeks. Run as a Driver autoload in a copy of the repo:
##   godot --headless --path <copy>  (with Driver="*res://tools/sim/sim_balance3.gd" under [autoload])
## Prints net worth by week (cash - debt), peak heat, raids, bankruptcies. Env SIM_SEEDS, SIM_WEEKS.
var rng := RandomNumberGenerator.new()
var peak_heat := 0.0
var stats := {}

func b() -> Dictionary:
	return Game.facts.biz

func best_market(g: String) -> String:
	var best := "H"
	for d in Business.MARKETS:
		if Business.price(b(), d, g) > Business.price(b(), best, g):
			best = d
	return best

func setup_game(seed_v: int, stayed: bool) -> void:
	rng.seed = seed_v
	seed(seed_v)
	Game.new_game("romano", "")
	Game.money = 45000 if stayed else 1500
	Game._start_outfit(stayed)
	Game.crew = Crew.new()
	peak_heat = 0.0
	stats = {"raids_biz": 0, "debt_peak": 0, "cash_min": 99999999, "contracts": 0, "buys": 0}

func hire_cheap() -> void:
	for id in Hiring.pool(Game):
		if Game.crew.members.has(id): continue
		if Game.money > int(Hiring.get_c(id).fee) + 400:
			Hiring.hire(Game, id)
			return

func crew_free() -> String:
	for id in Game.crew.alive_ids():
		if Game.crew.is_available(id, Game.day) and not id in Production.busy(b()):
			return id
	return ""

func any_free() -> String:
	for id in Game.crew.alive_ids():
		if Game.crew.is_available(id, Game.day):
			return id
	return ""

## buy lots of g (solid) up to target stock
func stock_up(g: String, target: int, sup := "solid") -> void:
	while Game.money > Business.buy_cost(g, sup) + 250 and Business.stock(b()) + Business.BUY_LOT <= Business.capacity(b()) and Business.stock_of(b(), g) < target:
		Business.buy(b(), Game, g, sup, rng)

func sell_street_runner(g: String) -> void:
	Business.sell(b(), Game, best_market(g), g, Business.STREET_PER_DAY)
	var id := any_free()
	if id != "" and Business.stock_of(b(), g) > 0:
		var d := "H" if best_market(g) != "H" else "X"
		BizOptions.runner(b(), Game, d, g, BizOptions.RUNNER_PER_DAY, id, rng)

func tend_lines() -> void:
	var ls := Production.lines(b())
	for i in ls.size():
		var l: Dictionary = ls[i]
		if l.workers.size() < 2:
			var id := crew_free()
			if id != "": Production.assign(b(), Game, i, id)
		if float(l.progress) >= 1.0:
			Production.harvest(b(), Game, i, rng)
		if float(l.get("supplies", 1.0)) < 0.3:
			Production.resupply(b(), Game, i, "buy", "", rng)

func handle_heat(careful: bool) -> void:
	var bb := b()
	if bb.has("problem"): BizOptions # leave
	if int(bb.debt) > 0 and Game.money > int(bb.debt) + 600: Business.repay(bb, Game)
	if careful:
		if float(bb.heat) > 70 and Game.money > 1200: Sites.laylow(bb, Game, "bribe", "", rng)
		if HeatCase.stage(bb) >= 3: HeatCase.pay_off(bb, Game, rng) if Game.money > 2500 else HeatCase.lay_low(bb, Game)
		if not bool(bb.get("raid_guard", false)) and float(bb.heat) > 60 and Game.money > 2000: Sites.hire_guards(bb, Game)
	else:
		if HeatCase.stage(bb) >= 3: HeatCase.lay_low(bb, Game)

func day_idle() -> void:
	pass

func day_trader() -> void:
	if Game.crew.alive_ids().is_empty(): hire_cheap()
	var g := "booze" if Game.day % 2 == 0 else "stereos"
	stock_up(g, 15)
	sell_street_runner(g)
	var bb := b()
	if int(bb.storage) < 3 and Game.money > int(Business.STORAGE[int(bb.storage) + 1].price) * 1.6: Business.upgrade(bb, Game)
	handle_heat(true)

func day_fencer() -> void:
	var g := "stereos"
	stock_up(g, 15)
	BizOptions.fence(b(), Game, g)
	handle_heat(false)

## Staged bots: always keep trading (street + runner), and buy the next goal on the list when cash allows it.
const GOALS := {
	"lockup": ["storage", 1], "warehouse": ["storage", 2], "hidden": ["storage", 3],
	"weed": ["line", "weed"], "pills": ["line", "pills"], "guns": ["line", "guns"], "cutting": ["line", "cutting"], "smuggling": ["line", "smuggling"],
	"cellar": ["site", "cellar"], "garage": ["site", "garage"], "farm": ["site", "farm"],
	"security1": ["sec", 1], "security2": ["sec", 2],
	"gear": ["gear", 0], "station": ["station", 0],
}
var plan: Array = []
var turf_too := false

func goal_cost(g: String) -> int:
	var d: Array = GOALS[g]
	match d[0]:
		"storage": return int(Business.STORAGE[d[1]].price)
		"line": return int(Production.PRODUCTS[d[1]].cost)
		"site": return int(Sites.SITES[d[1]].price)
		"sec": return int(Business.SECURITY[d[1]][1])
		"gear":
			var ls := Production.lines(b())
			return Production.equip_cost(ls[0]) if not ls.is_empty() and int(ls[0].get("equip", 0)) < 3 else 99999999
		"station":
			var ls2 := Production.lines(b())
			return Production.staff_cost(ls2[0]) if not ls2.is_empty() and int(ls2[0].get("staff", 0)) < 2 else 99999999
	return 99999999

func goal_done(g: String) -> bool:
	var d: Array = GOALS[g]
	var bb := b()
	match d[0]:
		"storage": return int(bb.storage) >= int(d[1])
		"line": return Production.lines(bb).any(func(l): return l.product == d[1])
		"site": return d[1] in Sites.owned(bb)
		"sec": return int(bb.get("security", 0)) >= int(d[1])
		"gear": return not Production.lines(bb).is_empty() and int(Production.lines(bb)[0].get("equip", 0)) >= 3
		"station": return not Production.lines(bb).is_empty() and int(Production.lines(bb)[0].get("staff", 0)) >= 2
	return false

func goal_do(g: String) -> void:
	var d: Array = GOALS[g]
	var bb := b()
	match d[0]:
		"storage": Business.upgrade(bb, Game)
		"line":
			var site := ""
			if Production.at_site(bb, "").size() >= Production.floor_space(bb, ""):
				for sid in Sites.owned(bb):
					if Production.at_site(bb, sid).size() < Production.floor_space(bb, sid):
						site = sid
						break
			Production.setup(bb, Game, d[1], site)
		"site": Sites.buy(bb, Game, d[1])
		"sec": Business.security_upgrade(bb, Game)
		"gear": Production.equip(bb, Game, 0)
		"station": Production.add_station(bb, Game, 0)

func can_place(g: String) -> bool:
	var d: Array = GOALS[g]
	var bb := b()
	if d[0] == "storage":
		return int(bb.storage) == int(d[1]) - 1
	if d[0] == "line":
		if int(bb.storage) < int(Production.PRODUCTS[d[1]].min_storage) and Sites.owned(bb).is_empty(): return false
		var room: int = Production.floor_space(bb, "") - Production.at_site(bb, "").size()
		for sid in Sites.owned(bb): room += Production.floor_space(bb, sid) - Production.at_site(bb, sid).size()
		return room > 0
	return true

func day_staged() -> void:
	var bb := b()
	var lines_n := Production.lines(bb).size()
	if Game.crew.alive_ids().size() < maxi(1, mini(2 * lines_n, 4)): hire_cheap()
	for g in plan:
		if goal_done(g) or not can_place(g): continue
		if Game.money >= goal_cost(g) + 500: goal_do(g)
		break   # one goal at a time: save for the next one
	tend_lines_all()
	var best := ""
	var best_q := 0
	for k in Business.GOODS:
		if Business.stock_of(bb, k) > best_q: best = k; best_q = Business.stock_of(bb, k)
	if best != "" and best_q >= 5: sell_street_runner(best)
	if Business.stock(bb) > Business.capacity(bb) * 0.8:
		for k in Business.GOODS: BizOptions.fence(bb, Game, k)
	if lines_n == 0 or Business.stock(bb) < 6:
		var g2 := "booze" if Game.day % 2 == 0 else "stereos"
		stock_up(g2, 10)
		sell_street_runner(g2)
	if bb.has("contract"):
		var id := any_free()
		Contracts.fulfil(bb, Game, "convoy" if id != "" else "meet", id, rng)
	if turf_too:
		for d in ["D", "E", "S", "R", "O", "C"]:
			if Game.money > 1500 and Turf.owner(bb, d) == "": Turf.buy_in(bb, Game, d)
	handle_heat(true)

func tend_lines_all() -> void:
	var bb := b()
	var ls := Production.lines(bb)
	for i in ls.size():
		var l: Dictionary = ls[i]
		var cap: int = Production.MAX_WORKERS + int(l.get("staff", 0))
		while l.workers.size() < cap:
			var id := crew_free()
			if id == "": break
			Production.assign(bb, Game, i, id)
		if float(l.progress) >= 1.0:
			Production.harvest(bb, Game, i, rng)
		if float(l.get("supplies", 1.0)) < 0.3:
			Production.resupply(bb, Game, i, "buy", "", rng)

func asset_value() -> int:
	var bb := b()
	var v := 0.0
	for i in range(1, int(bb.storage) + 1): v += Business.STORAGE[i].price
	for sid in Sites.owned(bb): v += Sites.SITES[sid].price
	for pid in Property.owned(Game): v += Property.PROPS[pid].price
	for l in Production.lines(bb):
		v += Production.PRODUCTS[l.product].cost
		for e in int(l.get("equip", 0)): v += Production.PRODUCTS[l.product].cost * Production.EQUIP_FRAC * (e + 1)
		for e in int(l.get("staff", 0)): v += Production.PRODUCTS[l.product].cost * Production.STATION_FRAC * (e + 1)
	for i in range(1, int(bb.get("security", 0)) + 1): v += Business.SECURITY[i][1]
	v += 600.0 * Turf.yours(bb).size()
	v *= 0.6
	for k in Business.GOODS: v += Business.stock_of(bb, k) * Business.GOODS[k].base * 0.55
	return roundi(v)

func day_contractor() -> void:
	var bb := b()
	if Game.crew.alive_ids().is_empty(): hire_cheap()
	if int(bb.storage) < 1 and Game.money > 900: Business.upgrade(bb, Game)
	stock_up("powder", 20)
	if bb.has("contract"):
		var id := any_free()
		Contracts.fulfil(bb, Game, "convoy" if id != "" else "meet", id, rng)
	elif Business.stock(bb) >= 20:
		pass
	else:
		sell_street_runner("powder")
	handle_heat(true)

func day_turf() -> void:
	var bb := b()
	for d in ["D", "E", "S", "R", "O", "C"]:
		if Game.money > 700 and Turf.owner(bb, d) == "": Turf.buy_in(bb, Game, d)
	stock_up("booze", 10)
	sell_street_runner("booze")
	handle_heat(true)

func day_props() -> void:
	for id in ["bakery", "laundromat", "walkup", "bar", "penthouse"]:
		if not id in Property.owned(Game) and Game.money > int(Property.PROPS[id].price) + 700: Property.buy(Game, id)
	stock_up("booze", 10)
	sell_street_runner("booze")
	handle_heat(true)

## mode: "honest" roulette | "cheat" past-posting | "slots" honest | "slotcheat" | "bj" counting blackjack. back = high-roller room.
var casino_mode := "honest"
var casino_back := false
func day_gambler() -> void:
	if casino_back:
		Casino.state(Game).rel = 25   # assume you've befriended Lou
	Casino.cool_down(Game)
	for i in 20:
		if Casino.banned(Game) or Game.money < 60: break
		var bet := mini(Casino.limit(Game, casino_back), maxi(10, Game.money / 8))
		match casino_mode:
			"honest": Casino.roulette(Game, bet, "red", 0, rng, casino_back)
			"cheat": Casino.roulette(Game, bet, "red", 0, rng, casino_back, true)
			"slots": Casino.slots(Game, bet, rng)
			"slotcheat": Casino.slots(Game, bet, rng, true)
			"bj":
				var cnt: int = int(Casino.hand(Game).get("count", 0))
				Casino.bj_deal(Game, bet * (3 if cnt >= 4 else 1), rng, casino_back, true)
				while not Casino.hand(Game).done and Casino.total(Casino.hand(Game).player) < 17:
					Casino.bj_hit(Game, rng)
				if not Casino.hand(Game).done: Casino.bj_stand(Game, rng)

func play(strategy: String, seed_v: int, stayed: bool, weeks: int) -> Dictionary:
	setup_game(seed_v, stayed)
	var weekly := []
	var cashly := []
	for day in weeks * 7:
		match strategy:
			"idle": day_idle()
			"trader": day_trader()
			"fencer": day_fencer()
			"grower": plan = ["lockup", "weed", "gear", "station"]; day_staged()
			"industrial": plan = ["lockup", "weed", "warehouse", "pills", "cellar", "guns", "gear", "cutting", "garage", "smuggling", "station", "farm"]; day_staged()
			"guns": plan = ["lockup", "weed", "warehouse", "guns", "gear"]; day_staged()
			"powder": plan = ["lockup", "weed", "warehouse", "cutting", "gear"]; day_staged()
			"smuggler": plan = ["lockup", "smuggling", "warehouse", "gear"]; day_staged()
			"smart": plan = ["lockup", "weed", "warehouse", "pills", "cellar", "security1", "guns", "gear", "garage", "security2", "cutting", "farm", "hidden"]; turf_too = true; day_staged()
			"props": day_props()
			"contractor": day_contractor()
			"turf": day_turf()
			"gambler": casino_mode = "honest"; casino_back = false; day_gambler()
			"casino_cheat": casino_mode = "cheat"; casino_back = false; day_gambler()
			"casino_cheat_back": casino_mode = "cheat"; casino_back = true; day_gambler()
			"casino_slots": casino_mode = "slots"; casino_back = false; day_gambler()
			"casino_slotcheat": casino_mode = "slotcheat"; casino_back = false; day_gambler()
			"casino_bj": casino_mode = "bj"; casino_back = false; day_gambler()
		peak_heat = maxf(peak_heat, float(b().heat))
		stats.cash_min = mini(int(stats.cash_min), Game.money)
		stats.debt_peak = maxi(int(stats.debt_peak), int(b().debt))
		var before_raids := int(HeatCase.case(b()).raids)
		var msg: String = Game.sleep()
		if "POLICE RAID" in msg: stats.raids_biz += 1
		Game.facts.erase("wait_to")
		if day % 7 == 6:
			weekly.append(Game.money - int(b().debt) + asset_value())
			cashly.append(Game.money - int(b().debt))
	return {"weekly": weekly, "cashly": cashly, "heat": roundi(peak_heat), "raids": int(stats.raids_biz), "case_raids": int(HeatCase.case(b()).raids), "debt_peak": int(stats.debt_peak), "cash_min": int(stats.cash_min), "lines": Production.lines(b()).size(), "turf": Turf.yours(b()).size(), "contracts": int(stats.contracts), "crew": Game.crew.alive_ids().size()}

func _ready() -> void:
	await get_tree().process_frame
	var weeks := int(OS.get_environment("SIM_WEEKS")) if OS.get_environment("SIM_WEEKS") != "" else 12
	var seeds := int(OS.get_environment("SIM_SEEDS")) if OS.get_environment("SIM_SEEDS") != "" else 4
	var only := OS.get_environment("SIM_ONLY")
	var strategies := ["idle", "trader", "grower", "guns", "powder", "smuggler", "industrial", "smart", "props", "contractor", "turf", "gambler", "casino_cheat", "casino_cheat_back", "casino_slots", "casino_slotcheat", "casino_bj"]
	for st in strategies:
		if only != "" and st != only: continue
		for stayed in [false, true]:
			var finals := []
			var agg := {"heat": 0, "raids": 0, "case_raids": 0, "debt_peak": 0, "cash_min": 0}
			var mid := []
			var cash1 := []
			for s in seeds:
				var r := play(st, s + 1, stayed, weeks)
				finals.append(r.weekly[-1])
				mid.append(r.weekly)
				if s == 0: cash1 = r.cashly
				for k in agg: agg[k] += r[k]
			finals.sort()
			print("%-10s %s  median net %7d  min %7d  max %7d | heat %3d raids %.1f case-raids %.1f debt %5d lowcash %5d" % [st, "STAY " if stayed else "LEAVE", finals[finals.size() / 2], finals[0], finals[-1], agg.heat / seeds, float(agg.raids) / seeds, float(agg.case_raids) / seeds, agg.debt_peak / seeds, agg.cash_min / seeds])
			var w: Array = mid[0]
			print("            seed1 worth: ", str(w), "\n            seed1 cash : ", str(cash1))
	get_tree().quit(0)
