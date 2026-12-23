class_name Warehouses
extends RefCounted
## Part 2 growth ladder, top half: from your first warehouse to a city-wide distribution empire.
## Trailer -> lockup -> warehouse (Business.STORAGE) -> up to six big depots with tens to hundreds of
## staff: hands, foremen (1 per SPAN hands) and a depot manager. Staff move PALLETS (BUY_LOT boxes) a day
## to wholesale markets: your four districts plus two regional routes per depot. Prices fall as you dump
## (the same supply rule as the street), so the work is spreading goods over more routes, not more hands.
## Weekly payroll and depot rent are real bills; a missed payroll drops morale, low morale cuts output and
## people quit. Pure rules; state is one JSON-safe Dictionary at biz.wh. UI: scripts/ui/warehouse_panel.gd.

const PALLET := 5 ## boxes per pallet (same as Business.BUY_LOT)
const DEPOTS := [
	{"name": "Dockside shed", "district": "H", "cap": 100, "price": 80000, "rent": 1500, "staff": 24},
	{"name": "Southside cold store", "district": "X", "cap": 150, "price": 150000, "rent": 3000, "staff": 40},
	{"name": "Downtown freight house", "district": "D", "cap": 200, "price": 350000, "rent": 5500, "staff": 60},
	{"name": "Cedar Flats cannery", "district": "B", "cap": 250, "price": 700000, "rent": 9000, "staff": 80},
	{"name": "Harbor terminal", "district": "H", "cap": 300, "price": 1400000, "rent": 14000, "staff": 100},
	{"name": "The Big Yard", "district": "D", "cap": 400, "price": 2500000, "rent": 22000, "staff": 120},
]
## Two wholesale routes open with each depot: [name, price multiplier].
const ROUTES := [
	[["Eastbank", 1.15], ["The Valley", 1.1]],
	[["Airport Row", 1.3], ["Mill Town", 1.1]],
	[["Uptown", 1.4], ["Port Road", 1.15]],
	[["The Hills", 1.3], ["Lakeside", 1.2]],
	[["Riverside", 1.4], ["Old Quarter", 1.2]],
	[["Capital Heights", 1.6], ["The Islands", 1.3]],
]
## The city-map place each depot stands at (buy it from that place's card; owned ones get a pin).
const PLACES := ["dock12", "cannery", "scrap", "railyard", "marina", "docks"]
const BUY_GOODS := ["cigarettes", "fakes", "booze", "stereos"] ## what the buyer may restock on his own
const WAGE_HAND := 250
const WAGE_FOREMAN := 900
const WAGE_MANAGER := 2500
const HIRE_FEE := 150
const SPAN := 10 ## hands one foreman can watch
const MAX_BATCH := 10
const PER_HAND := 0.4 ## pallets a hand moves on a day shift
const WHOLESALE := 0.8 ## wholesale pays this share of the street price
const MARGIN := 1.12 ## the buyer only restocks when a pallet sells for this much over cost
const DEPOT_DISCOUNT := 0.05 ## cheaper supply per depot (volume), up to 6 depots
const HEAT_PER_PALLET := 0.25 ## times the good's heat; foremen and managers keep it down
const FLOOR_PRICE := 0.3 ## stock already on the shelf sells down to this share of base price
const SHIFTS := {
	"day": {"name": "Day shift", "out": 1.0, "wage": 1.0, "mood": 0.0, "heat": 1.0, "tip": "Normal hours."},
	"double": {"name": "Double shift", "out": 1.7, "wage": 1.5, "mood": -0.8, "heat": 1.4, "tip": "70% more output for 50% more wages. People get tired and the street notices the night lights."},
	"idle": {"name": "Closed", "out": 0.0, "wage": 0.5, "mood": 0.4, "heat": 0.0, "tip": "Nobody works. Half wages keep them from leaving."},
}
const QUIT_MOOD := 15.0
const STRIKE_HIT := 25.0
const PAID_UP := 5.0

## Ladder stages: [name, what it looks like, test on (storage level, depots, staff, morale)].
const STAGES := [
	["Trailer hustler", "A rusty trailer and a bag of cigarettes."],
	["Corner dealer", "A lockup garage with a padlock."],
	["Warehouse boss", "A real warehouse. A forklift. A guy who counts."],
	["Distributor", "Your first depot and a crew in matching jackets."],
	["Wholesaler", "Two depots. Trucks with your name on them."],
	["Logistics baron", "Three depots. A dispatcher, a night shift, a lawyer on retainer."],
	["Port king", "Five depots. Cranes. Half the dock works for you."],
	["Ruler of the city", "The Big Yard. Hundreds on payroll. Nothing moves in town without you."],
]


