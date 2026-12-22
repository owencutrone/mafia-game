class_name HeatCase
extends RefCounted
## Part 2: hideout upgrades and the police detective's case against you.
## State in Game.facts.biz: biz.hideout_up = [upgrade ids] (biz.hideout is the cutaway dict, see hideout.gd), biz.case = {...}. JSON-safe.
## Heat from selling and production lines, plus chip washing at the casino, builds
## points on Detective Anne Brennan's case. Stages: nosing around, wiretap, raid warning, raid.
## Responses (Owen's rule, several ways): pay her off, move the stock, frame a rival, lay low.

const DETECTIVE_OLD := "Detective Anne Brennan"
static func detective() -> String:
	return Perro.t(DETECTIVE_OLD)
## Upgrades for your hideout. Bigger rooms are the moves in Business.STORAGE.
const UPGRADES := {
	"security": {"name": "Locks and a camera", "cost": 4000, "tip": "Rival crews hitting your stash fail half the time."},
	"compartments": {"name": "Hidden compartments", "cost": 9000, "tip": "20 boxes the cops never find in a raid."},
	"lookout": {"name": "A kid on the corner as lookout", "cost": 2500, "weekly": 300, "tip": "Tells you when the detective moves closer. The case builds 25% slower."},
	"safe": {"name": "A floor safe", "cost": 7000, "tip": "A raid can't touch your cash."},
}
const STAGES := [[0, "Quiet"], [20, "Nosing around"], [45, "Wiretap"], [70, "Raid warning"], [100, "Raid"]]
const PAYOFF := [0, 250, 500, 900]
const CASE_HEAT_DIV := 18.0     # case points per day = heat / this (+ per line): heat 55 and 3 lines is about 4 a day
const CASE_PER_LINE := 0.4
const RAID_CASH_SHARE := 0.25   # of your cash, without a safe
const RAID_CASH_MAX := 25000
const COMPARTMENT_BOXES := 20


## Old saves kept the upgrade list under biz.hideout, which Hideout (cutaway) also uses as a dict.
static func _migrate(b: Dictionary) -> void:
	if b.get("hideout") is Array:
		b.hideout_up = b.hideout
		b.erase("hideout")

static func has(b: Dictionary, id: String) -> bool:
	_migrate(b)
	return id in b.get("hideout_up", [])

static func buy(b: Dictionary, game: Node, id: String) -> String:
	if has(b, id):
		return "You already have that."
	var u: Dictionary = UPGRADES[id]
	if game.money < int(u.cost):
		return "%s costs $%s." % [u.name, Retro.fmt(int(u.cost))]
	game._cash(-int(u.cost), "Hideout: " + u.name)
	_migrate(b)
	if not b.has("hideout_up"):
		b.hideout_up = []
	b.hideout_up.append(id)
	return "Done: %s. %s" % [u.name, u.tip]

static func case(b: Dictionary) -> Dictionary:
	if not b.has("case"):
		b.case = {"points": 0.0, "low_until": -1, "warned": 0, "raids": 0}
	return b.case

static func stage(b: Dictionary) -> int:
	var p := float(case(b).points)
	var s := 0
	for i in STAGES.size():
		if p >= float(STAGES[i][0]):
			s = i
	return s

static func stage_name(b: Dictionary) -> String:
	return STAGES[stage(b)][1]

static func add(b: Dictionary, amount: float) -> void:
	var c := case(b)
	c.points = clampf(float(c.points) + amount, 0.0, 120.0)


# ---------- daily ----------

## Called from BizOptions.end_day. Returns a line for the morning, or "".
static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	if PerroBiz.quiet(b): # Santo Perro story days: no case, no raid (it wakes at the Truce mission)
		return ""
	var c := case(b)
	var gain := float(b.heat) / CASE_HEAT_DIV + float(b.get("lines", []).size()) * CASE_PER_LINE
	if has(b, "lookout"):
		gain *= 0.75
	if int(c.low_until) >= game.day:
		gain = -4.0   # laying low: the case goes cold
	gain *= Surveillance.case_mult(game) # the detective's van outside your apartment
	add(b, gain - 0.5)
	var s := stage(b)
	var out := ""
	if s >= 4:
		out = raid(b, game)
	elif s > int(c.warned):
		c.warned = s
		if has(b, "lookout") or s >= 3:
			out = {1: "The lookout says a woman in a raincoat is asking about you. %s." % detective(),
				2: "There's a van with no windows across the street. Don't talk business on the phone.",
				3: "RAID WARNING: %s has a warrant on the way. Days, not weeks." % detective()}[s]
	elif s < int(c.warned):
		c.warned = s
	if has(b, "lookout") and int(b.week_day) == 0:
		game._cash(-int(UPGRADES.lookout.weekly), "Lookout's pay")
	return out

