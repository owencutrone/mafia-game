class_name Business
extends RefCounted
## Part 2, first slice: your own outfit's business. Pure rules, no drawing.
## State is one JSON-safe Dictionary kept in Game.facts.biz, so save/load just works.
## Loop: buy lots from a supplier -> sell on the street in a district -> end the day (prices recover,
## a headline moves a market) -> every 7 days the weekly bills come due.

const GOODS := {
	"cigarettes": {"name": "Cigarettes (no tax stamp)", "base": 80, "heat": 0.2},
	"fakes": {"name": "Watches (\"Swiss\")", "base": 140, "heat": 0.2},
	"booze": {"name": "Bootleg whiskey", "base": 220, "heat": 0.5},
	"stereos": {"name": "Car stereos (warm)", "base": 350, "heat": 1.0},
	"powder": {"name": "The powder", "base": 900, "heat": 3.0}, # heavy, optional: big money, big heat
	"weed": {"name": "Weed", "base": 300, "heat": 0.8}, # grown in-house (scripts/world/production.gd)
	"guns": {"name": "Guns (no serials)", "base": 1200, "heat": 2.5}, # built in-house
	"pills": {"name": "Pills", "base": 500, "heat": 1.5}, # pressed in-house
}
## Where you can sell. Prices differ per district.
const MARKETS := ["H", "X", "D", "B"]
const MARKET_NAMES := {"H": "Little Harbor", "X": "Southside", "D": "Downtown", "B": "Cedar Flats"}
## Suppliers: the one decision when buying. Cheap means more bad batches.
const SUPPLIERS := {
	"cheap": {"name": "Lenny's Discount", "cost": 0.45, "quality": 2, "bad": 0.18},
	"solid": {"name": "Old Marco", "cost": 0.6, "quality": 4, "bad": 0.03},
}
const STORAGE := [
	{"id": "trailer", "name": "Rusty trailer", "cap": 10, "rent": 150, "price": 0, "hidden": false},
	{"id": "lockup", "name": "Lockup garage", "cap": 30, "rent": 500, "price": 6000, "hidden": false},
	{"id": "warehouse", "name": "Warehouse", "cap": 80, "rent": 1400, "price": 30000, "hidden": false},
	{"id": "hidden", "name": "Warehouse with a false floor", "cap": 120, "rent": 2200, "price": 90000, "hidden": true},
]
const STREET_PER_DAY := 8 # boxes you can sell yourself per day
const BUY_LOT := 5 # boxes per purchase
const HEAT_KEEP := 0.85 # heat left after a day (a steady 8 a day settles around 45; raids start at 60)
const HEAT_FADE := 1.5
const BRIBE_PER_HEAT := 20 # weekly envelope for the sergeant, per point of heat (full rate from the warehouse up)
const BRIBE_SMALL := [6, 12] # a trailer or a lockup is small fry: the sergeant asks for less (a careful empire bot sat in the trailer for 95 days at 20)


static func bribe_rate(b: Dictionary) -> int:
	var st := int(b.get("storage", 0))
	return BRIBE_SMALL[st] if st < BRIBE_SMALL.size() else BRIBE_PER_HEAT
## Headlines that move a market, with a named cause (rule: every number needs a story).
const EVENTS := [
	["cigarettes", 1.6, "Cigarette tax went up again. Everybody wants smokes with no stamp."],
	["cigarettes", 0.6, "A church group ran a quit-smoking week. Smokes are a hard sell."],
	["fakes", 1.7, "A disco singer wore a gold watch on TV. Every guy wants one."],
	["fakes", 0.6, "The paper ran \"How to spot a fake watch\". Bad week for watches."],
	["booze", 1.8, "The county fair is on. Liquor flies off the truck."],
	["booze", 0.6, "Police set up a checkpoint by the bars. Liquor buyers stay home."],
	["stereos", 1.6, "A new 8-track album dropped. Everybody needs a stereo."],
	["stereos", 0.5, "The cops busted a chop shop. Nobody wants warm stereos this week."],
	["powder", 1.7, "A big party weekend uptown. The powder is in demand."],
	["powder", 0.5, "Narcotics squad is on TV, all week. Buyers are scared."],
]