static func st(b: Dictionary) -> Dictionary:
	if not b.has("wh"):
		b["wh"] = {"depots": [], "morale": 70.0, "supply": {}, "auto": true, "carry": 0.0, "last": {}, "paid_weeks": 0}
	return b["wh"]


static func depots(b: Dictionary) -> Array:
	return st(b)["depots"]


static func count(b: Dictionary) -> int:
	return depots(b).size()


## The warehouse empire opens in Part 2 (not in the Santo Perro story period) once you own a real warehouse.
static func available(b: Dictionary) -> bool:
	return not PerroBiz.quiet(b) and int(b.get("storage", 0)) >= 2


static func extra_cap(b: Dictionary) -> int:
	var n: int = 0
	for i in count(b):
		n += int(DEPOTS[i]["cap"])
	return n


static func hands(b: Dictionary) -> int:
	var n: int = 0
	for d: Dictionary in depots(b):
		n += int(d["hands"])
	return n


static func foremen(b: Dictionary) -> int:
	var n: int = 0
	for d: Dictionary in depots(b):
		n += int(d["foremen"])
	return n


static func managers(b: Dictionary) -> int:
	var n: int = 0
	for d: Dictionary in depots(b):
		if bool(d["manager"]):
			n += 1
	return n


static func staff(b: Dictionary) -> int:
	return hands(b) + foremen(b) + managers(b)


static func slots_used(d: Dictionary) -> int:
	return int(d["hands"]) + int(d["foremen"]) + (1 if bool(d["manager"]) else 0)


static func stage(b: Dictionary) -> int:
	var s: int = int(b.get("storage", 0))
	var n: int = count(b)
	var p: int = staff(b)
	var m: float = float(st(b)["morale"])
	if n >= 6 and p >= 300 and m >= 50.0:
		return 7
	if n >= 5 and p >= 200:
		return 6
	if n >= 3 and p >= 90:
		return 5
	if n >= 2 and p >= 40:
		return 4
	if n >= 1 and p >= 10:
		return 3
	return clampi(s, 0, 2)


static func stage_name(b: Dictionary) -> String:
	return STAGES[stage(b)][0]


## What the next rung needs, as a line, or "" at the top.
static func next_need(b: Dictionary) -> String:
	var i: int = stage(b) + 1
	if i >= STAGES.size():
		return ""
	var need: Array = [[1, 10], [1, 10], [1, 10], [1, 10], [2, 40], [3, 90], [5, 200], [6, 300]]
	if i <= 2:
		return "Next: %s. Move up to %s." % [STAGES[i][0], Business.STORAGE[i]["name"].to_lower()]
	return "Next: %s. Needs %d depot%s and %d staff (you have %d and %d)." % [STAGES[i][0], need[i][0], "" if int(need[i][0]) == 1 else "s", need[i][1], count(b), staff(b)]


# ---------- buying and hiring ----------

static func buy_depot(b: Dictionary, game: Node) -> String:
	if not available(b):
		return "You need a real warehouse first (and Part 2 open) before you can build a network."
	var n: int = count(b)
	if n >= DEPOTS.size():
		return "You already own every depot worth owning."
	var d: Dictionary = DEPOTS[n]
	if game.money < int(d["price"]):
		return "%s costs $%s." % [d["name"], Retro.fmt(int(d["price"]))]
	game._cash(-int(d["price"]), "Bought: " + str(d["name"]))
	depots(b).append({"hands": 0, "foremen": 0, "manager": false, "shift": "day"})
	Audio.upgrade()
	var r: Array = ROUTES[n]
	return "You buy the %s in %s. Room for %d boxes and %d staff, rent $%s a week. Two new wholesale routes open: %s and %s." % [str(d["name"]).to_lower(), Business.mname(d["district"]), int(d["cap"]), int(d["staff"]), Retro.fmt(int(d["rent"])), r[0][0], r[1][0]]


