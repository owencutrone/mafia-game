class_name Sabotage
extends RefCounted
## Rival sabotage and the creative extras. Each rival has strength (0-100) and a grudge against you
## (biz.fx.strength / biz.fx.grudge). Hurt a rival enough and you can buy out their front.
## Get traced and they hit your fronts back. Guards and insurance are the mitigations.

const RIVALS := ["hernandez", "kim", "pastel", "dixon"]
const ACTIONS := {
	"tip": {"name": "Tip off the health inspector", "cost": 1000, "danger": 0, "str": 8, "trace": 0.08, "blurb": "Cheap. A rival restaurant gets shut for rats."},
	"press": {"name": "Leak their dirt to the newspaper", "cost": 2000, "danger": 0, "str": 6, "trace": 0.12, "blurb": "A reporter owes you. The rival is embarrassed."},
	"supply": {"name": "Buy up their supplier", "cost": 7000, "danger": 0, "str": 12, "trace": 0.18, "blurb": "Their goods dry up. Expensive but clean."},
	"poach": {"name": "Poach their best dealer", "cost": 4000, "danger": 3, "str": 10, "trace": 0.2, "gain": 2000, "blurb": "Your man makes him an offer. Brings you cash from his book."},
	"raid": {"name": "Hijack their shipment", "cost": 0, "danger": 5, "str": 12, "trace": 0.3, "gain": 6000, "blurb": "Take a truck. Big cash if it works."},
	"arson": {"name": "Torch their warehouse", "cost": 0, "danger": 6, "str": 22, "trace": 0.35, "heat": 6, "blurb": "Biggest blow. Loud. Dangerous."},
}
const STRENGTH_START := 60.0
const BUYOUT_AT := 25.0


static func rivals(game: Node) -> Array:
	return RIVALS.filter(func(g): return game.FACTIONS.has(g) and g != game.gang)


static func strength(b: Dictionary, g: String) -> float:
	return float(Fronts.st(b).strength.get(g, STRENGTH_START))


static func grudge(b: Dictionary, g: String) -> float:
	return float(Fronts.st(b).grudge.get(g, 0.0))


static func strength_word(v: float) -> String:
	return "Crumbling" if v < BUYOUT_AT else ("Weak" if v < 45 else ("Strong" if v < 75 else "Dominant"))


static func risk_word(game: Node, k: String, id: String) -> String:
	var d: int = int(ACTIONS[k].danger)
	if d == 0 or game.crew == null or id == "":
		return "Low"
	return Crew.risk_word(game.crew.death_chance(id, d, game.day, []))


static func act(b: Dictionary, game: Node, g: String, k: String, man: String, rng: RandomNumberGenerator) -> String:
	var s := Fronts.st(b)
	var a: Dictionary = ACTIONS[k]
	var gname: String = game.FACTIONS[g].name.trim_prefix("The ")
	if int(s.cd.get("sab_" + g + k, -1)) >= 0:
		return "You just did that. Give it a few days."
	if game.money < int(a.cost):
		return "That costs $%s." % Retro.fmt(int(a.cost))
	if int(a.danger) > 0 and (game.crew == null or man == ""):
		return "You need a free man for that."
	if int(a.cost) > 0:
		game._cash(-int(a.cost), "Sabotage: " + a.name)
	var res := "success"
	var nm := ""
	if int(a.danger) > 0:
		nm = game._short(man)
		res = BizOptions._send(game, man, int(a.danger), rng, ["violence"])
	s.cd["sab_" + g + k] = 3
	if res == "death":
		return "%s didn't come back. %s's boys found him first." % [nm, gname]
	if res == "fail":
		s.grudge[g] = minf(100.0, grudge(b, g) + 25.0)
		b.heat = float(b.heat) + 5.0
		return "%s was seen. %s knows it was you. They'll want to talk about it." % [nm, gname]
	var q := 1.0 if res == "success" else 0.5
	s.strength[g] = maxf(0.0, strength(b, g) - float(a.str) * q)
	var msg := "%s: %s. %s is now %s." % [a.name, "it works" if res == "success" else "half works", gname, strength_word(strength(b, g)).to_lower()]
	if a.has("gain"):
		var gain := roundi(int(a.gain) * q * rng.randf_range(0.8, 1.3))
		game._cash(gain, "Taken from " + gname)
		s.dirty = int(s.dirty) + gain
		msg += " You take $%s." % Retro.fmt(int(gain))
	if a.has("heat"):
		b.heat = float(b.heat) + float(a.heat)
	if rng.randf() < float(a.trace):
		s.grudge[g] = minf(100.0, grudge(b, g) + 25.0)
		Turf._change(b, g, -12)
		msg += " But somebody saw a face. %s suspects you." % gname
	return msg


