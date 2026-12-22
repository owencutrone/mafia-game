class_name FrontsPanel
extends RefCounted
## "Fronts & Law" tab of the business panel. Rules: scripts/world/fronts.gd, legal.gd, sabotage.gd, fx_events.gd.
## Sub-tabs: Fronts, Laundering, Law, Property, Rivals.

const SUBS := [["fronts", "My fronts"], ["wash", "Laundering"], ["law", "Law & officials"], ["prop", "Property & supply"], ["rival", "Rivals & extras"]]


static func _line(col: Control, t: String, size := 15, color := Retro.EDGE) -> void:
	var l := Retro.label(t, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(720, 0)
	col.add_child(l)


static func build(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var s := Fronts.st(b)
	var scr := roundi(float(s.scr))
	col.add_child(Retro.chips([
		["DIRTY CASH", "$" + Retro.fmt(int(s.dirty)), Retro.HOT if int(s.dirty) >= Fronts.PILE_ROBBERY else Color("b8801c")],
		["WASH / DAY", "$" + Retro.fmt(Fronts.daily_cap(b, Game)), Color("3d5a7a")],
		["SCRUTINY", "%d%%" % scr, Retro.HOT if scr >= 55 else (Color("b8801c") if scr >= 30 else Color("3d7a4a"))]]))
	_line(col, "Dirty cash is money you can't explain. Fronts wash it a day at a time. A big pile or a high scrutiny brings the taxman at 70%. Your honest income and every real-world move you'd make is below.", 14, Retro.DIM)
	var e := FxEvents.pending(b)
	if not e.is_empty():
		col.add_child(Retro.banner("DECISION: " + e.title, Retro.HOT, 18))
		_line(col, e.text, 15)
		var row := HFlowContainer.new()
		col.add_child(row)
		for i in e.opts.size():
			var ii: int = i
			p._btn(row, e.opts[i].t, func(): p.msg = FxEvents.decide(b, Game, ii, rng), 330)
	var tabs := HFlowContainer.new()
	col.add_child(tabs)
	for t in SUBS:
		var tid: String = t[0]
		p._btn(tabs, ("> " if p.fsub == tid else "") + t[1], func(): p.fsub = tid; p.msg = "", 180)
	match p.fsub:
		"fronts":
			_fronts(p, col, b, rng)
		"wash":
			_wash(p, col, b)
		"law":
			_law(p, col, b, rng)
		"prop":
			_prop(p, col, b, rng)
		"rival":
			_rival(p, col, b, rng)
	if not s.log.is_empty():
		col.add_child(Retro.section("Recent"))
		for l in s.log.slice(-4):
			_line(col, l, 13, Retro.DIM)


static func _fronts(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var s := Fronts.st(b)
	if s.fronts.is_empty():
		_line(col, "No fronts yet. A front is a real business with real customers. It earns honestly, and it explains your cash.", 15)
	for id in s.fronts:
		var f: Dictionary = s.fronts[id]
		var fid: String = id
		var shut: bool = not Fronts.open(b, fid, Game)
		col.add_child(Retro.section("%s (%s, level %d)%s" % [f.name, Fronts.FRONTS[id].name.to_lower(), int(f.lvl), "  [CLOSED for repairs]" if shut else ""]))
		_line(col, "Washes $%d/day, earns $%d/day honestly, rent $%d/week%s. %s" % [Fronts.cap_of(b, fid), Fronts.income_of(b, fid), Fronts.rent_of(b, fid), " (you own the building)" if f.bld else "", Fronts.FRONTS[id].perk], 14)
		var row := HFlowContainer.new()
		col.add_child(row)
		if int(f.lvl) < Fronts.MAX_LVL:
			p._btn(row, "Remodel $%d" % Fronts.upgrade_cost(b, fid), func(): p.msg = Fronts.upgrade(b, Game, fid), 190)
		if not f.bld:
			p._btn(row, "Buy building $%d" % Fronts.building_cost(b, fid), func(): p.msg = Fronts.buy_building(b, Game, fid), 230)
		if not f.guard:
			p._btn(row, "Guards $%d" % Fronts.GUARD_PRICE, func(): p.msg = Fronts.hire_guard(b, Game, fid), 150, "Stops most firebombs and shakedowns.")
		p._btn(row, "New sign", func(): p.msg = Fronts.rename(b, fid, rng), 130)
		p._btn(row, "Sell", func(): p.msg = Fronts.sell(b, Game, fid), 100)
	col.add_child(Retro.section("Open a new front (max 5)"))
	for id in Fronts.FRONTS:
		if s.fronts.has(id):
			continue
		var d: Dictionary = Fronts.FRONTS[id]
		var fid2: String = id
		p._btn(col, "%s: $%d. Washes $%d/day. %s" % [d.name, Fronts.front_price(b, id), int(d.cap), d.perk], func(): p.msg = Fronts.buy(b, Game, fid2, rng), 740)


static func _wash(p, col: VBoxContainer, b: Dictionary) -> void:
	var s := Fronts.st(b)
	var ac: Dictionary = Legal.ACCOUNTANTS[int(s.acct)]
	col.add_child(Retro.section("How hard to push"))
	_line(col, "Pushing means more washed a day, but over 100% invites questions. Carefully lowers scrutiny. Fee: %d%% with %s." % [roundi(float(ac.fee) * 100), ac.name], 14)
	var row := HFlowContainer.new()
	col.add_child(row)
	for i in 3:
		var ii: int = i
		p._btn(row, ("> " if int(s.push) == i else "") + Fronts.push_word(i), func(): s.push = ii; p.msg = "Laundering: " + Fronts.push_word(ii), 300)
	col.add_child(Retro.section("This week"))
	_line(col, "Washed: $%d   Fees: $%d   Honest income: $%d   Total washed ever: $%d" % [int(s.week_washed), int(s.week_fees), int(s.week_clean), int(s.total_washed)], 15)
	col.add_child(Retro.section("Accountant"))
	for i in Legal.ACCOUNTANTS.size():
		var a: Dictionary = Legal.ACCOUNTANTS[i]
		var ii: int = i
		p._btn(col, "%s%s: $%d/wk, fee %d%%, tax %d%%" % ["> " if int(s.acct) == i else "", a.name, int(a.week), roundi(float(a.fee) * 100), roundi(float(a.tax) * 100)], func(): p.msg = Legal.hire_accountant(b, Game, ii), 740)
	col.add_child(Retro.section("Taxes"))
	p._btn(col, "Tax plan: " + ("hide half the income (risky)" if s.evade else "pay what's due"), func(): p.msg = Legal.toggle_evade(b), 420, "Hiding income saves 60% of the tax but raises scrutiny each week.")
	p._btn(col, "Insurance: %s ($%d/wk)" % ["ON" if s.insured else "OFF", Fronts.INSURANCE_WEEK], func(): p.msg = Fronts.insure(b, Game), 360, "Covers most repairs after an attack or a fire. Required for insurance fraud.")


static func _law(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var s := Fronts.st(b)
	col.add_child(Retro.section("City Hall"))
	var m := CityHall.mayor(b)
	_line(col, "%s: cops are %s, taxes x%.2f. Prices up %d%% since you started. Next election in %d days. Favors owed: %d." % [m.name, CityHall.strict_word(b).to_lower(), CityHall.tax_mult(b), roundi((float(s.infl) - 1.0) * 100.0), CityHall.days_to_election(Game), int(s.favors)], 14)
	var cands := CityHall.candidates(b, Game, rng)
	for ci in cands.size():
		var cd: Dictionary = cands[ci]
		var cc: int = ci
		_line(col, "Running: %s, %s. %s (%s)" % [cd.name, cd.kind, cd.line, CityHall.odds_word(b, ci)], 14)
		var cr := HFlowContainer.new()
		col.add_child(cr)
		for ti in CityHall.TIERS.size():
			var tt: int = ti
			p._btn(cr, "Donate $%d" % Fronts.px(b, CityHall.TIERS[ti]), func(): p.msg = CityHall.back(b, Game, cc, tt, rng), 180)
	if int(s.favors) > 0:
		p._btn(col, "Call in a favor at City Hall", func(): p.msg = CityHall.favor(b, Game), 330)
	col.add_child(Retro.section("Court"))
	if s.cases.is_empty():
		_line(col, "No charges. Keep it that way.", 15, Retro.DIM)
	for ci in s.cases.size():
		var c: Dictionary = s.cases[ci]
		var cc: int = ci
		_line(col, "CASE: %s. Severity %d. Trial day %d. %s." % [c.title, int(c.sev), int(c.due), Legal.odds_word(Legal.win_chance(b, c))], 15, Retro.HOT)
		var row := HFlowContainer.new()
		col.add_child(row)
		p._btn(row, "Bribe the judge", func(): p.msg = Legal.act(b, Game, cc, "bribe", rng), 190)
		p._btn(row, "Lose a witness", func(): p.msg = Legal.act(b, Game, cc, "witness", rng, p._man()), 190, "Your man leans on her. Risky, loud.")
		p._btn(row, "Lose evidence", func(): p.msg = Legal.act(b, Game, cc, "evidence", rng), 190)
		p._btn(row, "Plead out", func(): p.msg = Legal.act(b, Game, cc, "plead", rng), 150)
		p._btn(row, "Skip bail", func(): p.msg = Legal.act(b, Game, cc, "skip", rng), 150)
	col.add_child(Retro.section("Lawyer"))
	for i in Legal.LAWYERS.size():
		var l: Dictionary = Legal.LAWYERS[i]
		var ii: int = i
		p._btn(col, "%s%s: $%d/wk, +%d%% in court" % ["> " if int(s.lawyer) == i else "", l.name, int(l.week), roundi(float(l.win) * 100)], func(): p.msg = Legal.hire_lawyer(b, Game, ii), 740)
	col.add_child(Retro.section("Officials on the payroll"))
	_line(col, "Weekly envelope. Prices creep up. Any of them could be wearing a wire.", 14, Retro.DIM)
	for id in Legal.OFFICIALS:
		var o: Dictionary = Legal.OFFICIALS[id]
		var oid: String = id
		if Legal.official(b, id):
			p._btn(col, "%s ($%d/wk): %s [drop]" % [o.name, Legal.official_cost(b, id), o.tip], func(): p.msg = Legal.drop(b, oid), 740)
		else:
			p._btn(col, "Bribe %s, %s: $%d up front, $%d/wk. %s" % [o.name, o.job, int(o.week) * Legal.FIRST_ENVELOPE_WEEKS, int(o.week), o.tip], func(): p.msg = Legal.bribe(b, Game, oid), 740)


static func _prop(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var s := Fronts.st(b)
	col.add_child(Retro.section("Buildings you own (max 6)"))
	if s.props.is_empty():
		_line(col, "None. Buy, fix up, rent out or flip. Prices move with the neighborhood, your turf and the alderman.", 14, Retro.DIM)
	for i in s.props.size():
		var pr: Dictionary = s.props[i]
		var ii: int = i
		_line(col, "%s in %s: paid $%d, worth $%d%s" % [pr.name, Business.MARKET_NAMES[pr.d], int(pr.paid), int(pr.value), ", rented" if pr.rented else ""], 15)
		var row := HFlowContainer.new()
		col.add_child(row)
		if int(pr.reno) < 2:
			p._btn(row, "Renovate $%d" % roundi(int(pr.paid) * 0.25), func(): p.msg = Fronts.renovate(b, Game, ii), 200)
		p._btn(row, "Tenants on/off", func(): p.msg = Fronts.toggle_rent(b, ii), 180)
		p._btn(row, "Sell", func(): p.msg = Fronts.sell_prop(b, Game, ii), 110)
	col.add_child(Retro.section("For sale this week"))
	if s.listings.is_empty():
		_line(col, "Listings appear every Sunday.", 14, Retro.DIM)
	for i in s.listings.size():
		var l: Dictionary = s.listings[i]
		var ii: int = i
		p._btn(col, "%s in %s: $%d (appraised $%d)" % [l.name, Business.MARKET_NAMES[l.d], int(l.price), int(l.value)], func(): p.msg = Fronts.buy_prop(b, Game, ii), 740)
	col.add_child(Retro.section("Own the supply"))
	_line(col, "Sources make a good cheaper for good. The cops and rivals can still shut them for a few days.", 14, Retro.DIM)
	for id in Fronts.SOURCES:
		var o: Dictionary = Fronts.SOURCES[id]
		var oid: String = id
		if Fronts.has_source(b, id):
			var cd: int = int(s.cd.get(id, -1))
			_line(col, "Have: %s. %s%s" % [o.name, o.blurb, "  [SHUT %d more days]" % (cd + 1) if cd >= 0 else ""], 14, Retro.DIM)
		else:
			p._btn(col, "%s: $%d, rent $%d/wk. %s" % [o.name, Fronts.px(b, int(o.price)), Fronts.px(b, int(o.rent)), o.blurb], func(): p.msg = Fronts.buy_source(b, Game, oid), 740)


static func _rival(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var s := Fronts.st(b)
	col.add_child(Retro.section("Hurt a rival"))
	_line(col, "Every move has a chance of being traced. A traced rival hits your fronts back. At Crumbling you can buy a front off them at half price.", 14, Retro.DIM)
	var man: String = p._man()
	for g in Sabotage.rivals(Game):
		var gg: String = g
		var nm: String = Game.FACTIONS[g].name.trim_prefix("The ")
		col.add_child(Retro.label("%s: %s%s" % [nm, Sabotage.strength_word(Sabotage.strength(b, g)), "   (they're mad at you)" if Sabotage.grudge(b, g) >= 30.0 else ""], 16, Retro.HOT if Sabotage.grudge(b, g) >= 30.0 else Retro.EDGE))
		var row := HFlowContainer.new()
		col.add_child(row)
		for k in Sabotage.ACTIONS:
			var a: Dictionary = Sabotage.ACTIONS[k]
			var kk: String = k
			var risk := Sabotage.risk_word(Game, k, man)
			p._btn(row, "%s%s" % [a.name, " ($%d)" % int(a.cost) if int(a.cost) > 0 else ""], func(): p.msg = Sabotage.act(b, Game, gg, kk, man, rng), 360, "%s Risk: %s." % [a.blurb, risk])
		if Sabotage.strength(b, g) <= Sabotage.BUYOUT_AT:
			p._btn(row, "Buy out their front (half price)", func(): p.msg = Sabotage.buyout(b, Game, gg, rng), 300)
	col.add_child(Retro.section("Extras"))
	for id in s.fronts:
		var fid: String = id
		var row2 := HFlowContainer.new()
		col.add_child(row2)
		row2.add_child(Retro.row_label(s.fronts[id].name, 15, 200))
		p._btn(row2, "Throw a party $1500", func(): p.msg = Sabotage.party(b, Game, fid), 230, "Respect, reputation and scrutiny.")
		p._btn(row2, "Burn it for the insurance", func(): p.msg = Sabotage.torch(b, Game, fid, rng), 270, "Illegal. Needs insurance on. 35% you get caught.")