## Hire n of a role ("hand", "foreman", "manager") at depot i. Hiring takes whole batches; the fee is paid up front.
static func hire(b: Dictionary, game: Node, i: int, role: String, n: int) -> String:
	if i < 0 or i >= count(b):
		return "No such depot."
	var d: Dictionary = depots(b)[i]
	var room: int = int(DEPOTS[i]["staff"]) - slots_used(d)
	if role == "manager":
		n = 1
		if bool(d["manager"]):
			return "This depot already has a manager."
	n = mini(n, room)
	if n <= 0:
		return "%s is full (%d staff)." % [DEPOTS[i]["name"], int(DEPOTS[i]["staff"])]
	if role == "foreman" and int(d["foremen"]) + n > ceili(float(DEPOTS[i]["staff"]) / float(SPAN + 1)):
		return "That many foremen would have nobody to watch."
	var fee: int = n * HIRE_FEE * (3 if role == "manager" else (2 if role == "foreman" else 1))
	if game.money < fee:
		return "Hiring %d costs $%s up front." % [n, Retro.fmt(fee)]
	game._cash(-fee, "Hired %d %s%s" % [n, role, "s" if n > 1 else ""])
	if role == "manager":
		d["manager"] = true
	else:
		var key: String = "hands" if role == "hand" else "foremen"
		d[key] = int(d[key]) + n
	Audio.hire_bell()
	return "%d %s%s start at %s. %s" % [n, role, "s" if n > 1 else "", DEPOTS[i]["name"], "Sweeping already." if role == "hand" else ""]


## Fill a depot the sensible way: a manager, one foreman per SPAN hands, the rest hands. Stops when cash runs out.
static func staff_up(b: Dictionary, game: Node, i: int) -> String:
	if i < 0 or i >= count(b):
		return "No such depot."
	var d: Dictionary = depots(b)[i]
	var total: int = int(DEPOTS[i]["staff"])
	var want_f: int = (total - 1) / (SPAN + 1)
	var added: int = 0
	var spent_before: int = game.money
	if not bool(d["manager"]):
		if game.money >= HIRE_FEE * 3:
			hire(b, game, i, "manager", 1)
			added += 1
	while int(d["foremen"]) < want_f and game.money >= HIRE_FEE * 2:
		hire(b, game, i, "foreman", 1)
		added += 1
	var h: int = mini(total - slots_used(d), game.money / HIRE_FEE)
	if h > 0:
		hire(b, game, i, "hand", h)
		added += h
	if added == 0:
		return "%s is already full, or you can't cover the hiring fees." % DEPOTS[i]["name"]
	return "%d people start at %s. Hiring fees $%s. Payroll is now $%s a week." % [added, DEPOTS[i]["name"], Retro.fmt(spent_before - game.money), Retro.fmt(wage_total(b))]


static func fire(b: Dictionary, i: int, role: String, n: int) -> String:
	if i < 0 or i >= count(b):
		return ""
	var d: Dictionary = depots(b)[i]
	if role == "manager":
		d["manager"] = false
	else:
		var key: String = "hands" if role == "hand" else "foremen"
		n = mini(n, int(d[key]))
		d[key] = int(d[key]) - n
	var m: Dictionary = st(b)
	m["morale"] = maxf(0.0, float(m["morale"]) - 2.0) # word gets around
	Audio.fire_thud()
	return "Let go. The others notice who is next."


static func set_shift(b: Dictionary, i: int, shift: String) -> void:
	if i >= 0 and i < count(b) and SHIFTS.has(shift):
		depots(b)[i]["shift"] = shift


## Map helpers: which depot stands at a city place, and which place is the next one to buy.
static func depot_at(b: Dictionary, pid: String) -> int:
	var i: int = PLACES.find(pid)
	return i if i >= 0 and i < count(b) else -1


static func next_place(b: Dictionary) -> String:
	return PLACES[count(b)] if count(b) < PLACES.size() else ""


## Send the depot manager to walk the floor: once a day, +3 morale and 15% more output tonight.
static func dispatch(b: Dictionary, game: Node, i: int) -> String:
	if i < 0 or i >= count(b):
		return ""
	var d: Dictionary = depots(b)[i]
	if not bool(d["manager"]):
		return "There is no manager here. Hire one from the Warehouses tab."
	if int(d.get("dispatch_day", -1)) == game.day:
		return "The manager already walked the floor today."
	d["dispatch_day"] = game.day
	d["rush"] = true
	var m: Dictionary = st(b)
	m["morale"] = minf(100.0, float(m["morale"]) + 3.0)
	return "The manager walks the floor, shakes hands and cracks the whip. Morale up, and tonight's output is 15% higher."