static func buyout(b: Dictionary, game: Node, g: String, rng: RandomNumberGenerator) -> String:
	var s := Fronts.st(b)
	if strength(b, g) > BUYOUT_AT:
		return "They're too strong to sell."
	var free: Array = Fronts.FRONTS.keys().filter(func(id): return not s.fronts.has(id))
	if free.is_empty() or s.fronts.size() >= 5:
		return "You have no room for another front."
	var id: String = free[rng.randi() % free.size()]
	var cost := roundi(int(Fronts.FRONTS[id].price) * 0.5)
	if game.money < cost:
		return "Their %s is going for $%s, half price." % [Fronts.FRONTS[id].name.to_lower(), Retro.fmt(int(cost))]
	game._cash(-cost, "Bought out a rival's " + Fronts.FRONTS[id].name)
	var gname: String = game.FACTIONS[g].name.trim_prefix("The ")
	s.fronts[id] = {"lvl": 1, "name": Fronts.FRONTS[id].names[0], "shut": -1, "bld": false, "guard": false, "bought": game.day, "kind": id}
	s.strength[g] = minf(100.0, strength(b, g) + 15.0)
	s.grudge[g] = minf(100.0, grudge(b, g) + 15.0)
	game.remember("Bought out %s's %s at half price." % [gname, Fronts.FRONTS[id].name.to_lower()])
	return "%s's broke %s goes to you for $%s. You hang a new sign. Their old regulars still call it by the old name." % [gname, Fronts.FRONTS[id].name.to_lower(), Retro.fmt(int(cost))]


## Rivals recover, grudges cool, and angry rivals hit your fronts.
static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := Fronts.st(b)
	var out: Array = []
	for g in rivals(game):
		s.strength[g] = minf(100.0, strength(b, g) + 1.5)
		var gr := grudge(b, g)
		s.grudge[g] = maxf(0.0, gr - 1.0)
		if gr >= 30.0 and strength(b, g) >= 30.0 and not s.fronts.is_empty() and rng.randf() < minf(0.17, gr / 600.0):
			out.append(_hit(b, game, g, rng))
	return "\n".join(out.filter(func(t): return t != ""))


static func _hit(b: Dictionary, game: Node, g: String, rng: RandomNumberGenerator) -> String:
	var s := Fronts.st(b)
	var ids: Array = s.fronts.keys()
	var id: String = ids[rng.randi() % ids.size()]
	var f: Dictionary = s.fronts[id]
	var gname: String = game.FACTIONS[g].name.trim_prefix("The ")
	if f.guard and rng.randf() < 0.7:
		return "ATTACK: %s's men came for %s at night. Your guards chased them off with a baseball bat and some dignity." % [gname, f.name]
	var cost := 10000
	if s.insured:
		cost = 3000
	game._cash(-mini(cost, game.money), "Damage to " + f.name)
	f.shut = game.day + 4
	s.grudge[g] = maxf(0.0, grudge(b, g) - 15.0)
	game.press("turf", "Arson at a Neighborhood Business")
	return "ATTACK: %s firebombed %s. It's shut for 4 days. Repairs $%s%s. A guard or insurance (Fronts & Law) would have helped." % [gname, f.name, Retro.fmt(int(cost)), " (insurance paid most)" if s.insured else ""]


# ---------- extras ----------

static func party(b: Dictionary, game: Node, fid: String) -> String:
	var s := Fronts.st(b)
	if int(s.cd.get("party", -1)) >= 0:
		return "You threw one recently. Nobody wants two parties in a week."
	if game.money < 6000:
		return "The band, the cake and the cousins cost $6000."
	game._cash(-6000, "Party at " + s.fronts[fid].name)
	s.cd["party"] = 7
	s.scr = maxf(0.0, float(s.scr) - 8.0)
	game.respect += 2
	for d in Business.MARKETS:
		b.rep[d] = minf(100.0, float(b.rep[d]) + 4.0)
	var line: String = ["Uncle Frankie dances on a table. Nobody stops him.", "Somebody's cousin proposes. She says yes. Then no. Then yes.",
		"The cake is shaped like a car. It's a very good car.", "The band plays the same song four times. Nobody notices."][rng_pick(4)]
	return "Grand party at %s. %s Respect +2, scrutiny down, the neighborhood loves you." % [s.fronts[fid].name, line]


static func rng_pick(n: int) -> int:
	return randi() % n


## Burn your own front for the insurance. Funny, dangerous, and illegal.
static func torch(b: Dictionary, game: Node, fid: String, rng: RandomNumberGenerator) -> String:
	var s := Fronts.st(b)
	if not s.insured:
		return "No insurance, no fraud. Turn the insurance on first."
	var f: Dictionary = s.fronts[fid]
	var pay := roundi(int(Fronts.FRONTS[fid].price) * 0.9)
	var nm: String = f.name
	s.fronts.erase(fid)
	b.heat = float(b.heat) + 8.0
	if rng.randf() < 0.35:
		game._cash(pay / 3, "Insurance (reduced)")
		Legal.open_case(b, game, "insurance fraud and arson", 3)
		return "The adjuster smelled gasoline. %s is ash, the insurer pays a third, and you're charged." % nm
	game._cash(pay, "Insurance payout: " + nm)
	game.press("raid", "Fire Destroys Local Business")
	return "%s burns down on a quiet night. The insurance pays $%s. The fire marshal wears a sad face and a new watch." % [nm, Retro.fmt(int(pay))]
