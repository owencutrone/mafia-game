class_name Fronts
extends RefCounted
## Part 2 legitimate side: fronts, laundering, buildings, supply sources. Pure rules, no drawing.
## All state is JSON-safe in Game.facts.biz.fx (see Fronts.st). Related: legal.gd (cops, courts, taxes),
## fx_events.gd (event deck), sabotage.gd (rivals). The panel is scripts/ui/fronts_panel.gd.
## Money model: Game.money is one pile; fx.dirty counts how much of what you earned is still "unexplained".
## Fronts wash it a day at a time. A big unwashed pile raises scrutiny (taxman, cops), and can be robbed.

const FRONTS := {
	"vending": {"name": "Vending machine route", "price": 30000, "rent": 200, "cap": 800, "inc": 140,
		"perk": "Cheap and boring. Nobody audits a vending machine.", "scr": -0.4,
		"names": ["Snack Attack Vending", "Penny & Sons Vending", "Quarter Mile Machines"]},
	"laundromat": {"name": "Laundromat", "price": 150000, "rent": 600, "cap": 2500, "inc": 700,
		"perk": "Quarters in, quarters out. The classic. Small audit risk.", "scr": -0.3,
		"names": ["Suds & Duds", "Spin Cycle Coin Laundry", "Wash 'n' Wonder"]},
	"carwash": {"name": "Car wash", "price": 250000, "rent": 800, "cap": 4000, "inc": 1100,
		"perk": "Hand wash in back: scrubs evidence off cars (detective's case -0.5/day).", "case": -0.5,
		"names": ["Bubbles Hand Wash", "Shine Time Auto Spa", "Rub-a-Dub Car Care"]},
	"pizzeria": {"name": "Pizzeria", "price": 400000, "rent": 1800, "cap": 6500, "inc": 1800,
		"perk": "Everybody eats. Free slices keep the neighborhood on your side (+1 reputation a day, your districts).", "rep": 1,
		"names": ["The Second Oven", "Slice of Heaven", "Lucky Tony's Pies"]},
	"funeral": {"name": "Funeral home", "price": 900000, "rent": 2200, "cap": 7000, "inc": 3000,
		"perk": "Nobody asks about the quiet room. Buries evidence (case -1/day) and funerals for your crew cost nothing.", "case": -1.0,
		"names": ["Eternal Rest & Sons", "Gentle Passage Funeral Parlor", "Peace Be With You"]},
	"nightclub": {"name": "Nightclub", "price": 2000000, "rent": 10000, "cap": 20000, "inc": 9000,
		"perk": "Cash-heavy and loud. Biggest washing, but it draws heat (+1/day) and VIPs.", "heat": 1.0,
		"names": ["The Velvet Room", "Club Moonlight", "Disco Inferno"]},
	"freight": {"name": "Import-export company", "price": 3000000, "rent": 14000, "cap": 30000, "inc": 13500,
		"perk": "Paper trail so thick no auditor finishes it. Biggest washing, and cuts your buying costs 8%.", "scr": -0.8, "buy": 0.08,
		"names": ["Harborview Freight & Trading", "Atlas Global Imports", "Blue Anchor Logistics"]},
}
const MAX_LVL := 3
const SALE_FEE := 0.08  # agent and closing: with appraisals at most 1.05x the asking price, an instant flip always loses
const RENO_GAIN := 1.3  # per renovation (it costs 25% of the price paid)
const FEE := 0.10                  # laundering fee, before the accountant
const PILE_ROBBERY := 40000         # an unwashed pile this big gets noticed
const AUDIT_AT := 70.0
const GUARD_PRICE := 5000
const INSURANCE_WEEK := 500