# ---------- output ----------

## Supervision: foremen cover SPAN hands each; unwatched hands slack off (down to 40%).
static func supervision(d: Dictionary) -> float:
	var h: int = int(d["hands"])
	if h <= 0:
		return 1.0
	var covered: float = minf(1.0, float(int(d["foremen"]) * SPAN) / float(h))
	return 0.4 + 0.6 * covered


static func morale_mult(b: Dictionary) -> float:
	var m: float = float(st(b)["morale"])
	return 1.0 if m >= 50.0 else (0.5 + m / 100.0 if m >= 20.0 else 0.4)


static func depot_pallets(b: Dictionary, d: Dictionary) -> float:
	var sh: Dictionary = SHIFTS[d["shift"]]
	var mg: float = 1.1 if bool(d["manager"]) else 1.0
	if bool(d.get("rush", false)):
		mg *= 1.15
	return float(d["hands"]) * PER_HAND * float(sh["out"]) * supervision(d) * mg * morale_mult(b)


static func daily_pallets(b: Dictionary) -> float:
	var n: float = 0.0
	for d: Dictionary in depots(b):
		n += depot_pallets(b, d)
	return n


static func _discount(b: Dictionary) -> float:
	return 1.0 - DEPOT_DISCOUNT * float(count(b))


static func _heat_mult(b: Dictionary) -> float:
	return maxf(0.3, 1.0 - 0.04 * float(foremen(b)) / 3.0 - 0.1 * float(managers(b)))


## Wholesale markets open to you: [key, name, price multiplier or 0 for a core district].
static func markets(b: Dictionary) -> Array:
	var out: Array = []
	for d: String in Business.MARKETS:
		out.append([d, Business.mname(d), 0.0])
	for i in count(b):
		for r: Array in ROUTES[i]:
			out.append(["r:" + str(r[0]), str(r[0]), float(r[1])])
	return out


static func _price(b: Dictionary, m: Array, g: String) -> float:
	var base: float = float(Business.GOODS[g]["base"])
	if float(m[2]) == 0.0:
		return float(Business.price(b, str(m[0]), g)) * WHOLESALE
	var s: float = float(st(b)["supply"].get(str(m[0]) + ":" + g, 0.0))
	return base * float(m[2]) * clampf(1.0 - 0.03 * s, 0.4, 2.5) * BossMood.demand(int(b.get("day", 0)), g) * WHOLESALE


static func _push(b: Dictionary, m: Array, g: String) -> void:
	var sup: Dictionary = b["supply"] if float(m[2]) == 0.0 else st(b)["supply"]
	var k: String = str(m[0]) + ":" + g
	sup[k] = float(sup.get(k, 0.0)) + 1.0


# ---------- the day ----------

