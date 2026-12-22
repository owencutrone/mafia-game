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
const MAX_QTY := 15
const MULT := 1.25          # buyers pay this times base price (street is about 1.0, fence 0.55)
const MAX_WAITING := 2
const ROLL_CHANCE := 0.12   # chance a day brings a contract when you have the stock


static func roll(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var waiting: Array = b.get("contract_board", [])
	if Business.stock(b) < MIN_STOCK or rng.randf() > ROLL_CHANCE or (b.has("contract") and waiting.size() >= MAX_WAITING):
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
	var offer := {"good": g, "qty": mini(best, MAX_QTY), "mult": MULT, "days": 3, "buyer": who}
	if b.has("contract"):   # the board: more offers wait behind the one on the table, each with its own clock
		offer.days = 4
		waiting.append(offer)
		b.contract_board = waiting
		return "ON THE BOARD: %s wants %d boxes of %s. %d days. Finish the current contract first." % [who, int(offer.qty), Business.GOODS[g].name, int(offer.days)]
	b.contract = offer
	return "A CONTRACT: %s wants %d boxes of %s at %.2fx street price. You have 3 days." % [who, int(b.contract.qty), Business.GOODS[g].name, MULT]


static func tick(b: Dictionary) -> String:
	var msg := ""
	var waiting: Array = b.get("contract_board", [])
	for o in waiting.duplicate():
		o.days = int(o.days) - 1
		if int(o.days) <= 0:
			waiting.erase(o)
			msg = "An offer on the board expired. The buyer found someone else."
	b.contract_board = waiting
	if b.has("contract"):
		b.contract.days = int(b.contract.days) - 1
		if int(b.contract.days) <= 0:
			b.erase("contract")
			msg = "The contract fell through. The buyer found someone else."
	promote(b)
	return msg


## When the table is clear, the next offer on the board comes up (its clock keeps running).
static func promote(b: Dictionary) -> void:
	var waiting: Array = b.get("contract_board", [])
	if not b.has("contract") and not waiting.is_empty():
		b.contract = waiting.pop_front()
		b.contract_board = waiting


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
	if HeatCase.laying_low(b, game):
		return "You're lying low. The buyer will have to wait."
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
	promote(b)
	var pay := roundi(base_value(c) * float(m.pay))
	b.heat = float(b.heat) + float(Business.GOODS[c.good].heat) * float(m.heat) * int(c.qty)
	var ambushed: bool = rng.randf() < float(m.ambush) and res != "death"
	if res == "death":
		return "%s never reached the buyer. The boxes and the money are gone." % nm
	if res == "fail" or ambushed:
		game.trigger_text("raid", 0.3)
		pay = roundi(pay * 0.4)
		game._gain(pay, 0, "Contract, ambushed")
		return "AMBUSH on the way. %s got half the boxes through and dumped the rest. You collect $%s, not the full price." % [nm if nm != "" else "The buyer", Retro.fmt(int(pay))]
	if res == "partial":
		pay = roundi(pay * 0.8)
	game._gain(pay, 2, "Contract: " + c.buyer)
	return "%s: delivered %d boxes to %s. Paid $%s.%s" % [method.capitalize(), int(c.qty), c.buyer, Retro.fmt(int(pay)), " " + nm + " took a knock on the way." if res == "partial" else ""]
