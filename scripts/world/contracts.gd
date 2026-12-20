class_name Contracts
extends RefCounted
## Part 2: big buyer contracts, our take on GTA's sell missions (Owen: every action has options,
## risk shown only as Low/Medium/High). A buyer wants a pile of one good at a premium for a few days.
## State: Game.facts.biz.contract = {good, qty, mult, days, buyer}. Pure rules.

const BUYERS := ["a catering guy with a very big wedding", "a man from out of town who won't say his name", "a bar owner with three bars and no scruples", "a dentist with a side hustle"]
## method: crew danger (0 = no one sent), payout multiplier, heat per box, ambush chance, blurb
const METHODS := {
	"convoy": {"name": "Escort a van convoy", "danger": 3, "pay": 1.1, "heat": 0.1, "ambush": 0.1, "blurb": "Steady and safe-ish. Your man drives, you pay for gas."},
	"fast": {"name": "Hot-rod it across town", "danger": 6, "pay": 1.4, "heat": 0.4, "ambush": 0.3, "blurb": "Quick, and the buyer tips. Rivals and cops love a fast car."},
	"meet": {"name": "Buyer collects at your door", "danger": 0, "pay": 0.85, "heat": 0.25, "ambush": 0.0, "blurb": "Nobody leaves the building. Lower price, and the neighbors notice."},
}
const MIN_STOCK := 8


static func roll(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	if b.has("contract") or Business.stock(b) < MIN_STOCK or rng.randf() > 0.3:
		return ""
	var g := ""
	var best := 0
	for k in Business.GOODS:
		if Business.stock_of(b, k) > best:
			best = Business.stock_of(b, k)
			g = k
	if best < MIN_STOCK:
		return ""
	var who: String = BUYERS[rng.randi() % BUYERS.size()]
	b.contract = {"good": g, "qty": mini(best, 20), "mult": 1.5, "days": 3, "buyer": who}
	return "A CONTRACT: %s wants %d boxes of %s at 1.5x street price. You have 3 days." % [who, int(b.contract.qty), Business.GOODS[g].name]


static func tick(b: Dictionary) -> String:
	if not b.has("contract"):
		return ""
	b.contract.days = int(b.contract.days) - 1
	if int(b.contract.days) <= 0:
		b.erase("contract")
		return "The contract fell through. The buyer found someone else."
	return ""


static func base_value(c: Dictionary) -> int:
	return roundi(int(Business.GOODS[c.good].base) * float(c.mult)) * int(c.qty)


## What the panel shows before you commit.
static func risk(game: Node, method: String, id: String) -> String:
	var m: Dictionary = METHODS[method]
	if int(m.danger) == 0 or game.crew == null or id == "":
		return "Low"
	return Crew.risk_word(maxf(game.crew.death_chance(id, int(m.danger), game.day, ["driving"]), float(m.ambush) * 0.4))


static func fulfil(b: Dictionary, game: Node, method: String, id: String, rng: RandomNumberGenerator) -> String:
	if not b.has("contract"):
		return "No contract on the table."
	var c: Dictionary = b.contract
	var m: Dictionary = METHODS[method]
	if Business.stock_of(b, c.good) < int(c.qty):
		return "You need %d boxes of %s. You have %d." % [int(c.qty), Business.GOODS[c.good].name, Business.stock_of(b, c.good)]
	var nm := ""
	var res := "success"
	if int(m.danger) > 0:
		var why := BizOptions._crew_ok(game, id)
		if why != "":
			return why
		nm = game._short(id)
		res = BizOptions._send(game, id, int(m.danger), rng, ["driving"])
	BizOptions._take(b, c.good, int(c.qty))
	b.erase("contract")
	var pay := roundi(base_value(c) * float(m.pay))
	b.heat = float(b.heat) + float(Business.GOODS[c.good].heat) * float(m.heat) * int(c.qty)
	var ambushed: bool = rng.randf() < float(m.ambush) and res != "death"
	if res == "death":
		return "%s never reached the buyer. The boxes and the money are gone." % nm
	if res == "fail" or ambushed:
		game.trigger_text("raid", 0.3)
		pay = roundi(pay * 0.4)
		game._gain(pay, 0, "Contract, ambushed")
		return "AMBUSH on the way. %s got half the boxes through and dumped the rest. You collect $%d, not the full price." % [nm if nm != "" else "The buyer", pay]
	if res == "partial":
		pay = roundi(pay * 0.8)
	game._gain(pay, 2, "Contract: " + c.buyer)
	return "%s: delivered %d boxes to %s. Paid $%d.%s" % [method.capitalize(), int(c.qty), c.buyer, pay, " " + nm + " took a knock on the way." if res == "partial" else ""]