## Moves pallets: shelf stock first, restocking itself when it pays. Returns a news line or "".
static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var w: Dictionary = st(b)
	var late: String = settle_raid(b, game, rng)
	for k: String in w["supply"]:
		w["supply"][k] = maxf(0.0, float(w["supply"][k]) * 0.6 - 0.5)
	if count(b) == 0:
		return ""
	var out: Array = []
	if late != "":
		out.append(late)
	var msg: String = _morale_day(b, game, rng)
	if msg != "":
		out.append(msg)
	var flow: float = daily_pallets(b) + float(w["carry"])
	for dd: Dictionary in depots(b):
		dd["rush"] = false
	var cap: int = int(flow)
	w["carry"] = flow - float(cap)
	if cap <= 0 or HeatCase.laying_low(b, game):
		w["last"] = {"pallets": 0, "revenue": 0, "cost": 0}
		return "\n".join(out)
	var mk: Array = markets(b)
	var goods: Array = []
	for g: String in Business.GOODS:
		if Business.stock_of(b, g) >= PALLET or (bool(w["auto"]) and g in BUY_GOODS):
			goods.append(g)
	var cost_pp: Dictionary = {}
	for g: String in BUY_GOODS:
		cost_pp[g] = float(Business.buy_cost(g, "solid", b)) * _discount(b)
	var cache: Dictionary = {} # "market:good" -> wholesale price of one box now
	for m: Array in mk:
		for g: String in goods:
			cache[str(m[0]) + ":" + g] = _price(b, m, g)
	var cash: int = game.money
	var sold: int = 0
	var revenue: int = 0
	var spent: int = 0
	var heat: float = 0.0
	var bought: int = 0
	var shelf: int = Business.capacity(b) - Business.stock(b)
	while sold < cap:
		var best_v: float = 0.0
		var best_m: Array = []
		var best_g: String = ""
		var best_buy: bool = false
		for m: Array in mk:
			for g: String in goods:
				var p: float = float(cache[str(m[0]) + ":" + g]) * PALLET
				var has: bool = Business.stock_of(b, g) >= PALLET
				var v: float = 0.0
				var buy: bool = false
				if has and p >= FLOOR_PRICE * float(Business.GOODS[g]["base"]) * PALLET:
					v = p - FLOOR_PRICE * float(Business.GOODS[g]["base"]) * PALLET + 1.0
				elif bool(w["auto"]) and cost_pp.has(g) and p >= float(cost_pp[g]) * MARGIN and cash >= int(cost_pp[g]) and shelf >= PALLET:
					v = p - float(cost_pp[g])
					buy = true
				if v > best_v:
					best_v = v
					best_m = m
					best_g = g
					best_buy = buy
		if best_g == "":
			break
		var key: String = str(best_m[0]) + ":" + best_g
		var price: int = roundi(float(cache[key]) * PALLET)
		if best_buy:
			var c: int = roundi(float(cost_pp[best_g]))
			cash -= c
			spent += c
			bought += 1
		else:
			_take_stock(b, best_g)
		cash += price
		revenue += price
		sold += 1
		heat += float(Business.GOODS[best_g]["heat"]) * HEAT_PER_PALLET
		_push(b, best_m, best_g)
		cache[key] = _price(b, best_m, best_g)
	if sold == 0:
		w["last"] = {"pallets": 0, "revenue": 0, "cost": 0}
		out.append("The depots sat idle: no route paid enough to move a pallet.")
		return "\n".join(out)
	var hmult: float = 1.0
	for d: Dictionary in depots(b):
		hmult = maxf(hmult, float(SHIFTS[d["shift"]]["heat"]))
	b["heat"] = float(b["heat"]) + heat * _heat_mult(b) * hmult
	if spent > 0:
		game._cash(-spent, "Depots restocked %d pallets" % bought)
	game._cash(revenue, "Wholesale: %d pallets" % sold)
	w["last"] = {"pallets": sold, "revenue": revenue, "cost": spent}
	out.append("Wholesale: your depots moved %d pallets for $%s (restock $%s)." % [sold, Retro.fmt(revenue), Retro.fmt(spent)])
	return "\n".join(out)


static func _take_stock(b: Dictionary, g: String) -> void:
	var need: int = PALLET
	for l: Dictionary in b["lots"]:
		if l["good"] == g and need > 0:
			var t: int = mini(int(l["qty"]), need)
			l["qty"] = int(l["qty"]) - t
			need -= t
	b["lots"] = b["lots"].filter(func(l: Dictionary) -> bool: return int(l["qty"]) > 0)


## Morale drifts with shifts; the unhappy quit. Returns a line or "".
static func _morale_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var w: Dictionary = st(b)
	var drift: float = 0.0
	var n: int = 0
	for d: Dictionary in depots(b):
		var k: int = slots_used(d)
		drift += float(SHIFTS[d["shift"]]["mood"]) * float(k) + (0.3 if bool(d["manager"]) else 0.0) * float(k)
		n += k
	if n > 0:
		w["morale"] = clampf(float(w["morale"]) + drift / float(n) - 0.1, 0.0, 100.0)
	if float(w["morale"]) < QUIT_MOOD and n > 0 and rng.randf() < 0.3:
		var i: int = rng.randi() % count(b)
		var d: Dictionary = depots(b)[i]
		var q: int = maxi(1, int(d["hands"]) / 10)
		if int(d["hands"]) >= q and q > 0:
			d["hands"] = int(d["hands"]) - q
			return "%d hands walked off the %s. Nobody was paying them enough, or listening." % [q, str(DEPOTS[i]["name"]).to_lower()]
	return ""


# ---------- weekly ----------

static func wage_total(b: Dictionary) -> int:
	var t: float = 0.0
	for d: Dictionary in depots(b):
		var f: float = float(SHIFTS[d["shift"]]["wage"])
		t += (float(int(d["hands"]) * WAGE_HAND) + float(int(d["foremen"]) * WAGE_FOREMAN) + (WAGE_MANAGER if bool(d["manager"]) else 0)) * f
	return roundi(t)