## Writer text from content/business.json (Game.content.business), when it has these goods.
## Market name: the old town's, or the district's own name in a perro game.
static func mname(d: String, fallback := "") -> String:
	if Game.is_perro() and City.DISTRICTS.has(d):
		return City.DISTRICTS[d].name
	return MARKET_NAMES.get(d, fallback)

static func _events(game: Node) -> Array:
	var out: Array = EVENTS.duplicate()
	for e in game.content.get("business", {}).get("price_events", []):
		if GOODS.has(e.get("good", "")):
			out.append([e.good, float(e.mult), e.get("cause", e.get("headline", ""))])
	return out


static func _line(game: Node, path: Array, fallback: String) -> String:
	var v = game.content.get("business", {})
	for k in path:
		v = v.get(k, null) if typeof(v) == TYPE_DICTIONARY else null
	if typeof(v) == TYPE_ARRAY and not v.is_empty():
		return str(v[randi() % v.size()])
	return fallback


static func start(stayed: bool, cash: int) -> Dictionary:
	var b := {"storage": 2 if stayed else 0, "lots": [], "heat": 0.0, "debt": 0, "news": "", "sold_today": 0,
		"week_day": 0, "security": 0, "rep": {}, "supply": {}, "event": {}, "ledger": [], "start_cash": cash}
	for d in MARKETS:
		b.rep[d] = 50.0
		for g in GOODS:
			b.supply[d + ":" + g] = 0.0
	return b


static func storage(b: Dictionary) -> Dictionary:
	return STORAGE[int(b.storage)]


static func capacity(b: Dictionary) -> int:
	return int(storage(b).cap) + Sites.extra_cap(b) + Tower.extra_storage(b) + Warehouses.extra_cap(b)


static func stock(b: Dictionary) -> int:
	var n := 0
	for l in b.lots:
		n += int(l.qty)
	return n


static func stock_of(b: Dictionary, g: String) -> int:
	var n := 0
	for l in b.lots:
		if l.good == g:
			n += int(l.qty)
	return n


## price = base * demand/supply * event * reputation, clamped to 0.4x-2.5x of base.
static func price(b: Dictionary, d: String, g: String) -> int:
	var base: float = GOODS[g].base
	var mult: float = 1.0 + float({"D": 0.25, "B": -0.15}.get(d, 0.0)) # downtown pays more, the boonies less
	mult -= float(b.supply.get(d + ":" + g, 0.0)) * 0.03 # dumping stock crashes your own price
	var ev: Dictionary = b.event
	if ev.get("good", "") == g and ev.get("district", "") == d:
		mult *= float(ev.mult)
	mult *= 0.7 + float(b.rep[d]) / 166.0
	mult *= Shakedown.tag_mult(d, g)
	mult *= BossMood.demand(int(b.get("day", 0)), g)
	mult *= House.price_mult(b, g)
	mult *= RivalDealers.mult(b, d) # rival dealers undercut you (scripts/world/rival_dealers.gd)
	mult *= BizDeck.price_mult(b)
	return maxi(1, roundi(base * clampf(mult, 0.4, 2.5)))


static func buy_cost(g: String, sup: String, b: Dictionary = {}) -> int:
	var m: float = Fronts.buy_mult(b, g) if not b.is_empty() else 1.0 # own sources and the freight company
	return roundi(GOODS[g].base * SUPPLIERS[sup].cost * BUY_LOT * m)


