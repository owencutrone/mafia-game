class_name Sites
extends RefCounted
## Part 2: more than one property, GTA-style. Each extra site adds boxes of room, floor space for
## production lines, weekly rent, and one more door the cops can kick in. Owned ids live in biz.sites.
## Also: lay-low actions that clear heat, and raid defense (guards at the door).

const SITES := {
	"cellar": {"name": "Cellar under the bakery", "district": "H", "cap": 20, "floor": 1, "rent": 400, "price": 20000},
	"garage": {"name": "Body shop back room", "district": "X", "cap": 40, "floor": 1, "rent": 800, "price": 50000},
	"farm": {"name": "Farmhouse in Cedar Flats", "district": "B", "cap": 60, "floor": 2, "rent": 1100, "price": 90000},
	"penthouse": {"name": "Penthouse stash downtown", "district": "D", "cap": 30, "floor": 1, "rent": 2000, "price": 140000},
}
const LAYLOW := {
	"bribe": {"name": "Slip a detective an envelope", "cost": 4000, "heat": 15, "danger": 0, "blurb": "Safe. Expensive."},
	"clean": {"name": "Scrub the place and dump the evidence", "cost": 0, "heat": 10, "danger": 2, "blurb": "Free. A man does the dirty work."},
	"rumor": {"name": "Feed the cops a rival's name", "cost": 0, "heat": 20, "danger": 5, "blurb": "Biggest drop. Can backfire if the tip is traced to you."},
}
const GUARD_COST := 3500


static func owned(b: Dictionary) -> Array:
	return b.get("sites", [])


static func extra_cap(b: Dictionary) -> int:
	var n := 0
	for id in owned(b):
		n += int(SITES[id].cap)
	return n


static func extra_floor(b: Dictionary) -> int:
	var n := 0
	for id in owned(b):
		n += int(SITES[id].floor)
	return n


static func rent_total(b: Dictionary) -> int:
	var n := 0
	for id in owned(b):
		n += int(SITES[id].rent)
	return n


static func rent_lines(b: Dictionary) -> Array:
	return owned(b).map(func(id): return ["Rent: " + SITES[id].name, int(SITES[id].rent)])


static func buy(b: Dictionary, game: Node, id: String) -> String:
	if id in owned(b):
		return "You already own that."
	var s: Dictionary = SITES[id]
	if game.money < int(s.price):
		return "%s costs $%s." % [s.name, Retro.fmt(int(s.price))]
	game._cash(-int(s.price), "Bought: " + s.name)
	if not b.has("sites"):
		b.sites = []
	b.sites.append(id)
	return "You buy the %s in %s. Room for %d more boxes and %d more production lines. Rent $%s a week, and one more door for the cops." % [s.name.to_lower(), Business.MARKET_NAMES[s.district], int(s.cap), int(s.floor), Retro.fmt(int(s.rent))]


static func laylow_risk(game: Node, k: String, id: String) -> String:
	var d: int = int(LAYLOW[k].danger)
	if d == 0 or game.crew == null or id == "":
		return "Low"
	return Crew.risk_word(game.crew.death_chance(id, d, game.day, []))


static func laylow(b: Dictionary, game: Node, k: String, id: String, rng: RandomNumberGenerator) -> String:
	var o: Dictionary = LAYLOW[k]
	if b.get("laylow_today", false):
		return "You've already worked on that today."
	if float(b.heat) < 5.0:
		return "The heat is already low."
	if game.money < int(o.cost):
		return "That costs $%s." % Retro.fmt(int(o.cost))
	var nm := ""
	var res := "success"
	if int(o.danger) > 0:
		var why := BizOptions._crew_ok(game, id)
		if why != "":
			return why
		nm = game._short(id)
		res = BizOptions._send(game, id, int(o.danger), rng, [])
	if int(o.cost) > 0:
		game._cash(-int(o.cost), o.name)
	b.laylow_today = true
	match res:
		"death":
			return "%s didn't come back from the clean-up." % nm
		"fail":
			b.heat = float(b.heat) + 5.0
			return "%s was seen. The cops are more interested than before. (heat +5)" % nm
	if k == "rumor" and rng.randf() < 0.25:
		b.heat = float(b.heat) + 10.0
		return "The tip was traced back to you. The cops are furious. (heat +10)"
	var cut := float(o.heat) * (0.6 if res == "partial" else 1.0)
	b.heat = maxf(0.0, float(b.heat) - cut)
	return "%s Heat drops by %d." % [o.name + ".", roundi(cut)]


## Post guards for the raid. Cash, no crew risk; holds the door once.
static func hire_guards(b: Dictionary, game: Node) -> String:
	if b.get("raid_guard", false):
		return "Guards are already posted."
	if game.money < GUARD_COST:
		return "Guards cost $%s." % Retro.fmt(int(GUARD_COST))
	game._cash(-GUARD_COST, "Guards at the door")
	b.raid_guard = true
	Audio.play_sfx("gun_rack")
	return "Two big guys with baseball bats settle in by the door. They'll hold it against the next raid."


## Hold the door yourself with a man: Low-High risk, free. Success holds the door once.
static func defend(b: Dictionary, game: Node, id: String, rng: RandomNumberGenerator) -> String:
	if b.get("raid_guard", false):
		return "Somebody's already watching the door."
	var why := BizOptions._crew_ok(game, id)
	if why != "":
		return why
	var res := BizOptions._send(game, id, clampi(roundi(float(b.heat) / 10.0), 3, 8), rng, ["fighting"])
	if res == "success" or res == "partial":
		b.raid_guard = true
		Audio.play_sfx("gun_rack")
		return "%s sits up with a shotgun across his knees. The door will be held." % game._short(id)
	return "%s fell asleep on the job, or worse. The door is open." % game._short(id)