static func rent_total(b: Dictionary) -> int:
	var t: int = 0
	for i in count(b):
		t += int(DEPOTS[i]["rent"])
	return t


static func weekly_total(b: Dictionary) -> int:
	return wage_total(b) + rent_total(b) + guard_total(b)


## Ledger lines for Business.week.
static func week_lines(b: Dictionary) -> Array:
	var out: Array = []
	if count(b) == 0:
		return out
	out.append(["Rent: %d depot%s" % [count(b), "" if count(b) == 1 else "s"], rent_total(b)])
	if staff(b) > 0:
		out.append(["Payroll: %d staff" % staff(b), wage_total(b)])
	if guard_total(b) > 0:
		out.append(["Depot guards", guard_total(b)])
	return out


## Called by Business.week with whether the money covers all weekly bills.
static func week(b: Dictionary, covered: bool) -> String:
	var w: Dictionary = st(b)
	if staff(b) == 0:
		return ""
	if covered:
		w["morale"] = minf(100.0, float(w["morale"]) + PAID_UP)
		w["paid_weeks"] = int(w["paid_weeks"]) + 1
		return ""
	w["morale"] = maxf(0.0, float(w["morale"]) - STRIKE_HIT)
	return "PAYROLL SHORT: %d people on your depots did not get paid in full. Morale %d. Output suffers until you fix it." % [staff(b), roundi(float(w["morale"]))]


static func mood_word(b: Dictionary) -> String:
	var m: float = float(st(b)["morale"])
	return "Ready to walk" if m < 25 else ("Grumbling" if m < 50 else ("Steady" if m < 80 else "Devoted"))


# ---------- raids and defence ----------
## Each week every depot may be hit by the cops (when your heat is high) or by a gang that dislikes you.
## The hit waits for your answer (panel banner); if you ignore it, it is paid out the next night.
const GUARD_LEVELS := [["No guards", 0], ["Night watch", 1200], ["Armed guards", 3000], ["Private army", 6500]]
const GUARD_CUT := [1.0, 0.7, 0.45, 0.25] ## raid chance multiplier by guard level
const RAID_BASE := 0.07 ## per depot per week, before heat, bad blood and guards
const DEMAND_WEEKS := 4 ## what a raid costs you: this many weeks of the depot's rent


static func guards(d: Dictionary) -> int:
	return int(d.get("guards", 0))


static func guard_total(b: Dictionary) -> int:
	var t: int = 0
	for d: Dictionary in depots(b):
		t += int(GUARD_LEVELS[guards(d)][1])
	return t


static func set_guards(b: Dictionary, game: Node, i: int, lvl: int) -> String:
	if i < 0 or i >= count(b):
		return ""
	lvl = clampi(lvl, 0, GUARD_LEVELS.size() - 1)
	depots(b)[i]["guards"] = lvl
	return "%s: %s ($%s a week)." % [DEPOTS[i]["name"], GUARD_LEVELS[lvl][0], Retro.fmt(int(GUARD_LEVELS[lvl][1]))]


static func pending(b: Dictionary) -> Dictionary:
	return st(b).get("raid", {})


static func demand(i: int) -> int:
	return int(DEPOTS[i]["rent"]) * DEMAND_WEEKS