## Own the source of your goods: cheaper boxes, a weekly rent, and a source can be raided/seized.
const SOURCES := {
	"brewery": {"name": "Back-hill brewery", "good": "booze", "off": 0.35, "price": 60000, "rent": 450, "blurb": "Your own still. Whiskey costs a third less."},
	"tobacco": {"name": "Tobacco warehouse", "good": "cigarettes", "off": 0.35, "price": 50000, "rent": 350, "blurb": "Truckloads, no stamps, cut-rate."},
	"chop": {"name": "Chop shop", "good": "stereos", "off": 0.35, "price": 70000, "rent": 500, "blurb": "Stereos come to you. You stop asking from where."},
	"textile": {"name": "Overseas watch agent", "good": "fakes", "off": 0.35, "price": 55000, "rent": 400, "blurb": "Gold-ish watches by the crate."},
	"pharmacy": {"name": "Pharmacist on the payroll", "good": "pills", "off": 0.30, "price": 120000, "rent": 800, "blurb": "Pills cost 30% less, and nobody counts the bottles."},
	"docks": {"name": "Dock foreman", "good": "powder", "off": 0.25, "price": 160000, "rent": 1100, "blurb": "A friend at the dock. The powder comes in cheaper."},
}
const LISTING_NAMES := [
	"Condemned brownstone", "Vacant corner store", "Walk-up with a leaky roof", "Closed-down bowling alley", "Three-flat with a bad boiler",
	"Old tailor's shop", "Burned-out diner", "Row house, one careful owner (deceased)", "Boarded-up movie theater", "Bait shop with no water",
]


static func st(b: Dictionary) -> Dictionary:
	if not b.has("fx"):
		b.fx = {"fronts": {}, "dirty": 0, "scr": 0.0, "push": 1, "evade": false, "week_clean": 0, "week_washed": 0, "week_fees": 0,
			"officials": {}, "lawyer": 0, "acct": 0, "cases": [], "raids_seen": 0, "sources": [], "props": [], "listings": [],
			"pending": {}, "grudge": {}, "strength": {}, "insured": false, "log": [], "done": {}, "total_washed": 0, "cd": {},
			"infl": 1.0, "mayor": {"name": "Mayor Hal Brewster", "kind": "incumbent", "strict": 1.0, "tax": 1.0}, "election": {}, "favors": 0, "hostile": -1}
	return b.fx


## Inflation: costs creep 1% a week (CityHall.week), so a pile of cash loses value.
static func px(b: Dictionary, n: int) -> int:
	return roundi(float(n) * float(st(b).get("infl", 1.0)))


static func log_line(b: Dictionary, text: String) -> void:
	var s := st(b)
	s.log.append(text)
	s.log = s.log.slice(-8)


static func owned(b: Dictionary) -> Array:
	return st(b).fronts.keys()


static func lvl(b: Dictionary, id: String) -> int:
	return int(st(b).fronts.get(id, {}).get("lvl", 0))


static func open(b: Dictionary, id: String, game: Node) -> bool:
	var f: Dictionary = st(b).fronts.get(id, {})
	return not f.is_empty() and int(f.get("shut", -1)) < game.day


## Washing room per day across open fronts: cap * (1 + 0.6 per upgrade).
static func cap_of(b: Dictionary, id: String) -> int:
	var base: int = int(FRONTS[id].cap)
	var m := 1.0 + 0.6 * float(lvl(b, id) - 1)
	m *= 1.0 + Legal.cap_bonus(b)
	return roundi(base * m)


static func daily_cap(b: Dictionary, game: Node) -> int:
	var n := 0
	for id in owned(b):
		if open(b, id, game):
			n += cap_of(b, id)
	return n + Finance.extra_cap(b) + Tower.wash_cap(b) + external_cap(b)


## Other systems (the nightclubs) register washing room here: set_external_wash(b, "club_velvet", 3000) each day or
## when it changes (0 removes it). Washing, fees and scrutiny then work as for any front. add_scrutiny(b, 1.5) lets
## them push the shared Fronts & Law scrutiny meter (e.g. washing over the till's capacity).
static func set_external_wash(b: Dictionary, id: String, cap: int) -> void:
	var s := st(b)
	if not s.has("ext"):
		s.ext = {}
	if cap <= 0:
		s.ext.erase(id)
	else:
		s.ext[id] = cap


static func external_cap(b: Dictionary) -> int:
	var n := 0
	for v in st(b).get("ext", {}).values():
		n += int(v)
	return n


static func add_scrutiny(b: Dictionary, amount: float) -> void:
	st(b).scr = clampf(float(st(b).scr) + amount, 0.0, 100.0)


static func income_of(b: Dictionary, id: String) -> int:
	return roundi(float(FRONTS[id].inc) * (1.0 + 0.7 * float(lvl(b, id) - 1)) * float(st(b).infl) * (1.0 + Legal.income_bonus(b)))


