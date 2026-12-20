class_name Production
extends RefCounted
## Part 2: product lines in your hideout (Owen: "I want to see the plants growing").
## State: Game.facts.biz.lines = [{id, product, stage, progress, workers, care, quality}]
##   product: key of PRODUCTS. stage: index into PRODUCTS[product].stages (last = ready).
##   progress: 0..1 through the whole run. workers: crew ids on this line (max 2).
##   care: 0..1, raised by tending, decays daily. quality: 1..5, set at harvest.
## The production-floor art reads exactly these fields (plus PRODUCTS[product].stages names).

const PRODUCTS := {
	"weed": {"name": "Weed grow", "good": "weed", "cost": 800, "min_storage": 1, "days": 6, "yield": 10, "heat": 0.6,
		"stages": ["Seedlings", "Growing", "Flowering", "Drying", "Ready to harvest"],
		"lines": ["%s waters the plants and talks to them. Says it helps.", "%s trims the leaves with nail scissors. Very focused.", "%s moves the lamps an inch to the left. Then back."]},
	"guns": {"name": "Gun workshop", "good": "guns", "cost": 2500, "min_storage": 2, "days": 4, "yield": 4, "heat": 1.5,
		"stages": ["Parts in", "Assembly", "Test fire", "Crated", "Ready to move"],
		"lines": ["%s files serial numbers off. Whistling.", "%s test-fires into a mattress. The neighbors think it's a car.", "%s packs the crates with straw like they're eggs."]},
	"cutting": {"name": "Cutting house", "good": "powder", "cost": 3000, "min_storage": 2, "days": 3, "yield": 4, "heat": 2.5,
		"stages": ["Bricks in", "Cutting", "Weighing", "Bagging", "Ready to move"],
		"lines": ["%s works in a mask and goggles, like a very nervous chef.", "%s weighs everything twice. Writes it down three times.", "%s sneezes. Everyone freezes."]},
	"pills": {"name": "Pill press", "good": "pills", "cost": 1800, "min_storage": 1, "days": 4, "yield": 8, "heat": 1.2,
		"stages": ["Powder in", "Mixing", "Pressing", "Counting", "Ready to move"],
		"lines": ["%s feeds the press. It goes ka-chunk. Every time.", "%s counts pills into jars by the hundred.", "%s stamps a little horseshoe on each one. Branding."]},
	"smuggling": {"name": "Smuggling run", "good": "cigarettes", "alt_good": "booze", "cost": 1200, "min_storage": 1, "days": 5, "yield": 15, "heat": 0.3, "seize": 0.15,
		"stages": ["Boat booked", "At sea", "Unloading", "Hiding it", "Ready"],
		"lines": ["%s waits at the pier with a flashlight and a thermos.", "%s bribes the harbor guy with a fruit basket.", "%s repaints the crates as 'MACHINE PARTS'."]},
}
const MAX_WORKERS := 2


static func lines(b: Dictionary) -> Array:
	if not b.has("lines"):
		b.lines = []
	return b.lines


static func busy(b: Dictionary) -> Array:
	var out := []
	for l in lines(b):
		out.append_array(l.workers)
	return out


static func setup(b: Dictionary, game: Node, product: String) -> String:
	var p: Dictionary = PRODUCTS[product]
	if int(b.storage) < int(p.min_storage):
		return "A %s needs a %s or bigger." % [p.name.to_lower(), Business.STORAGE[int(p.min_storage)].name.to_lower()]
	if lines(b).size() >= int(b.storage):
		return "No floor space for another line. Move somewhere bigger."
	if game.money < int(p.cost):
		return "Setting up a %s costs $%d." % [p.name.to_lower(), int(p.cost)]
	game._cash(-int(p.cost), "Set up: " + p.name)
	lines(b).append({"id": "%s_%d" % [product, game.day], "product": product, "stage": 0, "progress": 0.0, "workers": [], "care": 0.5, "quality": 0})
	return "You set up a %s. Now put somebody on it." % p.name.to_lower()


static func assign(b: Dictionary, game: Node, i: int, id: String) -> String:
	var l: Dictionary = lines(b)[i]
	if id == "" or game.crew == null or not game.crew.members.has(id) or not game.crew.members[id].alive:
		return "Nobody free to put on it. Hire someone."
	if id in busy(b):
		return "%s is already on a line." % game._short(id)
	if l.workers.size() >= MAX_WORKERS:
		return "Two people is plenty. Three is a party."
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
	var out := []
	for l in lines(b):
		var p: Dictionary = PRODUCTS[l.product]
		var live: Array = l.workers.filter(func(id): return game.crew != null and game.crew.members.has(id) and game.crew.members[id].alive)
		l.workers = live
		var speed := (0.25 if live.is_empty() else (0.75 + 0.25 * live.size())) / float(p.days)
		var was := int(l.stage)
		l.progress = minf(1.0, float(l.progress) + speed)
		if float(l.progress) >= 0.999:
			l.progress = 1.0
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
	var yield_n: int = int(p.yield)
	if Business.stock(b) + yield_n > int(Business.storage(b).cap):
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
	game.remember("First harvest from the %s: %d boxes, quality %d of 5." % [p.name.to_lower(), yield_n, q])
	return "Harvested %d boxes. Quality %d of 5. The line starts again." % [yield_n, q]