## Weekly roll. Returns a news line when a raid lands (and waits for an answer).
static func week_raids(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var w: Dictionary = st(b)
	if count(b) == 0 or PerroBiz.quiet(b) or not pending(b).is_empty():
		return ""
	for i in count(b):
		var d: Dictionary = depots(b)[i]
		var by: String = ""
		var heat: float = float(b.get("heat", 0.0))
		var rivals: Array = []
		if not PerroBiz.calm(b):
			for g: String in game.FACTIONS:
				if g != game.gang and Turf.feeling(b, g) <= -10:
					rivals.append(g)
		var p_cops: float = RAID_BASE * clampf(heat / 40.0, 0.0, 3.0)
		var p_gang: float = RAID_BASE * 1.5 * minf(3.0, float(rivals.size())) if not rivals.is_empty() else 0.0
		if not rivals.is_empty():
			p_gang *= 1.0 + RivalDealers.pressure(b, str(DEPOTS[i]["district"])) # dealers squeezed out want your depot gone
		var cut: float = float(GUARD_CUT[guards(d)])
		var roll: float = rng.randf()
		if roll < p_cops * cut:
			by = "cops"
		elif roll < (p_cops + p_gang) * cut:
			by = rivals[rng.randi() % rivals.size()]
		if by == "":
			continue
		w["raid"] = {"i": i, "by": by, "day": game.day}
		var who: String = "A police squad" if by == "cops" else str(game.FACTIONS[by]["name"])
		return "RAID: %s hit the %s. They want $%s or a fight. Open the Warehouses tab and decide." % [who, str(DEPOTS[i]["name"]).to_lower(), Retro.fmt(demand(i))]
	return ""


static func raid_options(b: Dictionary) -> Array:
	var r: Dictionary = pending(b)
	if r.is_empty():
		return []
	var c: int = demand(int(r["i"]))
	var out: Array = [["pay", "Pay them off ($%s)" % Retro.fmt(c)], ["fight", "Fight it out (risky)"]]
	if r["by"] == "cops":
		out.append(["bribe", "Slip the captain an envelope ($%s)" % Retro.fmt(roundi(c * 0.6))])
	else:
		out.append(["retaliate", "Pay a crew to hit back ($%s)" % Retro.fmt(roundi(c * 0.5))])
	return out


static func fight_chance(b: Dictionary, i: int) -> float:
	var d: Dictionary = depots(b)[i]
	var c: float = 0.4 + 0.15 * float(guards(d)) + (0.1 if bool(d["manager"]) else 0.0) + minf(0.1, float(d["hands"]) / 1000.0)
	return clampf(c, 0.1, 0.9)


## Answer the waiting raid. kind: pay, fight, bribe, retaliate.
static func answer(b: Dictionary, game: Node, kind: String, rng: RandomNumberGenerator) -> String:
	var r: Dictionary = pending(b)
	if r.is_empty():
		return "Nothing is waiting."
	var i: int = int(r["i"])
	var by: String = str(r["by"])
	var c: int = demand(i)
	var d: Dictionary = depots(b)[i]
	var name: String = str(DEPOTS[i]["name"])
	var rival: bool = by != "cops"
	match kind:
		"pay":
			var paid: int = mini(c, game.money)
			game._cash(-paid, "Paid off raiders at " + name)
			st(b).erase("raid")
			if rival:
				Turf._change(b, by, 4)
			return "You pay $%s. They leave, for now. Word gets around that you pay." % Retro.fmt(paid)
		"bribe":
			if by != "cops":
				return "That only works on the cops."
			var cost: int = roundi(c * 0.6)
			if game.money < cost:
				return "The envelope costs $%s." % Retro.fmt(cost)
			game._cash(-cost, "Captain's envelope for " + name)
			b["heat"] = maxf(0.0, float(b["heat"]) - 15.0)
			st(b).erase("raid")
			return "The captain pockets it and the squad turns round. Heat down 15."
		"retaliate":
			if not rival:
				return "You can't hit the cops."
			var cost2: int = roundi(c * 0.5)
			if game.money < cost2:
				return "A crew for hire costs $%s." % Retro.fmt(cost2)
			game._cash(-cost2, "Payback on " + str(game.FACTIONS[by]["name"]))
			Turf._change(b, by, -12)
			b["heat"] = float(b["heat"]) + 6.0
			st(b).erase("raid")
			return "Your crew torches a %s truck. They will think twice, but they will not forget. (Heat +6)" % str(game.FACTIONS[by]["name"])
		"fight":
			var won: bool = rng.randf() < fight_chance(b, i)
			st(b).erase("raid")
			if won:
				b["heat"] = float(b["heat"]) + 5.0
				if rival:
					Turf._change(b, by, -5)
				return "Your people hold the %s. The raiders run. Heat +5." % name.to_lower()
			var lost: int = mini(roundi(c * 1.5), game.money)
			game._cash(-lost, "Raid losses at " + name)
			var hurt: int = mini(int(d["hands"]), maxi(2, int(d["hands"]) / 12))
			d["hands"] = int(d["hands"]) - hurt
			var m: Dictionary = st(b)
			m["morale"] = maxf(0.0, float(m["morale"]) - 10.0)
			return "You lose the fight. $%s gone, %d hands hurt or run off, and morale takes a beating." % [Retro.fmt(lost), hurt]
	return ""


## Unanswered raids are paid out the next night.
static func settle_raid(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var r: Dictionary = pending(b)
	if r.is_empty() or int(r["day"]) >= game.day:
		return ""
	return "You never answered the raid. " + answer(b, game, "pay", rng)