## Returns a message. Spends Game money.
static func buy(b: Dictionary, game: Node, g: String, sup: String, rng: RandomNumberGenerator) -> String:
	var cost := buy_cost(g, sup, b)
	if game.money < cost:
		return "You can't afford that. ($%s)" % Retro.fmt(int(cost))
	if stock(b) + BUY_LOT > capacity(b):
		return "No room. Your %s holds %d boxes." % [storage(b).name.to_lower(), capacity(b)]
	game._cash(-cost, "Bought %s from %s" % [GOODS[g].name, SUPPLIERS[sup].name])
	var s: Dictionary = SUPPLIERS[sup]
	Audio.buy()
	b.lots.append({"good": g, "qty": BUY_LOT, "quality": s.quality, "bad": rng.randf() < float(s.bad), "sup": sup})
	return "Bought %d boxes of %s from %s for $%s." % [BUY_LOT, GOODS[g].name, s.name, Retro.fmt(int(cost))]


## Sell up to n boxes of g in district d yourself. Bad batches anger buyers and cut reputation.
static func sell(b: Dictionary, game: Node, d: String, g: String, n: int) -> String:
	if HeatCase.laying_low(b, game):
		return "You're lying low. No street sales until it blows over (the fence will still take boxes)."
	n = mini(n, mini(stock_of(b, g), STREET_PER_DAY - int(b.sold_today)))
	if PerroBiz.quiet(b) and n > 0: # story days: only so much money moves through the corner
		var unit := maxi(1, roundi(price(b, d, g) * Perks.sell_mult(game)))
		n = mini(n, PerroBiz.room(b) / unit)
		if n <= 0:
			return "The corner is tapped out for today. Come back tomorrow."
	if n <= 0:
		return "Nothing to sell, or you've done all the selling one person can do today."
	var earned := 0
	var bad_sup := ""
	for i in n:
		var p := price(b, d, g)
		earned += roundi(p * Perks.sell_mult(game))
		b.supply[d + ":" + g] = float(b.supply[d + ":" + g]) + 1.0
		for l in b.lots:
			if l.good == g and int(l.qty) > 0:
				l.qty = int(l.qty) - 1
				if l.bad:
					bad_sup = l.sup
				break
	b.lots = b.lots.filter(func(l): return int(l.qty) > 0)
	b.sold_today = int(b.sold_today) + n
	b.sold_total = int(b.get("sold_total", 0)) + n
	b.heat = float(b.heat) + float(GOODS[g].heat) * n
	PerroBiz.spend_room(b, earned)
	game.income_counted = true # the street cap was spent above
	game._gain(earned, 1 if n >= 3 else 0, "Sold %d %s in %s" % [n, GOODS[g].name, mname(d)])
	game.income_counted = false
	Audio.sell()
	var msg := "Sold %d boxes of %s in %s for $%s." % [n, GOODS[g].name, mname(d), Retro.fmt(int(earned))]
	if bad_sup != "":
		Audio.bad_batch()
		game.trigger_text("bad_batch")
		b.rep[d] = maxf(0.0, float(b.rep[d]) - 15.0)
		b.heat = float(b.heat) + 3.0
		msg += "\n\"%s\"" % _line(game, ["customer_reactions", "bad_batch", "street"], "That was garbage, man.")
		msg += "\nBAD BATCH: buyers in %s are furious. That lot from %s was garbage. Your name took a hit there (reputation -15)." % [mname(d), SUPPLIERS.get(bad_sup, {"name": "your own line"}).name]
	return msg


static func upgrade(b: Dictionary, game: Node) -> String:
	var i := int(b.storage) + 1
	if i >= STORAGE.size():
		return "You already have the best place in town."
	var s: Dictionary = STORAGE[i]
	if game.money < int(s.price):
		return "%s costs $%s. You have $%s." % [s.name, Retro.fmt(int(s.price)), Retro.fmt(int(game.money))]
	game._cash(-int(s.price), "Moved into: " + s.name)
	Audio.upgrade()
	b.storage = i
	game.facts.hideout = "trailer" if i == 0 else "warehouse" # which hideout room you walk into
	return "You moved into a %s. Room for %d boxes. Rent $%s a week." % [s.name.to_lower(), int(s.cap), Retro.fmt(int(s.rent))]