static func rent_of(b: Dictionary, id: String) -> int:
	var f: Dictionary = st(b).fronts[id]
	return 0 if f.get("bld", false) else px(b, int(FRONTS[id].rent) * lvl(b, id))


static func upgrade_cost(b: Dictionary, id: String) -> int:
	return px(b, roundi(float(FRONTS[id].price) * 0.6 * lvl(b, id)))


static func front_price(b: Dictionary, id: String) -> int:
	return px(b, int(FRONTS[id].price))


static func building_cost(b: Dictionary, id: String) -> int:
	return px(b, int(FRONTS[id].price) * 2)


static func push_word(p: int) -> String:
	return ["Careful (60%)", "Steady (100%)", "Greedy (140%, scrutiny rises)"][clampi(p, 0, 2)]


static func push_mult(p: int) -> float:
	return [0.6, 1.0, 1.4][clampi(p, 0, 2)]


# ---------- buying and improving ----------

static func buy(b: Dictionary, game: Node, id: String, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	if s.fronts.has(id):
		return "You already run one of those."
	var f: Dictionary = FRONTS[id]
	var price := front_price(b, id)
	if game.money < price:
		return "A %s costs $%s." % [f.name.to_lower(), Retro.fmt(int(price))]
	if s.fronts.size() >= 5:
		return "Five fronts is plenty. More and the books stop making sense."
	game._cash(-price, "Opened: " + f.name)
	var nm: String = f.names[rng.randi() % f.names.size()]
	s.fronts[id] = {"lvl": 1, "name": nm, "shut": -1, "bld": false, "guard": false, "bought": game.day, "kind": id}
	Audio.upgrade()
	log_line(b, "Day %d: opened %s." % [game.day, nm])
	game.remember("Opened %s, a %s." % [nm, f.name.to_lower()])
	return "You open \"%s\", a %s. It can wash $%s a day. Rent $%s a week. Open the ribbon yourself, with the crew in the front row." % [nm, f.name.to_lower(), Retro.fmt(int(cap_of(b, id))), Retro.fmt(int(rent_of(b, id)))]


static func upgrade(b: Dictionary, game: Node, id: String) -> String:
	if not st(b).fronts.has(id):
		return "You don't own that."
	var f: Dictionary = st(b).fronts[id]
	if int(f.lvl) >= MAX_LVL:
		return "%s is as grand as it gets." % f.name
	var cost := upgrade_cost(b, id)
	if game.money < cost:
		return "The upgrade costs $%s." % Retro.fmt(int(cost))
	game._cash(-cost, "Upgraded " + f.name)
	f.lvl = int(f.lvl) + 1
	Audio.upgrade()
	return "%s gets a remodel (level %d): washes $%s a day, earns $%s a day honestly." % [f.name, int(f.lvl), Retro.fmt(int(cap_of(b, id))), Retro.fmt(int(income_of(b, id)))]


static func rename(b: Dictionary, id: String, rng: RandomNumberGenerator) -> String:
	if not st(b).fronts.has(id):
		return "You don't own that."
	var f: Dictionary = st(b).fronts[id]
	var opts: Array = FRONTS[id].names.filter(func(n): return n != f.name)
	f.name = opts[rng.randi() % opts.size()]
	return "New sign goes up: \"%s\"." % f.name


static func buy_building(b: Dictionary, game: Node, id: String) -> String:
	if not st(b).fronts.has(id):
		return "You don't own that."
	var f: Dictionary = st(b).fronts[id]
	if f.bld:
		return "You already own the walls."
	var c := building_cost(b, id)
	if game.money < c:
		return "The building costs $%s." % Retro.fmt(int(c))
	game._cash(-c, "Bought the building: " + f.name)
	f.bld = true
	return "You buy the building under %s. No more rent, and nobody can raise it on you." % f.name


static func hire_guard(b: Dictionary, game: Node, id: String) -> String:
	if not st(b).fronts.has(id):
		return "You don't own that."
	var f: Dictionary = st(b).fronts[id]
	if f.guard:
		return "Already guarded."
	if game.money < GUARD_PRICE:
		return "Night guards cost $%s." % Retro.fmt(int(GUARD_PRICE))
	game._cash(-GUARD_PRICE, "Guards for " + f.name)
	f.guard = true
	return "Two big guys with folding chairs now sit outside %s. Arson and shakedowns are much less likely." % f.name


static func insure(b: Dictionary, game: Node) -> String:
	var s := st(b)
	s.insured = not s.insured
	return "Insurance on every front: %s. ($%s a week, repairs mostly covered.)" % ["ON" if s.insured else "OFF", Retro.fmt(int(INSURANCE_WEEK))]


static func sell(b: Dictionary, game: Node, id: String) -> String:
	var s := st(b)
	if not s.fronts.has(id):
		return "You don't own that."
	var f: Dictionary = s.fronts[id]
	var worth := roundi(float(FRONTS[id].price) * (0.5 + 0.25 * lvl(b, id)) + (building_cost(b, id) * 0.4 if f.bld else 0.0))
	game._cash(worth, "Sold: " + f.name)
	s.fronts.erase(id)
	return "You sell %s for $%s. Somebody else can wash their money there now." % [f.name, Retro.fmt(int(worth))]


# ---------- supply sources ----------

static func has_source(b: Dictionary, id: String) -> bool:
	return id in st(b).sources


static func buy_source(b: Dictionary, game: Node, id: String) -> String:
	var s := st(b)
	if id in s.sources:
		return "Already yours."
	var o: Dictionary = SOURCES[id]
	var price := px(b, int(o.price))
	if game.money < price:
		return "%s costs $%s." % [o.name, Retro.fmt(int(price))]
	game._cash(-price, "Bought: " + o.name)
	s.sources.append(id)
	Audio.upgrade()
	return "%s is yours. %s Rent $%s a week." % [o.name, o.blurb, Retro.fmt(int(o.rent))]


## Discount on buy cost for good g from all sources and the freight company. Returns a multiplier.
static func buy_mult(b: Dictionary, g: String) -> float:
	var m := 1.0
	for id in st(b).sources:
		if SOURCES[id].good == g and int(st(b).cd.get(id, -1)) < 0:
			m -= float(SOURCES[id].off)
	if lvl(b, "freight") > 0:
		m -= float(FRONTS.freight.buy)
	return maxf(0.3, m)


# ---------- daily ----------

static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	var out: Array = []
	# 1. what you earned today is "unexplained" until washed
	var today: int = int(b.get("today", {}).get("in", 0))
	s.dirty = int(s.dirty) + maxi(0, today)
	# source cooldowns (seized / burned) tick down
	for k in s.cd.keys():
		s.cd[k] = int(s.cd[k]) - 1
		if int(s.cd[k]) < 0:
			s.cd.erase(k)
	# 2. honest income and perks
	var honest := 0
	var scr := -1.0 - Legal.scr_relief(b) - Tower.scr_relief(b)
	var heat_pr := 0.0
	for id in owned(b):
		var f: Dictionary = s.fronts[id]
		if not open(b, id, game):
			continue
		var inc := roundi(float(income_of(b, id)) * rng.randf_range(0.7, 1.3) * (1.0 + 0.08 * float(Turf.yours(b).size())) * (1.0 + Staff.inc_bonus(f)))
		honest += inc
		var d: Dictionary = FRONTS[id]
		scr += float(d.get("scr", 0.0)) - 0.6 * float(Finance.shells(b)) / maxf(1.0, float(s.fronts.size())) # shells muddy the paper trail
		heat_pr += float(d.get("heat", 0.0))
		if d.has("case"):
			HeatCase.add(b, float(d.case))
		if d.has("rep"):
			for dd in Business.MARKETS:
				if Turf.owner(b, dd) == "you":
					b.rep[dd] = minf(100.0, float(b.rep[dd]) + float(d.rep))
	honest = mini(honest, PerroBiz.room(b)) # Santo Perro story days cap what the business pays
	PerroBiz.spend_room(b, honest)
	if honest > 0:
		game._cash(honest, "Honest income from the fronts")
		s.week_clean = int(s.week_clean) + honest
		out.append("Your fronts earned $%s honestly." % Retro.fmt(int(honest)))
	b.heat = float(b.heat) + heat_pr
	# 3. laundering
	var cap := daily_cap(b, game)
	var want := roundi(cap * push_mult(int(s.push)))
	var washed := mini(int(s.dirty), want)
	if washed > 0:
		var fee := roundi(washed * Legal.fee_rate(b))
		var shell_part := clampi(washed - (cap - Finance.extra_cap(b) - Tower.wash_cap(b) - external_cap(b)), 0, Finance.extra_cap(b))
		fee += roundi(shell_part * maxf(0.0, Finance.SHELL_FEE - Legal.fee_rate(b))) # paper washing costs more
		s.dirty = int(s.dirty) - washed
		s.week_washed = int(s.week_washed) + washed
		s.total_washed = int(s.total_washed) + washed
		s.week_fees = int(s.week_fees) + fee
		if fee > 0:
			game._cash(-fee, "Laundering costs")
		b.heat = maxf(0.0, float(b.heat) - float(washed) / 150.0)
		out.append("Washed $%s through your fronts (cost $%s)." % [Retro.fmt(int(washed)), Retro.fmt(int(fee))])
		if int(s.push) == 2 and washed > cap:
			scr += 2.5
		if int(s.push) == 0:
			scr -= 0.5
	# 4. the pile. Until you own a front there is nobody to ask questions, so no scrutiny or robbery yet.
	var pile: int = int(s.dirty)
	if s.fronts.is_empty():
		s.dirty = mini(pile, 2000000)
		return "\n".join(out)
	scr += minf(3.0, float(pile) / 6000.0)
	if cap == 0 and pile > 15000:
		scr += 1.0
	s.scr = clampf(float(s.scr) + scr, 0.0, 100.0)
	if pile >= PILE_ROBBERY and not HeatCase.has(b, "safe") and rng.randf() < 0.09:
		var lost := roundi(pile * rng.randf_range(0.15, 0.3))
		s.dirty = pile - lost
		game._cash(-mini(lost, game.money), "Dirty cash stolen")
		out.append("ROBBED: somebody found the shoebox of cash behind the water heater and took $%s. A fireproof safe (Heat & hideout) would have saved it." % Retro.fmt(int(lost)))
	# 5. officials, court, events, rival retaliation, realty
	var ch := CityHall.end_day(b, game, rng)
	if ch != "":
		out.append(ch)
	var l := Legal.end_day(b, game, rng)
	if l != "":
		out.append(l)
	var e := "" if PerroBiz.quiet(b) else FxEvents.roll(b, game, rng)
	if e != "":
		out.append(e)
	for part in [Politics.end_day(b, game, rng), Tower.end_day(b, game, rng), Staff.end_day(b, game, rng), Finance.end_day(b, game, rng), Trade.end_day(b, game, rng)]:
		if part != "":
			out.append(part)
	var r := "" if PerroBiz.calm(b) else Sabotage.end_day(b, game, rng)
	if r != "":
		out.append(r)
	if float(s.scr) >= AUDIT_AT and s.pending.is_empty() and not PerroBiz.quiet(b):
		out.append(FxEvents.start(b, game, "audit", ""))
	if not s.pending.is_empty():
		out.append("You have a decision waiting in Fronts & Law.")
	return "\n".join(out)


# ---------- weekly ----------

static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	var lines: Array = []
	for id in owned(b):
		var r := rent_of(b, id)
		if r > 0:
			lines.append(["Rent: " + s.fronts[id].name, r])
	for id in s.sources:
		lines.append(["Source: " + SOURCES[id].name, px(b, int(SOURCES[id].rent))])
	if s.insured and not s.fronts.is_empty():
		lines.append(["Insurance", px(b, INSURANCE_WEEK)])
	for gl in s.fronts.values().filter(func(f): return f.guard):
		lines.append(["Guards: " + gl.name, px(b, 700)])
	# officials, lawyer and accountant are billed in Business.week through Payoffs.ledger_lines
	lines.append_array(Finance.week_lines(b))
	lines.append_array(Trade.week_lines(b))
	lines.append_array(Staff.week_lines(b))
	var tax := Legal.tax_line(b, rng)
	if not tax.is_empty():
		lines.append(tax)
	var total := 0
	for l in lines:
		total += int(l[1])
	var msg := ""
	var paid: bool = game.money >= total
	if total > 0:
		var pay := mini(total, game.money)
		game._cash(-pay, "Weekly front, retainers and taxes")
		msg = "Fronts and law: $%s out this week." % Retro.fmt(int(total))
		if pay < total:
			msg += " You couldn't cover all of it: the staff are grumbling."
		b.ledger.append_array(lines)
	msg += Legal.week(b, game, rng)
	msg += CityHall.week(b, game)
	msg += Finance.week(b, game)
	msg += Tower.week(b, game)
	msg += Politics.week(b, game, rng)
	msg += Staff.week(b, game, paid)
	msg += _realty_week(b, game, rng)
	s.week_clean = 0
	s.week_washed = 0
	s.week_fees = 0
	return msg


# ---------- realty ----------

static func _roll_listings(b: Dictionary, rng: RandomNumberGenerator) -> void:
	var s := st(b)
	s.listings = []
	for i in 3:
		var base := rng.randi_range(2, 14) * 100000
		var d: String = Business.MARKETS[rng.randi() % Business.MARKETS.size()]
		s.listings.append({"name": LISTING_NAMES[rng.randi() % LISTING_NAMES.size()], "d": d, "price": base, "value": roundi(base * rng.randf_range(0.85, 1.05))})


static func buy_prop(b: Dictionary, game: Node, i: int) -> String:
	var s := st(b)
	if i >= s.listings.size():
		return ""
	if s.props.size() >= 6:
		return "Six buildings is your limit. Sell one first."
	var p: Dictionary = s.listings[i]
	if game.money < int(p.price):
		return "That one costs $%s." % Retro.fmt(int(p.price))
	game._cash(-int(p.price), "Bought: " + p.name)
	s.listings.remove_at(i)
	s.props.append({"name": p.name, "d": p.d, "paid": int(p.price), "value": int(p.value), "reno": 0, "rented": false})
	return "You buy the %s in %s for $%s. Appraised at $%s." % [p.name.to_lower(), Business.mname(p.d), Retro.fmt(int(p.price)), Retro.fmt(int(p.value))]


static func renovate(b: Dictionary, game: Node, i: int) -> String:
	if i < 0 or i >= st(b).props.size():
		return ""
	var p: Dictionary = st(b).props[i]
	if int(p.reno) >= 2:
		return "It's as nice as that neighborhood allows."
	var cost := roundi(int(p.paid) * 0.25)
	if game.money < cost:
		return "Renovation costs $%s." % Retro.fmt(int(cost))
	game._cash(-cost, "Renovated " + p.name)
	p.reno = int(p.reno) + 1
	p.value = roundi(int(p.value) * RENO_GAIN)
	return "Contractors (cousins of cousins) fix up the %s. Appraisal: $%s." % [p.name.to_lower(), Retro.fmt(int(p.value))]


static func toggle_rent(b: Dictionary, i: int) -> String:
	if i < 0 or i >= st(b).props.size():
		return ""
	var p: Dictionary = st(b).props[i]
	p.rented = not p.rented
	return "%s: %s." % [p.name, "rented to tenants (about $%d a week, clean)" % roundi(int(p.value) * 0.005) if p.rented else "empty again"]


static func sell_prop(b: Dictionary, game: Node, i: int) -> String:
	if i < 0 or i >= st(b).props.size():
		return ""
	var s := st(b)
	var p: Dictionary = s.props[i]
	var net := roundi(int(p.value) * (1.0 - SALE_FEE))
	game._cash(net, "Sold: " + p.name)
	s.props.remove_at(i)
	# selling real estate is a legitimate source of money: it can explain some dirty cash
	var explained := mini(int(s.dirty), net / 2)
	s.dirty = int(s.dirty) - explained
	return "Sold the %s for $%s (8%% agent and closing fees). Real estate gains explain $%s of your cash on paper." % [p.name.to_lower(), Retro.fmt(int(net)), Retro.fmt(int(explained))]


static func _realty_week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	_roll_listings(b, rng)
	var out := ""
	var rent_total := 0
	for p in s.props:
		var drift := rng.randf_range(-0.06, 0.05) + (0.01 if Turf.owner(b, p.d) == "you" else 0.0) + Legal.value_bonus(b)
		p.value = roundi(int(p.value) * (1.0 + drift))
		if p.rented:
			rent_total += roundi(int(p.value) * 0.005)
	if rent_total > 0:
		game._cash(rent_total, "Rent from your tenants")
		out = "\nTenants paid $%s in rent (all clean)." % Retro.fmt(int(rent_total))
	return out