## The raid: stock not in hidden compartments is seized, and a quarter of your cash (max $25000) unless you have a safe.
static func raid(b: Dictionary, game: Node) -> String:
	var c := case(b)
	var keep := COMPARTMENT_BOXES if has(b, "compartments") else 0
	if Business.storage(b).hidden:
		keep = 9999
	var kept := []
	for l in b.lots:
		var k := mini(keep, int(l.qty))
		if k > 0:
			var l2: Dictionary = l.duplicate()
			l2.qty = k
			kept.append(l2)
			keep -= k
	var seized: int = Business.stock(b) - kept.reduce(func(a, l): return a + int(l.qty), 0)
	b.lots = kept
	var took := 0
	if not has(b, "safe"):
		took = mini(RAID_CASH_MAX, roundi(game.money * RAID_CASH_SHARE))
		if took > 0:
			game._cash(-took, "Seized in the raid")
	b.heat = 10.0
	c.points = 30.0
	c.warned = 1
	c.raids = int(c.raids) + 1
	game.remember("%s raided the hideout." % detective())
	return "RAID. %s and a dozen cops kick in the door. They seize %d boxes%s.%s" % [detective(), seized,
		" and $%d in cash" % took if took > 0 else "", " The hidden compartments held." if has(b, "compartments") else ""]


# ---------- responses ----------

## Pay her off: price grows with the stage. From the wiretap on, she might not take it.
static func pay_off(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := mini(stage(b), 3)
	if s == 0:
		return "There's no case to make go away."
	var cost: int = PAYOFF[s]
	if game.money < cost:
		return "%s's price is $%s." % [detective(), Retro.fmt(int(cost))]
	game._cash(-cost, "Envelope for " + detective())
	if s >= 2 and rng.randf() < 0.2:
		add(b, 10.0)
		return "She takes the envelope... and logs it as evidence. The case just got worse."
	add(b, -25.0)
	return "She counts it, says nothing, and the file gets thinner."

## Move the stock out before they come: half the case's evidence walks away.
## Uses a crew man (BizOptions.move_before_raid risk) if you have one, else you do it yourself slowly.
static func move_stock(b: Dictionary, game: Node, id: String, rng: RandomNumberGenerator) -> String:
	var msg := ""
	if id != "":
		msg = BizOptions.move_before_raid(b, game, id, rng)
	else:
		for s in BizOptions.STASHES:
			for l in b.lots.duplicate():
				BizOptions.stash(b, l.good, int(l.qty), s)
		msg = "You move what you can yourself, one trip at a time."
	add(b, -15.0)
	return msg

## Frame a rival gang: plant goods and an anonymous tip. Big drop if it works, worse if it doesn't.
static func frame(b: Dictionary, game: Node, gang: String, id: String, rng: RandomNumberGenerator) -> String:
	if game.crew == null or not game.crew.is_available(id, game.day):
		return "You need a man free to plant the goods."
	if Business.stock(b) < 3:
		return "You need 3 boxes to plant."
	BizOptions._take(b, b.lots[0].good, 3)
	var res := BizOptions._send(game, id, 5, rng, ["theft"])
	var gname: String = game.FACTIONS[gang].name if game.FACTIONS.has(gang) else gang
	if res == "success" or res == "partial":
		add(b, -40.0)
		Turf._change(b, gang, -30)
		return "%s plants the boxes in a %s warehouse and makes a call. %s goes after them instead. They'll suspect you." % [game._short(id), gname.trim_prefix("The "), detective()]
	add(b, 15.0)
	return "%s got seen planting the boxes. Now %s has a witness." % [game._short(id), detective()]

## Lay low for 3 days: the case cools 4 points a day instead of growing.
static func lay_low(b: Dictionary, game: Node) -> String:
	if laying_low(b, game):
		return "You're already keeping your head down."
	case(b).low_until = game.day + 3
	return "You keep your head down for three days: no street sales, no runners, no contracts. The case goes cold."

static func laying_low(b: Dictionary, game: Node) -> bool:
	return int(case(b).get("low_until", -1)) >= game.day