## Daily tick. Returns the morning headline.
static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	b.day = game.day
	if Missions.flag("biz_closed") if game.is_perro() else false:
		return "" # the day of the fire: everything is closed, no news and no income pop-ups
	PerroBiz.new_day(b)
	b.sold_today = 0
	b.laylow_today = false
	for k in b.supply:
		b.supply[k] = maxf(0.0, float(b.supply[k]) * 0.6 - 0.5) # markets recover
	for d in MARKETS:
		b.rep[d] = move_toward(float(b.rep[d]), 50.0, 1.0)
	b.heat = maxf(0.0, float(b.heat) * HEAT_KEEP * Cover.keep_mult(game) - HEAT_FADE) + Cars.daily_heat(game)
	Cover.end_day(game)
	var evs := _events(game)
	var e: Array = evs[rng.randi() % evs.size()]
	var d: String = MARKETS[rng.randi() % MARKETS.size()]
	b.event = {"good": e[0], "mult": e[1], "district": d}
	b.news = "%s: %s (%s %s)" % [mname(d), e[2], GOODS[e[0]].name, "UP" if float(e[1]) > 1.0 else "DOWN"]
	if float(e[1]) > 1.0:
		game.trigger_text("price_up", 0.3)
	if rng.randf() < 0.5:
		game.press("price", e[2])
	# every few days, a problem lands on your desk (content/part2_events.json)
	var evs2: Array = game.content.get("part2_events", {}).get("events", [])
	if not evs2.is_empty() and not b.has("problem") and rng.randf() < 0.35:
		b.problem = evs2[rng.randi() % evs2.size()].id
	var msg: String = b.news
	# break-ins: a thief takes a few boxes; the hideout floor shows it (biz.floor_events)
	if stock(b) > 0 and not PerroBiz.quiet(b) and rng.randf() < (0.06 + float(b.heat) / 500.0) * (1.0 - 0.25 * int(b.get("security", 0))):
		var lot: Dictionary = b.lots[rng.randi() % b.lots.size()]
		var n := mini(int(lot.qty), rng.randi_range(1, 4))
		lot.qty = int(lot.qty) - n
		b.lots = b.lots.filter(func(l): return int(l.qty) > 0)
		if not b.has("floor_events"):
			b.floor_events = []
		b.floor_events.append({"type": "break_in", "day": game.day, "good": lot.good, "qty": n})
		b.floor_events = b.floor_events.slice(-5)
		msg += "\nBREAK-IN: somebody jimmied the back door. %d boxes of %s are gone. The crate marks are still on the floor." % [n, GOODS[lot.good].name]
	var copper := PerroBiz.daily(b, game)
	if copper != "":
		msg += "\n" + copper
	var ct := Contracts.tick(b)
	if ct != "":
		msg += "\n" + ct
	var newc := Contracts.roll(b, game, rng)
	if newc != "":
		msg += "\n" + newc
	var made := Production.tick(b, game)
	if made != "":
		msg += "\n" + made
	var wh_news := Warehouses.end_day(b, game, rng) # depots, staff, wholesale (warehouses.gd)
	if wh_news != "":
		msg += "\n" + wh_news
	var backroom := Backroom.end_day(b, game, rng) # nightclub back room (backroom.gd), before washing so the till room is set
	if backroom != "":
		msg += "\n" + backroom
	var fronts := Fronts.end_day(b, game, rng) # fronts, laundering, officials, court, rivals (fronts.gd)
	if fronts != "":
		msg += "\n" + fronts
	var club_msg := Nightclub.end_day(b, game, rng) # owned nightclubs (nightclub.gd)
	if club_msg != "":
		msg += "\n" + club_msg
	var casino_msg := CasinoOwn.end_day(b, game, rng) # the owned Golden Horseshoe (casino_own.gd)
	if casino_msg != "":
		msg += "\n" + casino_msg
	var depth := BizDepth.end_day(b, game, rng) # books, crew traits, rival reactions, events
	if depth != "":
		msg += "\n" + depth
	var deal := BizDeck.roll(b, game, rng) # daily opportunity cards (biz_deck.gd)
	if deal != "":
		msg += "\n" + deal
	var extra := BizOptions.end_day(b, game, rng) # stashes, runners (scripts/world/biz_options.gd)
	if extra != "":
		msg += "\n" + extra
	var ev := Evidence.end_day(game)
	if ev != "":
		msg += "\n" + ev
	Payoffs.end_day(game)
	b.week_day = int(b.week_day) + 1
	if int(b.week_day) >= 7 and PerroBiz.quiet(b):
		b.week_day = 0 # the story period has no weekly bills, raids or rival moves
	elif int(b.week_day) >= 7:
		b.week_day = 0
		var p2 := PerroBiz.week(b, game, rng) # the ending's own rule (Foundation, weekly cut, fee)
		if p2 != "":
			msg += "\n" + p2
		msg += "\n" + week(b, game, rng)
		var fw := Fronts.week(b, game, rng)
		if fw != "":
			msg += "\n" + fw
		var bw := Backroom.week(b, game, rng)
		if bw != "":
			msg += "\n" + bw
		var cw := Nightclub.week(b, game, rng)
		if cw != "":
			msg += "\n" + cw
		var kw := CasinoOwn.week(b, game, rng)
		if kw != "":
			msg += "\n" + kw
		for ln in House.week(b, game, rng):
			msg += "\n" + ln
		for ln in Shakedown.week(b, game, rng):
			msg += "\n" + ln
		var settled := BizOptions.settle_week(b, game, rng)
		if settled != "":
			msg += "\n" + settled
			if "took" in settled or "attack" in settled.to_lower():
				game.press("turf", "Turf War Heats Up")
	game.sync_territory()
	if BizOptions.raid_warning(b) and not PerroBiz.quiet(b):
		Audio.play_sfx("raid_warning")
		msg += "\nWord from a friendly cop: a raid is coming. Move the stock, pay the captain, or let it ride."
	return msg


