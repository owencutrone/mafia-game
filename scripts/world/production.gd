class_name Production
extends RefCounted
## Part 2: product lines in your hideout (Owen: "I want to see the plants growing").
## State: Game.facts.biz.lines = [{id, product, stage, progress, workers, care, quality}]
##   product: key of PRODUCTS. stage: index into PRODUCTS[product].stages (last = ready).
##   progress: 0..1 through the whole run. workers: crew ids on this line (max 2).
##   care: 0..1, raised by tending, decays daily. quality: 1..5, set at harvest.
## The production-floor art reads exactly these fields (plus PRODUCTS[product].stages names).

const PRODUCTS := {
	"weed": {"name": "Weed grow", "good": "weed", "cost": 8000, "tank": 120, "min_storage": 1, "days": 6, "yield": 12, "heat": 0.3,
		"stages": ["Seedlings", "Growing", "Flowering", "Drying", "Ready to harvest"],
		"lines": ["%s waters the plants and talks to them. Says it helps.", "%s trims the leaves with nail scissors. Very focused.", "%s moves the lamps an inch to the left. Then back."]},
	"guns": {"name": "Gun workshop", "good": "guns", "cost": 25000, "tank": 240, "min_storage": 2, "days": 4, "yield": 5, "heat": 0.75,
		"stages": ["Parts in", "Assembly", "Test fire", "Crated", "Ready to move"],
		"lines": ["%s files serial numbers off. Whistling.", "%s test-fires into a mattress. The neighbors think it's a car.", "%s packs the crates with straw like they're eggs."]},
	"cutting": {"name": "Cutting house", "good": "powder", "cost": 30000, "tank": 180, "min_storage": 2, "days": 3, "yield": 5, "heat": 1.25,
		"stages": ["Bricks in", "Cutting", "Weighing", "Bagging", "Ready to move"],
		"lines": ["%s works in a mask and goggles, like a very nervous chef.", "%s weighs everything twice. Writes it down three times.", "%s sneezes. Everyone freezes."]},
	"pills": {"name": "Pill press", "good": "pills", "cost": 18000, "tank": 200, "min_storage": 1, "days": 4, "yield": 10, "heat": 0.6,
		"stages": ["Powder in", "Mixing", "Pressing", "Counting", "Ready to move"],
		"lines": ["%s feeds the press. It goes ka-chunk. Every time.", "%s counts pills into jars by the hundred.", "%s stamps a little horseshoe on each one. Branding."]},
	"smuggling": {"name": "Smuggling run", "good": "cigarettes", "alt_good": "booze", "cost": 12000, "tank": 120, "min_storage": 1, "days": 5, "yield": 18, "heat": 0.15, "seize": 0.15,
		"stages": ["Boat booked", "At sea", "Unloading", "Hiding it", "Ready"],
		"lines": ["%s waits at the pier with a flashlight and a thermos.", "%s bribes the harbor guy with a fruit basket.", "%s repaints the crates as 'MACHINE PARTS'."]},
}
const MAX_WORKERS := 2
const MAX_EQUIP := 3
const SUPPLY_RUNS := 2.0   # a full tank makes two runs (GTA: supplies burn as product is made)
const SUPPLY_FRAC := 0.4   # fallback: a full tank costs this share of the setup price (each product sets its own "tank")
const EQUIP_FRAC := 0.35   # gear: this share of the setup price per level
const STATION_FRAC := 0.3  # work station: this share of the setup price per station
const STEAL_DANGER := {"weed": 3, "guns": 6, "cutting": 8, "pills": 5, "smuggling": 4}
const EQUIP_NAMES := ["Basic gear", "Better gear", "Pro gear", "Top-shelf gear"]


static func lines(b: Dictionary) -> Array:
	if not b.has("lines"):
		b.lines = []
	return b.lines


static func busy(b: Dictionary) -> Array:
	var out := []
	for l in lines(b):
		out.append_array(l.workers)
	return out


static func at_site(b: Dictionary, site: String) -> Array:
	return lines(b).filter(func(l): return str(l.get("site", "")) == site)


static func floor_space(b: Dictionary, site: String) -> int:
	return int(b.storage) if site == "" else int(Sites.SITES[site].floor)


static func setup(b: Dictionary, game: Node, product: String, site := "") -> String:
	var p: Dictionary = PRODUCTS[product]
	if site == "" and int(b.storage) < int(p.min_storage):
		return "A %s needs a %s or bigger." % [p.name.to_lower(), Business.STORAGE[int(p.min_storage)].name.to_lower()]
	if at_site(b, site).size() >= floor_space(b, site):
		return "No floor space for another line there. Move somewhere bigger or buy another place."
	if game.money < int(p.cost):
		return "Setting up a %s costs $%s." % [p.name.to_lower(), Retro.fmt(int(p.cost))]
	game._cash(-int(p.cost), "Set up: " + p.name)
	lines(b).append({"id": "%s_%d" % [product, game.day], "product": product, "stage": 0, "progress": 0.0, "workers": [], "care": 0.5, "quality": 0, "supplies": 1.0, "equip": 0, "site": site})
	return "You set up a %s. Now put somebody on it." % p.name.to_lower()


