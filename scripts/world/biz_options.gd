class_name BizOptions
extends RefCounted
## Part 2: more than one way to do every business action, each with its own
## risk and payoff (Owen: "always multiple options for every single thing").
## Works on the same Game.facts.biz dictionary as Business (business.gd) and
## uses crew risk from Crew (crew.gd). Every call returns a message string.
##
##   Get stock:   buy cheap / buy solid (Business.buy) · STEAL IT (send a man) · TAKE IT ON CREDIT
##   Sell:        street yourself (Business.sell) · SEND A RUNNER · DUMP ON A FENCE
##   Store:       trailer..warehouse (Business.upgrade) · STASH AT A FRIEND'S · CAR TRUNK
##   Pay the cop: cash (weekly bills) · PAY IN GOODS · SKIP HIM
##   Before a raid: MOVE THE STOCK · PAY OFF THE CAPTAIN · LET IT RIDE
##   The loan:    repay cash (Business.repay) · WORK IT OFF (send a man) · DODGE BENNY

## Danger 1-10 of stealing each good (hijacking a truck of powder is no joke).
const STEAL_DANGER := {"cigarettes": 3, "fakes": 4, "booze": 5, "stereos": 6, "powder": 8}
const STEAL_HEAT := 6.0
const CREDIT_MARKUP := 1.3         # fronted goods cost 30% more, due next week
const RUNNER_CUT := 0.15
const RUNNER_PER_DAY := 8
const FENCE_RATE := 0.25           # of base price, no heat, no limit, no reputation. Must stay under the cheapest buy cost (cheap supplier 0.45 x best source discount 0.57 = 0.2565), or buy-and-fence prints money
const STASHES := {
	"friend": {"name": "a friend's basement", "cap": 10, "risk": 0.05},   # free, the friend may get nervous
	"trunk": {"name": "your car trunk", "cap": 5, "risk": 0.0},           # traffic stops scale with heat
}
const CAPTAIN_PER_HEAT := 80
const BENNY_JOB_DANGER := 6

## For the panel: every action and its options, with a one-line risk/payoff.
const CHOICES := {
	"supply": [
		["buy_cheap", "Buy from Lenny", "Cheap, but batches go bad more often."],
		["buy_solid", "Buy from Old Marco", "Costs more, almost never bad."],
		["steal", "Send a man to hijack a truck", "Free goods. He might get hurt, caught or killed, and boxes get damaged."],
		["credit", "Take it on credit from Marco", "Nothing now, 30% more next week. Miss it and Marco cuts you off."],
	],
	"sell": [
		["street", "Sell it yourself", "Best price, 8 boxes a day, builds heat."],
		["runner", "Send a runner", "8 more boxes a day. He takes 15%, might get pinched, and might skim."],
		["fence", "Dump it on a fence", "Instant, any amount, no heat. About a quarter of the going price."],
	],
	"store": [
		["upgrade", "Move to a bigger place", "More room, more rent."],
		["friend", "Stash at a friend's basement", "Free, 10 boxes. A nervous friend might throw it out."],
		["trunk", "Keep it in your trunk", "Free, 5 boxes. A traffic stop with heat on you loses it."],
	],
	"bribe": [
		["cash", "Pay the sergeant cash", "Heat stays manageable."],
		["goods", "Pay him in boxes", "Saves cash. He wants a bit more in value."],
		["skip", "Skip him this week", "Saves cash. Heat jumps and a raid gets likelier."],
	],
	"raid": [
		["move", "Move the stock tonight", "Send a man to haul it to a stash. Risky if he's green."],
		["payoff", "Pay off the raid captain", "Costs a lot, heat drops, stock stays."],
		["ride", "Let it ride", "Free. Maybe they don't come. Maybe they do."],
	],
	"loan": [
		["repay", "Pay Benny back", "Costs cash, ends the interest."],
		["work", "Work it off for Benny", "Send a man on Benny's dirty job. Half the debt gone if he makes it."],
		["dodge", "Dodge Benny", "Keep the cash. Benny's guys come looking for you."],
	],
}


static func _crew_ok(game: Node, id: String) -> String:
	if game.crew == null or not game.crew.members.has(id):
		return "You don't have anyone by that name to send."
	if not game.crew.is_available(id, game.day):
		return "%s can't go right now." % game._short(id)
	return ""

## Send one man; mirrors crew deaths into Game.people so chatter and the story see it.
static func _send(game: Node, id: String, danger: int, rng: RandomNumberGenerator, tags: Array) -> String:
	var out: Dictionary = game.crew.send([id], danger, rng, game.day, false, tags)
	var res: String = out.results[0].result if not out.results.is_empty() else "fail"
	if res == "death" and game.people.has(id):
		game.people[id].alive = false
		game.remember("%s died on a job for the business." % game._short(id))
	return res