## Weekly bills: rent, crew wages, the cop's envelope, loan interest. Short on cash = loan shark.
static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var lines := [["Rent: " + storage(b).name, int(storage(b).rent)]]
	lines.append_array(Sites.rent_lines(b))
	lines.append_array(Warehouses.week_lines(b))
	if game.crew != null:
		lines.append(["Crew wages", BizDepth.wages(game)])
	var bribe := roundi(float(b.heat)) * bribe_rate(b)
	if Shakedown.has_spec(game, "accountant"):
		bribe = roundi(bribe * 0.75)
	if bribe > 0:
		lines.append(["Envelope for the sergeant", bribe])
	if int(b.debt) > 0:
		lines.append(["Loan shark interest (10%)", maxi(1, int(b.debt) / 10)])
	var total := 0
	for l in lines:
		total += int(l[1])
	var pay_lines := Payoffs.ledger_lines(game) # weekly payoff slots (scripts/world/payoffs.gd)
	var pay_total := 0
	for l in pay_lines:
		pay_total += int(l[1])
	var lapsed := ""
	if pay_total > 0 and game.money < total + pay_total: # cannot cover the payoffs: they all lapse
		var dropped: Array = Payoffs.SLOTS.keys().filter(func(k: String) -> bool: return Payoffs.paid(game, k))
		lapsed = Payoffs.week(game, dropped)
	else:
		lines.append_array(pay_lines)
		total += pay_total
	b.ledger = lines
	var msg := "Weekly bills: $%s." % Retro.fmt(int(total))
	var wh_week := Warehouses.week(b, game.money >= total)
	if wh_week != "":
		msg += "\n" + wh_week
	var wh_raid := Warehouses.week_raids(b, game, rng)
	if wh_raid != "":
		msg += "\n" + wh_raid
	if lapsed != "":
		msg += "\n" + lapsed
	var shift_news := Hideout.weekly(b, game.crew)
	if shift_news != "":
		msg += "\n" + shift_news
	Audio.payday()
	game.trigger_text("payday_late" if game.money < total else "payday", 0.6)
	if game.money < total:
		var need: int = total - game.money + 50
		b.debt = int(b.debt) + need
		game._cash(need, "Loan from Fat Benny")
		msg += " You came up short, so Fat Benny lent you $%s. He'll want it back with interest." % Retro.fmt(int(need))
	game._cash(-total, "Weekly bills")
	if float(b.heat) >= 60.0 and not storage(b).hidden and rng.randf() < (0.5 + 0.1 * Sites.owned(b).size()) * (1.0 - 0.25 * int(b.get("security", 0))):
		if b.get("raid_guard", false):
			b.raid_guard = false
			Audio.play_sfx("gun_rack")
			b.heat = maxf(0.0, float(b.heat) - 15.0)
			return msg + " POLICE RAID: the guards you posted held the door. The cops left with nothing but a headache. (heat -15)"
		Audio.play_sfx("door_ram")
		Audio.play_sfx("siren_pass", 0.0, -6.0)
		b.lots = []
		b.heat = 20.0
		msg += " POLICE RAID: they cleared out your stock. A false floor would have hidden it."
		if not b.has("floor_events"):
			b.floor_events = []
		b.floor_events.append({"type": "raid", "day": game.day})
		game.trigger_text("raid")
		game.press("raid", "Police Raid on the Waterfront")
	return msg