static func assign(b: Dictionary, game: Node, i: int, id: String) -> String:
	var l: Dictionary = lines(b)[i]
	if id == "" or game.crew == null or not game.crew.members.has(id) or not game.crew.members[id].alive:
		return "Nobody free to put on it. Hire someone."
	if id in busy(b):
		return "%s is already on a line." % game._short(id)
	if l.workers.size() >= MAX_WORKERS + int(l.get("staff", 0)):
		return "That line is full. Add a work station."
	l.workers.append(id)
	return "%s is on the %s now." % [game._short(id), PRODUCTS[l.product].name.to_lower()]


static func unassign(b: Dictionary, i: int) -> String:
	var l: Dictionary = lines(b)[i]
	if l.workers.is_empty():
		return "Nobody's on it."
	var id: String = l.workers.pop_back()
	return "%s steps off the line." % id.capitalize()


## You lend a hand: care goes up (better quality).
static func tend(b: Dictionary, game: Node, i: int) -> String:
	var l: Dictionary = lines(b)[i]
	l.care = minf(1.0, float(l.care) + 0.25)
	game.pass_time(1.0)
	return "You spend an hour on the %s. It looks happier." % PRODUCTS[l.product].name.to_lower()


static func _skill(game: Node, l: Dictionary) -> float:
	var s := 0.0
	for id in l.workers:
		if game.crew != null and game.crew.members.has(id) and game.crew.members[id].alive:
			s += float(game.crew.members[id].skill)
	return s / maxf(1.0, float(l.workers.size()))


## Daily tick: progress depends on workers (none = it barely moves), care decays, heat rises.
static func tick(b: Dictionary, game: Node) -> String:
	if RivalWar.burned(b):
		return "The hideout is burned out. Production is stopped until you repair it (Turf & rivals tab)."
	var out := []
	for l in lines(b):
		var p: Dictionary = PRODUCTS[l.product]
		var live: Array = l.workers.filter(func(id): return game.crew != null and game.crew.members.has(id) and game.crew.members[id].alive)
		l.workers = live
		var sup: float = float(l.get("supplies", 1.0))
		if sup <= 0.0 and float(l.progress) < 1.0:
			out.append("%s: OUT OF SUPPLIES. Nothing moves until you restock." % p.name)
			b.heat = float(b.heat) + float(p.heat) * 0.3
			continue
		var speed := (0.25 if live.is_empty() else (0.75 + 0.25 * live.size())) * (1.0 + 0.2 * int(l.get("equip", 0))) / float(p.days)
		var before := float(l.progress)
		var was := int(l.stage)
		l.progress = minf(1.0, float(l.progress) + speed)
		if float(l.progress) >= 0.999:
			l.progress = 1.0
		l.supplies = maxf(0.0, sup - (float(l.progress) - before) / SUPPLY_RUNS)
		if float(l.supplies) > 0.0 and float(l.supplies) < 0.25:
			out.append("%s: supplies running low (%d%%)." % [p.name, roundi(float(l.supplies) * 100.0)])
		var n: int = p.stages.size() - 1
		l.stage = n if float(l.progress) >= 1.0 else mini(n - 1, int(float(l.progress) * n))
		l.care = maxf(0.0, float(l.care) - 0.1)
		b.heat = float(b.heat) + float(p.heat)
		if int(l.stage) != was:
			out.append("%s: %s." % [p.name, p.stages[int(l.stage)]])
		elif not live.is_empty():
			out.append(p.lines[game.day % p.lines.size()] % game._short(live[0]))
	return "\n".join(out)


## Quality 1-5 from worker skill and care. Low quality can be a bad batch.
static func harvest(b: Dictionary, game: Node, i: int, rng: RandomNumberGenerator) -> String:
	var l: Dictionary = lines(b)[i]
	var p: Dictionary = PRODUCTS[l.product]
	if float(l.progress) < 1.0:
		return "Not ready. %s, %d%% done." % [p.stages[int(l.stage)], roundi(float(l.progress) * 100.0)]
	var yield_n: int = roundi(float(p.yield) * (1.0 + 0.15 * int(l.get("equip", 0))))
	if Business.stock(b) + yield_n > Business.capacity(b):
		return "No room for %d boxes. Sell some first." % yield_n
	var q := clampi(roundi(_skill(game, l) / 2.0 + float(l.care) * 2.0), 1, 5)
	var bad: bool = rng.randf() < [0.0, 0.35, 0.15, 0.05, 0.02, 0.0][q]
	l.progress = 0.0
	l.stage = 0
	# smuggling: low heat, but customs can take the whole load
	if rng.randf() < float(p.get("seize", 0.0)) * (1.0 - q * 0.1):
		return "Customs got the boat. The whole load is gone. The line starts again."
	var good: String = p.good
	if p.has("alt_good") and rng.randf() < 0.5:
		good = p.alt_good
	b.lots.append({"good": good, "qty": yield_n, "quality": q, "bad": bad, "sup": "own"})
	l.quality = q
	if l.product == "guns":
		var got := 0
		for _k in range(2):
			if Inventory.add(game, "pistol") != "":
				got += 1
		if got > 0:
			game.remember("The workshop turned out %d pistols for your own use." % got)
	game.remember("First harvest from the %s: %d boxes, quality %d of 5." % [p.name.to_lower(), yield_n, q])
	return "Harvested %d boxes. Quality %d of 5. The line starts again." % [yield_n, q]