# ---------- getting stock ----------

## Hijack a truck: free goods. success = full lot (some boxes may be damaged),
## partial = half a lot and he's hurt, fail = caught empty-handed (heat), death.
static func steal(b: Dictionary, game: Node, g: String, id: String, rng: RandomNumberGenerator) -> String:
	var why := _crew_ok(game, id)
	if why != "":
		return why
	var room: int = Business.capacity(b) - Business.stock(b)
	if room <= 0:
		return "No room to put stolen boxes anywhere."
	var nm: String = game._short(id)
	var res := _send(game, id, int(STEAL_DANGER[g]), rng, ["theft"])
	var qty := 0
	var msg := ""
	match res:
		"success":
			qty = Business.BUY_LOT
			var damaged := rng.randi_range(0, 2) if rng.randf() < 0.35 else 0
			qty -= damaged
			msg = "%s came back with the truck. %d boxes of %s, free.%s" % [nm, qty, Business.GOODS[g].name,
				" %d got smashed in the getaway." % damaged if damaged > 0 else ""]
		"partial":
			qty = Business.BUY_LOT / 2
			msg = "%s grabbed what he could, %d boxes, and limped home. He's out for a few days." % [nm, qty]
		"fail":
			b.heat = float(b.heat) + STEAL_HEAT
			msg = "%s got spotted and ran. No goods, and the cops are asking questions. (heat +%d)" % [nm, int(STEAL_HEAT)]
		"death":
			b.heat = float(b.heat) + STEAL_HEAT
			msg = "%s didn't come back from the hijacking." % nm
	qty = mini(qty, room)
	if qty > 0:
		b.lots.append({"good": g, "qty": qty, "quality": 3, "bad": false, "sup": "stolen"})
		b.heat = float(b.heat) + float(Business.GOODS[g].heat) * 2.0
	return msg

## Marco fronts you a lot. You owe 30% more at the next weekly bills (settle_week).
static func credit(b: Dictionary, game: Node, g: String) -> String:
	if b.get("cut_off", false):
		return "Old Marco doesn't front you anymore. You burned that bridge."
	if Business.stock(b) + Business.BUY_LOT > Business.capacity(b):
		return "No room for another lot."
	var owe := roundi(Business.buy_cost(g, "solid") * CREDIT_MARKUP)
	b.owed_marco = int(b.get("owed_marco", 0)) + owe
	b.lots.append({"good": g, "qty": Business.BUY_LOT, "quality": 4, "bad": false, "sup": "solid"})
	return "Marco fronts you %d boxes of %s. You owe him $%s at the end of the week." % [Business.BUY_LOT, Business.GOODS[g].name, Retro.fmt(int(owe))]


# ---------- selling ----------

## A runner sells up to n boxes on his own daily allowance. He takes a cut,
## might get pinched (boxes lost), and if he's skimming, CrewLife takes its share.
static func runner(b: Dictionary, game: Node, d: String, g: String, n: int, id: String, rng: RandomNumberGenerator) -> String:
	var why := _crew_ok(game, id)
	if why != "":
		return why
	if HeatCase.laying_low(b, game):
		return "You're lying low. The runners stay home."
	n = mini(n, mini(Business.stock_of(b, g), RUNNER_PER_DAY - int(b.get("runner_today", 0))))
	if n <= 0:
		return "Nothing to send, or your runners are done for today."
	var nm: String = game._short(id)
	var danger := clampi(1 + roundi(float(b.heat) / 15.0) + roundi(float(Business.GOODS[g].heat)), 1, 9)
	var res := _send(game, id, danger, rng, ["street"])
	_take(b, g, n)
	b.runner_today = int(b.get("runner_today", 0)) + n
	if res == "fail" or res == "death":
		b.heat = float(b.heat) + 4.0
		return "%s got pinched with %d boxes. Goods gone. (heat +4)" % [nm, n] if res == "fail" \
			else "%s was found in an alley. The boxes are gone too." % nm
	var gross := 0
	for i in n:
		gross += Business.price(b, d, g)
		b.supply[d + ":" + g] = float(b.supply[d + ":" + g]) + 1.0
	var net := roundi(gross * (1.0 - RUNNER_CUT))
	var life = game.get("crew_life")
	if life != null:
		net = life.hand_in(id, net, game.day)   # a skimmer keeps a bit; the ledger shows it
	b.heat = float(b.heat) + float(Business.GOODS[g].heat) * n * 0.5
	game._gain(net, 0, "%s sold %d %s" % [nm, n, Business.GOODS[g].name])
	return "%s sold %d boxes in %s and handed you $%d after his cut.%s" % [nm, n, Business.mname(d), net,
		" He's banged up." if res == "partial" else ""]

