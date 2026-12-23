class_name MoneyFeel
extends RefCounted
## Money feel: milestone fanfares, the morning profit recap and hot-streak bonuses.
## State lives in Game.facts.juice: {done: {id: true}, in: today's takings, out: today's spending, best: biggest single payment, streak: profitable days in a row}.
## Pure rules here; the HUD draws the fanfare (hud.gd stamp + CoinBurst) and the recap card.

## Cash milestones, then business ones. [id, headline, sub-line]
const CASH_STEPS := [[1000, "FIRST $1,000"], [5000, "$5,000"], [25000, "$25,000"], [100000, "$100,000"], [500000, "HALF A MILLION"], [1000000, "MILLIONAIRE"]]
const DEPOT_STEPS := [1, 3, 5]
const STAFF_STEPS := [10, 25, 50, 100, 250]
const STREAK_MIN := 3 ## profitable days in a row before the bonus starts
const BONUS_PER_DAY := 0.02 ## of the day's takings, per streak day
const BONUS_DAYS := 5 ## the streak stops counting here
const BONUS_CAP := 500


static func st(game: Node) -> Dictionary:
	if not game.facts.has("juice"):
		game.facts.juice = {"done": {}, "in": 0, "out": 0, "best": 0, "streak": 0}
	return game.facts.juice


## Called by Game._cash for every dollar that moves in a business game.
static func track(game: Node, amount: int) -> void:
	var j := st(game)
	if amount > 0:
		j["in"] = int(j["in"]) + amount
		j["best"] = maxi(int(j["best"]), amount)
	else:
		j["out"] = int(j["out"]) - amount


## Close the day that is ending: returns {lines, net, streak, bonus} for the recap card, or {} when nothing moved.
static func close_day(game: Node) -> Dictionary:
	var j := st(game)
	var inc := int(j["in"])
	var out := int(j["out"])
	var best := int(j["best"])
	j["in"] = 0
	j["out"] = 0
	j["best"] = 0
	if inc == 0 and out == 0:
		return {}
	var net := inc - out
	j["streak"] = int(j["streak"]) + 1 if net > 0 else 0
	var streak := int(j["streak"])
	var lines: Array = [["Money in", inc, "base"]]
	if best > 0 and inc > best:
		lines.append(["Best payment", best, "base"])
	if out > 0:
		lines.append(["Money out", -out, "cut"])
	var bonus := bonus_for(inc, streak) if not PerroBiz.quiet(game.facts.get("biz", {})) else 0
	if bonus > 0:
		lines.append(["Hot streak x%d" % mini(streak, BONUS_DAYS), bonus, "base"])
	lines.append(["Day's profit" if net + bonus >= 0 else "Day's loss", net + bonus, "total"])
	return {"lines": lines, "net": net + bonus, "streak": streak, "bonus": bonus}


static func bonus_for(income: int, streak: int) -> int:
	if streak < STREAK_MIN or income <= 0:
		return 0
	return mini(BONUS_CAP, roundi(income * BONUS_PER_DAY * mini(streak, BONUS_DAYS)))


## Milestones newly reached: [[id, headline], ...]. A save that is already far along marks the old
## ones quietly and announces only the biggest new one.
static func check(game: Node) -> Array:
	var j := st(game)
	var done: Dictionary = j["done"]
	var fresh: Array = []
	for s in CASH_STEPS:
		var id := "cash_%d" % int(s[0])
		if game.money >= int(s[0]) and not done.has(id):
			fresh.append([id, str(s[1])])
	var b: Dictionary = game.facts.get("biz", {})
	if int(b.get("sold_total", 0)) > 0 and not done.has("first_sale"):
		fresh.append(["first_sale", "FIRST SALE"])
	if int(b.get("sold_total", 0)) >= 100 and not done.has("sold_100"):
		fresh.append(["sold_100", "100 BOXES MOVED"])
	if not game.facts.get("hires", {}).is_empty() and not done.has("first_hire"):
		fresh.append(["first_hire", "FIRST HIRE"])
	if b.has("storage"):
		if not j.has("storage0"):
			j["storage0"] = int(b.storage) # a start that begins in a warehouse does not cheer for it
		var names := {1: ["lockup", "OUT OF THE TRAILER"], 2: ["warehouse", "A WAREHOUSE OF YOUR OWN"], 3: ["warehouse_hidden", "FALSE FLOOR WAREHOUSE"]}
		for i in names:
			if int(b.storage) >= i and i > int(j["storage0"]) and not done.has(names[i][0]):
				fresh.append([names[i][0], names[i][1]])
	var n := staff(game)
	for step in STAFF_STEPS:
		if n >= step and not done.has("staff_%d" % step):
			fresh.append(["staff_%d" % step, "%d STAFF ON THE PAYROLL" % step])
	var turf: Dictionary = b.get("turf", {}).get("districts", {})
	var held := turf.values().filter(func(d): return d.get("owner", "") == "you").size()
	if held > 0 and not done.has("turf_1"):
		fresh.append(["turf_1", "FIRST TURF IS YOURS"])
	if held >= 5 and not done.has("turf_5"):
		fresh.append(["turf_5", "FIVE DISTRICTS UNDER YOUR FLAG"])
	var depots := Warehouses.count(b)
	for step in DEPOT_STEPS:
		if depots >= step and not done.has("depot_%d" % step):
			fresh.append(["depot_%d" % step, "FIRST DEPOT OPEN" if step == 1 else "%d DEPOTS RUNNING" % step])
	if CasinoOwn.owned(game) and not done.has("casino"):
		fresh.append(["casino", "YOU OWN THE CASINO"])
	for f in fresh:
		done[f[0]] = true
	if not j.get("seen", false) and fresh.size() > 1:
		fresh = [fresh[-1]] # first look at a save that is already far along: announce only the last one
	j["seen"] = true
	return fresh


## Coins to throw for a payment (more for bigger money, never a flood).
static func coins_for(amount: int) -> int:
	if amount <= 0:
		return 0
	return clampi(2 + int(log(float(amount)) / log(3.0)), 3, 24)


## Everyone on your payroll: crew, hires and and the warehouse staff.
static func staff(game: Node) -> int:
	var n: int = game.facts.get("hires", {}).size()
	if game.facts.has("biz"):
		n += Warehouses.staff(game.facts.biz)
	if game.crew != null:
		n += game.crew.alive_ids().size()
	return n


## Growth stages: [id, name, shown when]. The one-screen summary appears the first time you reach each.
static func stage(game: Node) -> int:
	return Warehouses.stage(game.facts.get("biz", {})) # 0 trailer .. 7 ruler of the city (warehouses.gd)


## Lines for the summary screen of the current stage: [label, value-text].
static func summary(game: Node) -> Array:
	var b: Dictionary = game.facts.get("biz", {})
	var turf: Dictionary = b.get("turf", {}).get("districts", {})
	var held := turf.values().filter(func(d): return d.get("owner", "") == "you").size()
	return [["Cash", "$" + Retro.fmt(game.money)], ["Staff", str(staff(game))], ["Boxes moved", str(int(b.get("sold_total", 0)))],
		["Properties", str(Sites.owned(b).size())], ["Depots", str(Warehouses.count(b))], ["Districts held", str(held)], ["Day", str(game.day)]]


## The stage you have just entered for the first time, or -1.
static func new_stage(game: Node) -> int:
	var j := st(game)
	var cur := stage(game)
	if not j.has("stage"):
		j["stage"] = cur # a start is not a promotion
		return -1
	if cur > int(j["stage"]):
		j["stage"] = cur
		return cur
	return -1
