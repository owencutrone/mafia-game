class_name RivalDealers
extends RefCounted
## Business Empire: rival dealers fight you for customers, district by district (Business.MARKETS).
## State: biz.rd = {"d": {district: {gang, share 0-60, war, ward}}, "log": []} (JSON-safe).
## share = % of the district's customers the rival's dealers have taken. It cuts your price there
## (Business.price and the core wholesale routes both use mult()). Rivals move in where their gang holds
## the turf, grow weekly, and fade where you hold it. Answers: undercut (price war), buy out, muscle, or a
## deal with the gang (Turf truce/partnership: their dealers keep off your corners). Nothing here pays cash.

const MAX_SHARE := 60
const MAX_CUT := 0.30          # most a rival can cut your price in a district
const WAR_CUT := 0.10          # your own price while you undercut
const WAR_DAYS := 14
const WARD_DAYS := 28          # a bought-out district stays clear this long
const GROW := 6                # weekly share growth of an unchecked rival
const WAR_FADE := 12           # weekly share lost in a price war
const START_DAY := 14          # nobody bothers a trailer in its first fortnight
const BUYOUT_PER_SHARE := 120  # dollars per point of share, times the empire scale
const MUSCLE_DANGER := 4
const MUSCLE_FEEL := -10


static func st(b: Dictionary) -> Dictionary:
	if not b.has("rd"):
		b["rd"] = {"d": {}, "log": []}
	return b["rd"]


static func cell(b: Dictionary, d: String) -> Dictionary:
	var m: Dictionary = st(b)["d"]
	if not m.has(d):
		m[d] = {"gang": "", "share": 0, "war": 0, "ward": 0}
	return m[d]


static func active(b: Dictionary) -> bool:
	return Game.is_perro() and not PerroBiz.calm(b) and int(b.get("day", 0)) >= START_DAY and int(b.get("sold_total", 0)) > 0


static func share(b: Dictionary, d: String) -> int:
	return int(cell(b, d)["share"])


## Your sale price multiplier in district d (1.0 = no rival).
static func mult(b: Dictionary, d: String) -> float:
	var c: Dictionary = cell(b, d)
	var cut: float = MAX_CUT * float(clampi(int(c["share"]), 0, MAX_SHARE)) / float(MAX_SHARE)
	if int(c["war"]) > int(b.get("day", 0)):
		cut = maxf(0.0, cut - 0.08) + WAR_CUT
	return 1.0 - cut


static func at_war(b: Dictionary, d: String) -> bool:
	return int(cell(b, d)["war"]) > int(b.get("day", 0))


## Extra raid weight on a depot's district (rival dealers want your depot out of the way).
static func pressure(b: Dictionary, d: String) -> float:
	return float(share(b, d)) / float(MAX_SHARE)


## Money scale of buying a rival off: grows with how big your empire is.
static func scale(b: Dictionary) -> float:
	return 1.0 + 1.5 * float(Warehouses.count(b))


static func buyout_cost(b: Dictionary, d: String) -> int:
	return roundi(float(share(b, d)) * BUYOUT_PER_SHARE * scale(b))


static func war_cost(b: Dictionary) -> int:
	return roundi(600.0 * scale(b))


static func _gname(game: Node, g: String) -> String:
	return str(game.FACTIONS[g]["name"]) if game.FACTIONS.has(g) else g


static func _log(b: Dictionary, game: Node, t: String) -> void:
	var l: Array = st(b)["log"]
	l.append({"day": game.day, "text": t})
	if l.size() > 12:
		l.pop_front()


## Weekly rival moves. Returns news lines.
static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	if not active(b):
		return out
	var day: int = game.day
	for d: String in Business.MARKETS:
		var c: Dictionary = cell(b, d)
		var owner: String = Turf.owner(b, d) if Turf.state(b)["districts"].has(d) else ""
		var gang: String = str(c["gang"])
		if gang == "" and owner != "" and owner != "you" and day >= int(c["ward"]):
			gang = owner
			c["gang"] = gang
			c["share"] = 6
			out.append("%s dealers set up shop in %s and start undercutting the street." % [_gname(game, gang), Business.mname(d)])
		if gang == "":
			continue
		var held: bool = Turf.has_deal(b, game, gang, "truce") or Turf.has_deal(b, game, gang, "partnership")
		var s: int = int(c["share"])
		if held or day < int(c["ward"]):
			s -= 8
		elif at_war(b, d):
			s -= WAR_FADE
		elif owner == "you":
			s -= 10
		elif owner == gang:
			s += GROW + (3 if Turf.feeling(b, gang) <= -40 else 0)
		else:
			s -= 3
		s = clampi(s, 0, MAX_SHARE)
		c["share"] = s
		if s == 0:
			c["gang"] = ""
			if gang != "":
				out.append("%s dealers gave up on %s." % [_gname(game, gang), Business.mname(d)])
		elif s >= 40 and rng.randf() < 0.5:
			out.append("%s dealers hold %d%% of the customers in %s. Your price there is down %d%%." % [_gname(game, gang), s, Business.mname(d), roundi((1.0 - mult(b, d)) * 100.0)])
	for l in out:
		_log(b, game, l)
	return out