# ---------- GTA-style loop: supplies, resupply options, equipment ----------

static func supply_cost(l: Dictionary) -> int:
	var tank: float = float(PRODUCTS[l.product].get("tank", float(PRODUCTS[l.product].cost) * SUPPLY_FRAC))
	return roundi(tank * (1.0 - float(l.get("supplies", 1.0))))


static func equip_cost(l: Dictionary) -> int:
	return roundi(float(PRODUCTS[l.product].cost) * EQUIP_FRAC * (int(l.get("equip", 0)) + 1))


## Three ways to restock, like GTA's buy / steal: BUY (cash, safe), CREDIT (Marco, 30% more next week), STEAL (send a man).
static func resupply(b: Dictionary, game: Node, i: int, how: String, id: String, rng: RandomNumberGenerator) -> String:
	var l: Dictionary = lines(b)[i]
	var p: Dictionary = PRODUCTS[l.product]
	if float(l.get("supplies", 1.0)) > 0.85:
		return "The %s is stocked up already." % p.name.to_lower()
	var cost := supply_cost(l)
	match how:
		"buy":
			if game.money < cost:
				return "Supplies for the %s cost $%s." % [p.name.to_lower(), Retro.fmt(int(cost))]
			game._cash(-cost, "Supplies: " + p.name)
			Audio.play_sfx("supplies_in")
			b.resupplied = true
			l.supplies = 1.0
			return "A delivery pulls up. Boxes of supplies carried in. The %s is full again. ($%s)" % [p.name.to_lower(), Retro.fmt(int(cost))]
		"credit":
			if b.get("cut_off", false):
				return "Old Marco doesn't front you anymore."
			b.owed_marco = int(b.get("owed_marco", 0)) + roundi(cost * BizOptions.CREDIT_MARKUP)
			l.supplies = 1.0
			b.resupplied = true
			return "Marco fronts the supplies. You owe him $%s by the end of the week." % Retro.fmt(int(roundi(cost * BizOptions.CREDIT_MARKUP)))
		"steal":
			var why := BizOptions._crew_ok(game, id)
			if why != "":
				return why
			var nm: String = game._short(id)
			var res := BizOptions._send(game, id, int(STEAL_DANGER[l.product]), rng, ["theft"])
			match res:
				"success":
					l.supplies = 1.0
					b.resupplied = true
					b.heat = float(b.heat) + 2.0
					return "%s backs a stolen truck up to the door. Supplies for free. The %s is full." % [nm, p.name.to_lower()]
				"partial":
					l.supplies = minf(1.0, float(l.get("supplies", 0.0)) + 0.5)
					return "%s got half the load and a limp. The %s is half stocked." % [nm, p.name.to_lower()]
				"fail":
					b.heat = float(b.heat) + BizOptions.STEAL_HEAT
					return "%s was spotted and ran. No supplies, and the cops are asking questions. (heat +%d)" % [nm, int(BizOptions.STEAL_HEAT)]
				_:
					b.heat = float(b.heat) + BizOptions.STEAL_HEAT
					return "%s didn't come back from the supply run." % nm
	return ""


static func equip(b: Dictionary, game: Node, i: int) -> String:
	var l: Dictionary = lines(b)[i]
	var lvl: int = int(l.get("equip", 0))
	if lvl >= MAX_EQUIP:
		return "That line already has the best gear money can buy."
	var cost := equip_cost(l)
	if game.money < cost:
		return "%s costs $%s." % [EQUIP_NAMES[lvl + 1], Retro.fmt(int(cost))]
	game._cash(-cost, "%s for the %s" % [EQUIP_NAMES[lvl + 1], PRODUCTS[l.product].name.to_lower()])
	l.equip = lvl + 1
	return "%s installed. The line runs %d%% faster and yields %d%% more." % [EQUIP_NAMES[lvl + 1], 20 * (lvl + 1), 15 * (lvl + 1)]


static func staff_cost(l: Dictionary) -> int:
	return roundi(float(PRODUCTS[l.product].cost) * STATION_FRAC * (int(l.get("staff", 0)) + 1))


## Staff upgrade: one more work station, so one more person on the line (workers speed it up).
static func add_station(b: Dictionary, game: Node, i: int) -> String:
	var l: Dictionary = lines(b)[i]
	if int(l.get("staff", 0)) >= 2:
		return "There's no room for another work station."
	var cost := staff_cost(l)
	if game.money < cost:
		return "Another work station costs $%s." % Retro.fmt(int(cost))
	game._cash(-cost, "Work station: " + PRODUCTS[l.product].name)
	l.staff = int(l.get("staff", 0)) + 1
	return "A new work station goes in. Room for %d on the line." % (MAX_WORKERS + int(l.staff))