## Sell a whole good to a fence: instant, no limit, no heat, no reputation, about a quarter of street price.
static func fence(b: Dictionary, game: Node, g: String) -> String:
	var n := Business.stock_of(b, g)
	if n <= 0:
		return "You've got none of that to dump."
	var each := maxi(1, roundi(Business.GOODS[g].base * FENCE_RATE))
	_take(b, g, n)
	game._gain(each * n, 0, "Fenced %d %s" % [n, Business.GOODS[g].name])
	return "The fence takes all %d boxes, no questions, $%s each. $%s." % [n, Retro.fmt(int(each)), Retro.fmt(int(each * n))]

static func _take(b: Dictionary, g: String, n: int) -> void:
	for l in b.lots:
		if n <= 0:
			break
		if l.good == g:
			var k := mini(n, int(l.qty))
			l.qty = int(l.qty) - k
			n -= k
	b.lots = b.lots.filter(func(l): return int(l.qty) > 0)


# ---------- storing ----------

static func stash_count(b: Dictionary, s: String) -> int:
	var n := 0
	for l in b.get("stash", {}).get(s, []):
		n += int(l.qty)
	return n

## Move n boxes of g from your main storage into a free stash.
static func stash(b: Dictionary, g: String, n: int, s: String) -> String:
	n = mini(n, mini(Business.stock_of(b, g), int(STASHES[s].cap) - stash_count(b, s)))
	if n <= 0:
		return "Nothing to move, or %s is full." % STASHES[s].name
	_take(b, g, n)
	if not b.has("stash"):
		b.stash = {}
	if not b.stash.has(s):
		b.stash[s] = []
	b.stash[s].append({"good": g, "qty": n})
	return "Moved %d boxes of %s to %s." % [n, Business.GOODS[g].name, STASHES[s].name]

## Bring a stash back into main storage (if there's room).
static func unstash(b: Dictionary, s: String) -> String:
	var moved := 0
	var keep := []
	for l in b.get("stash", {}).get(s, []):
		var room: int = Business.capacity(b) - Business.stock(b)
		var k := mini(room, int(l.qty))
		if k > 0:
			b.lots.append({"good": l.good, "qty": k, "quality": 3, "bad": false, "sup": "stash"})
			moved += k
		if int(l.qty) > k:
			keep.append({"good": l.good, "qty": int(l.qty) - k})
	if b.has("stash"):
		b.stash[s] = keep
	return "Brought %d boxes back from %s." % [moved, STASHES[s].name]


# ---------- daily and weekly ----------

## Call once a day after Business.end_day. Stash risks; runner allowance resets.
static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	b.runner_today = 0
	var msg := ""
	if stash_count(b, "friend") > 0 and rng.randf() < float(STASHES.friend.risk) + float(b.heat) / 400.0:
		b.stash.friend = []
		msg += "Your friend got nervous and threw your boxes in the river. "
	if stash_count(b, "trunk") > 0 and rng.randf() < float(b.heat) / 200.0:
		b.stash.trunk = []
		msg += "Traffic stop. The cop popped your trunk. Those boxes are evidence now. "
	var case_line := HeatCase.end_day(b, game, rng)   # detective's case (scripts/world/heat_case.gd)
	if case_line != "":
		msg += case_line
	return msg.strip_edges()

## Call at the weekly bills, after Business.week. Pays Marco's credit (or cuts you off),
## applies a skipped bribe, and Benny comes knocking if you dodged.
static func settle_week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var out := []
	var owed := int(b.get("owed_marco", 0))
	if owed > 0:
		if game.money >= owed:
			game._cash(-owed, "Paid Old Marco for fronted goods")
			out.append("Paid Marco the $%s you owed." % Retro.fmt(int(owed)))
		else:
			b.cut_off = true
			out.append("You couldn't pay Marco's $%s. He won't front you again, and he's telling people." % Retro.fmt(int(owed)))
			for d in Business.MARKETS:
				b.rep[d] = maxf(0.0, float(b.rep[d]) - 5.0)
		b.owed_marco = 0
	if b.get("dodging", false) and int(b.debt) > 0:
		b.dodging = false
		if rng.randf() < 0.6:
			var fee := mini(game.money, maxi(50, int(b.debt) / 5))
			game._cash(-fee, "Benny's guys took a fee")
			game.day += 1
			out.append("Benny's guys found you. They took $%s and you lost a day in bed." % Retro.fmt(int(fee)))
		else:
			out.append("Benny's guys came by your place. You weren't home. This time.")
	var turf := "" if PerroBiz.quiet(b) else Turf.week(b, game, rng)   # rival attacks, protection fees (scripts/world/turf.gd)
	if turf != "":
		out.append(turf)
	return " ".join(out)