## Answers: "war" (undercut), "buyout", "muscle". Returns a message.
static func answer(b: Dictionary, game: Node, d: String, kind: String, rng: RandomNumberGenerator, crew_ids: Array = []) -> String:
	var c: Dictionary = cell(b, d)
	var gang: String = str(c["gang"])
	if gang == "":
		return "No rival dealers in %s." % Business.mname(d)
	var gn: String = _gname(game, gang)
	match kind:
		"war":
			if at_war(b, d):
				return "You are already in a price war there."
			var cost: int = war_cost(b)
			if game.money < cost:
				return "A price war costs $%s in giveaways." % Retro.fmt(cost)
			game._cash(-cost, "Price war in " + Business.mname(d))
			c["war"] = game.day + WAR_DAYS
			_log(b, game, "Price war with %s in %s." % [gn, Business.mname(d)])
			return "You undercut %s in %s for two weeks. Your price drops %d%%, theirs drops more." % [gn, Business.mname(d), roundi(WAR_CUT * 100.0)]
		"buyout":
			var cost2: int = buyout_cost(b, d)
			if game.money < cost2:
				return "Buying %s out of %s costs $%s." % [gn, Business.mname(d), Retro.fmt(cost2)]
			game._cash(-cost2, "Bought off %s dealers" % gn)
			c["share"] = 0
			c["gang"] = ""
			c["ward"] = game.day + WARD_DAYS
			Turf._change(b, gang, 5)
			_log(b, game, "Bought %s out of %s." % [gn, Business.mname(d)])
			return "You pay $%s and %s's dealers leave %s for a month. They respect the money." % [Retro.fmt(cost2), gn, Business.mname(d)]
		"muscle":
			if Turf.has_deal(b, game, gang, "truce") or Turf.has_deal(b, game, gang, "partnership"):
				return "You have a deal with them. Muscle would break it."
			var ids: Array = crew_ids.filter(func(i): return game.crew != null and game.crew.is_available(i, game.day))
			if ids.is_empty() and game.crew != null:
				ids = game.crew.alive_ids().filter(func(i): return game.crew.is_available(i, game.day)).slice(0, 2)
			if ids.is_empty():
				return "Nobody free to send."
			PerroBiz.attacked(b, gang)
			var out: Dictionary = Turf._send(game, ids, MUSCLE_DANGER + int(c["share"]) / 20, rng, ["fight"])
			var res: String = Turf._best(out)
			Turf._change(b, gang, MUSCLE_FEEL)
			b["heat"] = float(b["heat"]) + 4.0
			if res == "success" or res == "partial":
				c["share"] = maxi(0, int(c["share"]) - (30 if res == "success" else 15))
				if int(c["share"]) == 0:
					c["gang"] = ""
				_log(b, game, "Your crew leaned on %s's dealers in %s." % [gn, Business.mname(d)])
				return "Your crew leans on %s's dealers in %s. Their share falls to %d%%. Heat +4, and they will not forget." % [gn, Business.mname(d), int(c["share"])]
			return "The visit to %s's dealers went wrong.%s Heat +4." % [gn, " Someone didn't come back." if res == "death" else ""]
	return ""


## Lines for the Warehouses tab.
static func summary(b: Dictionary, game: Node) -> Array:
	var out: Array = []
	for d: String in Business.MARKETS:
		var c: Dictionary = cell(b, d)
		if str(c["gang"]) != "":
			out.append("%s: %s dealers hold %d%%, your price %d%% of normal%s." % [Business.mname(d), _gname(game, str(c["gang"])), int(c["share"]), roundi(mult(b, d) * 100.0), ", price war on" if at_war(b, d) else ""])
	return out