static func repay(b: Dictionary, game: Node) -> String:
	var n := mini(int(b.debt), game.money)
	if n <= 0:
		return "Nothing to repay, or no cash to do it."
	game._cash(-n, "Paid back Fat Benny")
	b.debt = int(b.debt) - n
	return "You paid Fat Benny $%s. You still owe $%s." % [Retro.fmt(int(n)), Retro.fmt(int(b.debt))]


## Weeks of runway at the current bills, for the header.
static func runway(b: Dictionary, game: Node) -> float:
	var bills: int = int(storage(b).rent) + Sites.rent_total(b) + Warehouses.weekly_total(b) + BizDepth.wages(game) + roundi(float(b.heat)) * bribe_rate(b)
	return float(game.money) / maxf(1.0, float(bills))


static func problem(b: Dictionary, game: Node) -> Dictionary:
	for e in game.content.get("part2_events", {}).get("events", []):
		if e.id == b.get("problem", ""):
			return e
	return {}


static func solve(b: Dictionary, game: Node, i: int) -> String:
	var e := problem(b, game)
	if e.is_empty():
		return ""
	var o: Dictionary = e.options[i]
	var cost: int = int(o.get("cost", 0))
	if cost < 0 and game.money < -cost:
		return "You can't cover that ($%d)." % -cost
	if cost != 0:
		game._cash(cost, e.title)
	b.erase("problem")
	game.remember("%s: %s" % [e.title, o.text])
	return str(o.result)


const SECURITY := [["Padlock", 0], ["Steel door and cameras", 1500], ["Guard dog and bars", 4000], ["Armed night watch", 9000]]


static func security_upgrade(b: Dictionary, game: Node) -> String:
	var lvl: int = int(b.get("security", 0))
	if lvl >= SECURITY.size() - 1:
		return "Nobody is getting through this place."
	var s: Array = SECURITY[lvl + 1]
	if game.money < int(s[1]):
		return "%s costs $%s." % [s[0], Retro.fmt(int(s[1]))]
	game._cash(-int(s[1]), "Security: " + s[0])
	b.security = lvl + 1
	Audio.upgrade()
	return "%s installed. Break-ins and raids are %d%% less likely." % [s[0], 25 * (lvl + 1)]