# ---------- the cop ----------

## Pay this week's envelope in boxes instead of cash: lowers heat as if paid,
## but he wants 1.3x the value.
static func bribe_in_goods(b: Dictionary, game: Node, g: String) -> String:
	var want := roundi(float(b.heat)) * Business.BRIBE_PER_HEAT
	if want <= 0:
		return "The sergeant isn't asking for anything right now."
	var boxes := ceili(want * 1.3 / float(Business.GOODS[g].base))
	if Business.stock_of(b, g) < boxes:
		return "He'd want %d boxes of %s. You don't have that many." % [boxes, Business.GOODS[g].name]
	_take(b, g, boxes)
	b.heat = maxf(0.0, float(b.heat) * 0.5)
	return "The sergeant takes %d boxes of %s and looks the other way." % [boxes, Business.GOODS[g].name]

## Skip him: no envelope this week, heat jumps.
static func skip_bribe(b: Dictionary) -> String:
	b.heat = float(b.heat) + 15.0
	return "You skip the sergeant this week. He notices. (heat +15)"


# ---------- before a raid ----------

## True when the cops are close enough to warn the player (heat 45+, no false floor).
static func raid_warning(b: Dictionary) -> bool:
	return float(b.heat) >= 45.0 and not Business.storage(b).hidden

## Haul stock to stashes overnight with one man. He can get caught with it.
static func move_before_raid(b: Dictionary, game: Node, id: String, rng: RandomNumberGenerator) -> String:
	var why := _crew_ok(game, id)
	if why != "":
		return why
	var res := _send(game, id, clampi(roundi(float(b.heat) / 10.0), 2, 9), rng, ["driving"])
	if res == "fail" or res == "death":
		var lost := mini(Business.stock(b), 5)
		var gl: String = b.lots[0].good if not b.lots.is_empty() else ""
		if gl != "":
			_take(b, gl, lost)
		return "%s got stopped with a car full of boxes. %d lost." % [game._short(id), lost]
	var moved := 0
	for s in STASHES:
		while not b.lots.is_empty() and stash_count(b, s) < int(STASHES[s].cap):
			var l: Dictionary = b.lots[0]
			var r := stash(b, l.good, int(l.qty), s)
			if not r.begins_with("Moved"):
				break
			moved += 1
	b.heat = maxf(0.0, float(b.heat) - 10.0)
	return "%s moved what fit into the stashes overnight. The rest stays put." % game._short(id)

## Pay off the raid captain: expensive, heat drops a lot.
static func payoff_captain(b: Dictionary, game: Node) -> String:
	var cost := roundi(float(b.heat)) * CAPTAIN_PER_HEAT
	if game.money < cost:
		return "The captain wants $%s. You have $%s." % [Retro.fmt(int(cost)), Retro.fmt(int(game.money))]
	game._cash(-cost, "Paid off the raid captain")
	b.heat = 15.0
	return "The captain counts $%s, slowly. The raid gets \"rescheduled\"." % Retro.fmt(int(cost))


# ---------- the loan ----------

## Send a man on Benny's dirty job: half the debt gone if he makes it.
static func work_off_debt(b: Dictionary, game: Node, id: String, rng: RandomNumberGenerator) -> String:
	if int(b.debt) <= 0:
		return "You don't owe Benny anything."
	var why := _crew_ok(game, id)
	if why != "":
		return why
	var res := _send(game, id, BENNY_JOB_DANGER, rng, ["fight"])
	if res == "success" or res == "partial":
		var cut := int(b.debt) / 2
		b.debt = int(b.debt) - cut
		return "%s did Benny's job. Benny knocks $%s off what you owe." % [game._short(id), Retro.fmt(int(cut))]
	return "%s botched Benny's job. You still owe every cent." % game._short(id) if res == "fail" \
		else "%s never came back from Benny's job. You still owe every cent." % game._short(id)

## Keep your cash this week. Benny's guys may find you at the weekly bills.
static func dodge_benny(b: Dictionary) -> String:
	b.dodging = true
	return "You stop answering the phone. Benny won't like that."
