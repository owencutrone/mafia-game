class_name FrontsPanel
extends RefCounted
## "Fronts & Law" tab of the business panel. Rules: scripts/world/fronts.gd, legal.gd, sabotage.gd, fx_events.gd.
## Sub-tabs: Fronts, Laundering, Law, Property, Rivals.

const SUBS := [["fronts", "My fronts"], ["wash", "Laundering"], ["law", "Law & officials"], ["prop", "Property & supply"], ["money", "Shells, offshore & stocks"], ["trade", "Trucks & imports"], ["tower", "Skyscraper"], ["politics", "Politics"], ["rival", "Rivals & extras"], ["back", "Back room"]]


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
		if tid == "tower" and not Tower.offered(b, Game):
			continue
		if tid == "back" and not Backroom.offered(b):
			continue
		if tid == "politics" and not Politics.offered(b, Game):
			continue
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
		"money":
			_money(p, col, b, rng)
		"trade":
			_trade(p, col, b)
		"tower":
			_tower(p, col, b, rng)
		"politics":
			_politics(p, col, b, rng)
		"rival":
			_rival(p, col, b, rng)
		"back":
			BackroomPanel.build(p, col, b, rng)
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
		BizPic.row(col, str(f.kind), "Level %d %s" % [int(f.lvl), Fronts.FRONTS[id].name.to_lower()], 14, Retro.DIM, 48, not shut)
		_line(col, "Washes $%s/day, earns $%s/day honestly, rent $%s/week%s. %s" % [Retro.fmt(int(Fronts.cap_of(b, fid))), Retro.fmt(int(Fronts.income_of(b, fid))), Retro.fmt(int(Fronts.rent_of(b, fid))), " (you own the building)" if f.bld else "", Fronts.FRONTS[id].perk], 14)
		var row := HFlowContainer.new()
		col.add_child(row)
		if int(f.lvl) < Fronts.MAX_LVL:
			p._btn(row, "Remodel $%s" % Retro.fmt(int(Fronts.upgrade_cost(b, fid))), func(): p.msg = Fronts.upgrade(b, Game, fid), 190)
		if not f.bld:
			p._btn(row, "Buy building $%s" % Retro.fmt(int(Fronts.building_cost(b, fid))), func(): p.msg = Fronts.buy_building(b, Game, fid), 230)
		if not f.guard:
			p._btn(row, "Guards $%s" % Retro.fmt(int(Fronts.GUARD_PRICE)), func(): p.msg = Fronts.hire_guard(b, Game, fid), 150, "Stops most firebombs and shakedowns.")
		p._btn(row, "New sign", func(): p.msg = Fronts.rename(b, fid, rng), 130)
		p._btn(row, "Sell", func(): p.msg = Fronts.sell(b, Game, fid), 100)
		var srow := HFlowContainer.new()
		col.add_child(srow)
		for role in Staff.ROLES:
			var rr: String = role
			if Staff.has_role(f, rr):
				for st in f.staff:
					if st.role == rr:
						p._btn(srow, "%s %s: %s (chat)" % [Staff.ROLES[rr].name, st.name, Staff.mood_word(float(st.mood))], func(): p.msg = Staff.chat(b, Game, fid, rr), 330, "Talk to him: mood +15, once a day.")
				p._btn(srow, "Fire", func(): p.msg = Staff.fire(b, fid, rr), 90)
			else:
				p._btn(srow, "Hire %s ($%s/wk)" % [Staff.ROLES[rr].name.to_lower(), Retro.fmt(int(Fronts.px(b, int(Staff.ROLES[rr].wage))))], func(): p.msg = Staff.hire(b, Game, fid, rr, rng), 250, Staff.ROLES[rr].blurb)
		for ri in Staff.regulars(f).size():
			var r: Dictionary = f.regs[ri]
			var rii: int = ri
			var d: Array = Staff.REGULARS[f.kind][int(r.i)]
			p._btn(srow, "Regular: %s (%s)" % [d[0], {"gift": "tips you", "alibi": "vouches for you", "gossip": "hears things"}[d[2]]], func(): p.msg = Staff.chat_regular(b, Game, fid, rii), 420, d[1])
	col.add_child(Retro.section("Open a new front (max 5)"))
	for id in Fronts.FRONTS:
		if s.fronts.has(id) or id == "nightclub":
			continue # real nightclubs live in the Nightlife tab (nightclub.gd)
		var d: Dictionary = Fronts.FRONTS[id]
		var fid2: String = id
		p._btn(col, "%s: $%s. Washes $%s/day. %s" % [d.name, Retro.fmt(int(Fronts.front_price(b, id))), Retro.fmt(int(d.cap)), d.perk], func(): p.msg = Fronts.buy(b, Game, fid2, rng), 740)


static func _wash(p, col: VBoxContainer, b: Dictionary) -> void:
	var s := Fronts.st(b)
	var ac: Dictionary = Legal.ACCOUNTANTS[int(s.acct)]
	col.add_child(Retro.section("How hard to push"))
	_line(col, "Pushing means more washed a day, but over 100%% invites questions. Carefully lowers scrutiny. Fee: %d%% with %s." % [roundi(float(ac.fee) * 100), ac.name], 14)
	var row := HFlowContainer.new()
	col.add_child(row)
	for i in 3:
		var ii: int = i
		p._btn(row, ("> " if int(s.push) == i else "") + Fronts.push_word(i), func(): s.push = ii; p.msg = "Laundering: " + Fronts.push_word(ii), 300)
	col.add_child(Retro.section("This week"))
	_line(col, "Washed: $%s   Fees: $%s   Honest income: $%s   Total washed ever: $%s" % [Retro.fmt(int(s.week_washed)), Retro.fmt(int(s.week_fees)), Retro.fmt(int(s.week_clean)), Retro.fmt(int(s.total_washed))], 15)
	col.add_child(Retro.section("Accountant"))
	for i in Legal.ACCOUNTANTS.size():
		var a: Dictionary = Legal.ACCOUNTANTS[i]
		var ii: int = i
		p._btn(col, "%s%s: $%s/wk, fee %d%%, tax %d%%" % ["> " if int(s.acct) == i else "", a.name, Retro.fmt(int(a.week)), roundi(float(a.fee) * 100), roundi(float(a.tax) * 100)], func(): p.msg = Legal.hire_accountant(b, Game, ii), 740)
	col.add_child(Retro.section("Taxes"))
	p._btn(col, "Tax plan: " + ("hide half the income (risky)" if s.evade else "pay what's due"), func(): p.msg = Legal.toggle_evade(b), 420, "Hiding income saves 60% of the tax but raises scrutiny each week.")
	p._btn(col, "Insurance: %s ($%s/wk)" % ["ON" if s.insured else "OFF", Retro.fmt(int(Fronts.INSURANCE_WEEK))], func(): p.msg = Fronts.insure(b, Game), 360, "Covers most repairs after an attack or a fire. Required for insurance fraud.")


static func _law(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var s := Fronts.st(b)
	col.add_child(Retro.section("City Hall"))
	var m := CityHall.mayor(b)
	BizPic.row(col, "cityhall", "%s: cops are %s, taxes x%.2f. Prices up %d%% since you started. Next election in %d days. Favors owed: %d." % [m.name, CityHall.strict_word(b).to_lower(), CityHall.tax_mult(b), roundi((float(s.infl) - 1.0) * 100.0), CityHall.days_to_election(Game), int(s.favors)], 14, Retro.EDGE, 56)
	var cands := CityHall.candidates(b, Game, rng)
	for ci in cands.size():
		var cd: Dictionary = cands[ci]
		var cc: int = ci
		_line(col, "Running: %s, %s. %s (%s)" % [cd.name, cd.kind, cd.line, CityHall.odds_word(b, ci)], 14)
		var cr := HFlowContainer.new()
		col.add_child(cr)
		for ti in CityHall.TIERS.size():
			var tt: int = ti
			p._btn(cr, "Donate $%s" % Retro.fmt(int(Fronts.px(b, CityHall.TIERS[ti]))), func(): p.msg = CityHall.back(b, Game, cc, tt, rng), 180)
	if int(s.favors) > 0:
		p._btn(col, "Call in a favor at City Hall", func(): p.msg = CityHall.favor(b, Game), 330)
	col.add_child(Retro.section("Court"))
	BizPic.row(col, "court", "%d open case%s." % [s.cases.size(), "" if s.cases.size() == 1 else "s"], 14, Retro.DIM, 48)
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
		p._btn(col, "%s%s: $%s/wk, +%d%% in court" % ["> " if int(s.lawyer) == i else "", l.name, Retro.fmt(int(l.week)), roundi(float(l.win) * 100)], func(): p.msg = Legal.hire_lawyer(b, Game, ii), 740)
	col.add_child(Retro.section("Officials on the payroll"))
	_line(col, "Weekly envelope. Prices creep up. Any of them could be wearing a wire.", 14, Retro.DIM)
	for id in Legal.OFFICIALS:
		var o: Dictionary = Legal.OFFICIALS[id]
		var oid: String = id
		if Legal.official(b, id):
			p._btn(col, "%s ($%s/wk): %s [drop]" % [o.name, Retro.fmt(int(Legal.official_cost(b, id))), o.tip], func(): p.msg = Legal.drop(b, oid), 740)
		else:
			p._btn(col, "Bribe %s, %s: $%s up front, $%s/wk. %s" % [o.name, o.job, Retro.fmt(int(int(o.week) * Legal.FIRST_ENVELOPE_WEEKS)), Retro.fmt(int(o.week)), o.tip], func(): p.msg = Legal.bribe(b, Game, oid), 740)


static func _prop(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var s := Fronts.st(b)
	col.add_child(Retro.section("Buildings you own (max 6)"))
	if s.props.is_empty():
		_line(col, "None. Buy, fix up, rent out or flip. Prices move with the neighborhood, your turf and the alderman.", 14, Retro.DIM)
	for i in s.props.size():
		var pr: Dictionary = s.props[i]
		var ii: int = i
		BizPic.row(col, "building", "%s in %s: paid $%s, worth $%s%s" % [pr.name, Business.mname(pr.d), Retro.fmt(int(pr.paid)), Retro.fmt(int(pr.value)), ", rented" if pr.rented else ""], 15, Retro.TEXT, 48)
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
		p._btn(col, "%s in %s: $%s (appraised $%s)" % [l.name, Business.mname(l.d), Retro.fmt(int(l.price)), Retro.fmt(int(l.value))], func(): p.msg = Fronts.buy_prop(b, Game, ii), 740)
	col.add_child(Retro.section("Own the supply"))
	_line(col, "Sources make a good cheaper for good. The cops and rivals can still shut them for a few days.", 14, Retro.DIM)
	for id in Fronts.SOURCES:
		var o: Dictionary = Fronts.SOURCES[id]
		var oid: String = id
		if Fronts.has_source(b, id):
			var cd: int = int(s.cd.get(id, -1))
			_line(col, "Have: %s. %s%s" % [o.name, o.blurb, "  [SHUT %d more days]" % (cd + 1) if cd >= 0 else ""], 14, Retro.DIM)
		else:
			p._btn(col, "%s: $%s, rent $%s/wk. %s" % [o.name, Retro.fmt(int(Fronts.px(b, int(o.price)))), Retro.fmt(int(Fronts.px(b, int(o.rent)))), o.blurb], func(): p.msg = Fronts.buy_source(b, Game, oid), 740)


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
		p._btn(row2, "Throw a party $6,000", func(): p.msg = Sabotage.party(b, Game, fid), 230, "Respect, reputation and scrutiny.")
		p._btn(row2, "Burn it for the insurance", func(): p.msg = Sabotage.torch(b, Game, fid, rng), 270, "Illegal. Needs insurance on. 35% you get caught.")


static func _money(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var f := Finance.fin(b)
	col.add_child(Retro.section("Shell companies (%d/%d)" % [Finance.shells(b), Finance.SHELL_MAX]))
	_line(col, "Paper companies with no real business. Each washes $%s a day at %d%% and muddies the trail (scrutiny falls), $%s a week." % [Retro.fmt(int(Finance.SHELL_CAP)), roundi(Finance.SHELL_FEE * 100), Retro.fmt(int(Fronts.px(b, Finance.SHELL_RENT)))], 14, Retro.DIM)
	for i in f.shells.size():
		var ii: int = i
		p._btn(col, "%s [dissolve]" % f.shells[i], func(): p.msg = Finance.close_shell(b, ii), 400)
	p._btn(col, "Set up a shell: $%s" % Retro.fmt(int(Fronts.px(b, Finance.SHELL_PRICE))), func(): p.msg = Finance.buy_shell(b, Game, rng), 340)
	col.add_child(Retro.section("Offshore account: $%s%s" % [Retro.fmt(int(f.offshore)), "  [FROZEN]" if Finance.frozen(b, Game) else ""]))
	_line(col, "Safe from raids, robbers and seizures. 5% to send, 0.15% a week interest. A rich account on a nervous bank can get frozen when scrutiny is high.", 14, Retro.DIM)
	var orow := HFlowContainer.new()
	col.add_child(orow)
	for amt in [10000, 50000, 200000]:
		var aa: int = amt
		p._btn(orow, "Send $%s" % Retro.fmt(aa), func(): p.msg = Finance.deposit(b, Game, aa), 160)
	for amt in [10000, 50000, 200000]:
		var aa2: int = amt
		p._btn(orow, "Bring back $%s" % Retro.fmt(aa2), func(): p.msg = Finance.withdraw(b, Game, aa2), 200)
	col.add_child(Retro.section("Stock market (portfolio $%s)" % Retro.fmt(Finance.portfolio(b))))
	_line(col, "%d shares a trade, 1%% fee. Profits explain dirty cash on paper. Insider tips move fast but raise scrutiny." % Finance.LOT, 14, Retro.DIM)
	if str(f.news) != "":
		_line(col, "News: " + str(f.news), 14)
	for k in Finance.STOCKS:
		var kk: String = k
		var row := HFlowContainer.new()
		col.add_child(row)
		row.add_child(Retro.row_label("%s $%.2f%s" % [k, Finance.price(b, k), "  TIP!" if f.tip.has(k) else ""], 15, 190, Retro.HOT if f.tip.has(k) else Retro.EDGE))
		p._btn(row, "Buy %d" % Finance.LOT, func(): p.msg = Finance.buy_stock(b, Game, kk), 130, Finance.STOCKS[k].name)
		if Finance.held(b, k) > 0:
			p._btn(row, "Sell %d (own %d)" % [Finance.LOT, Finance.held(b, k)], func(): p.msg = Finance.sell_stock(b, Game, kk), 200)


static func _trade(p, col: VBoxContainer, b: Dictionary) -> void:
	var t := Trade.trd(b)
	col.add_child(Retro.section("Trucks: %d (%d idle)" % [int(t.trucks), Trade.idle_trucks(b)]))
	_line(col, "A truck carries %d boxes. Pick a good, then a route. Cargo lands in your stock; customs, cops and angry rivals can take it." % Trade.LOAD, 14, Retro.DIM)
	p._btn(col, "Buy a truck $%s (rent $%s/wk)" % [Retro.fmt(int(Fronts.px(b, Trade.TRUCK_PRICE))), Retro.fmt(int(Fronts.px(b, Trade.TRUCK_RENT)))], func(): p.msg = Trade.buy_truck(b, Game), 400)
	if p.tgood == "":
		p.tgood = "cigarettes"
	var grow := HFlowContainer.new()
	col.add_child(grow)
	for g in Business.GOODS:
		var gg: String = g
		p._btn(grow, ("> " if p.tgood == gg else "") + Business.GOODS[g].name.split(" (")[0], func(): p.tgood = gg, 190)
	for rt in Trade.ROUTES:
		var rr: String = rt
		var r: Dictionary = Trade.ROUTES[rt]
		if not (p.tgood in r.goods):
			continue
		if not Trade.unlocked(b, rt):
			_line(col, "%s: locked. %s" % [r.name, r.blurb], 14, Retro.DIM)
			continue
		p._btn(col, "%s: $%s, %d day(s), customs risk %s. %s" % [r.name, Retro.fmt(int(Trade.cost(b, p.tgood, rt))), int(r.days), Trade.risk_word(Trade.risk(b, rt)), r.blurb], func(): p.msg = Trade.ship(b, Game, p.tgood, rr), 740)
	if not t.ships.is_empty():
		col.add_child(Retro.section("On the road"))
		for sh in t.ships:
			_line(col, "%s by %s, due day %d" % [Business.GOODS[sh.good].name, Trade.ROUTES[sh.route].name.to_lower(), int(sh.due)], 14)
	_line(col, "Delivered: %d   Lost: %d" % [int(t.delivered), int(t.lost)], 13, Retro.DIM)


static func _tower(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var t := Tower.tw(b)
	col.add_child(Retro.section(Perro.t("Santoro Tower: ") + Tower.stage_name(b)))
	BizPic.row(col, "tower", "%d floors fitted out." % t.floors.size(), 15, Retro.DIM, 64, int(t.stage) > 0)
	_line(col, "You can't spend a pile of dirty cash on a pizzeria. Everyone in the city will know this building is yours, and nobody will ask where the money came from. Each stage needs CLEAN cash, so washing is the real limit. Net worth $%s, clean cash $%s." % [Retro.fmt(Tower.net_worth(b, Game)), Retro.fmt(Tower.clean_cash(b, Game))], 14, Retro.DIM)
	var st: int = int(t.stage)
	if st > 0 and st < 7 and int(t.due) >= 0:
		_line(col, "Ready on day %d." % int(t.due), 15)
	match st:
		0:
			p._btn(col, "Buy the downtown lot: $%s" % Retro.fmt(Tower.LOT), func(): p.msg = Tower.buy_lot(b, Game), 600)
		1:
			p._btn(col, "File permits and a zoning variance: $%s (14 days)" % Retro.fmt(Tower.permit_cost(b)), func(): p.msg = Tower.start_permit(b, Game), 700, "An alderman on the payroll halves it. A hostile City Hall blocks it.")
		3:
			p._btn(col, "Pour the foundation and raise the frame: $%s (28 days)" % Retro.fmt(Tower.frame_cost(b)), func(): p.msg = Tower.start_frame(b, Game, rng), 760, "A union boss on the payroll takes 20% off. Costs can run over.")
		5:
			if t.floors.size() < Tower.MAX_FLOORS:
				col.add_child(Retro.section("Fit out a floor ($%s, 7 days) - %d of %d" % [Retro.fmt(Tower.FLOOR_COST), t.floors.size(), Tower.MAX_FLOORS]))
				for k in Tower.FLOORS:
					if Tower.has_floor(b, k, false):
						continue
					var kk: String = k
					var f: Dictionary = Tower.FLOORS[k]
					p._btn(col, "%s ($%s/wk): %s" % [f.name, Retro.fmt(int(f.inc)), f.perk], func(): p.msg = Tower.add_floor(b, Game, kk, rng), 760)
			p._btn(col, "Open the doors: $%s (7 days)" % Retro.fmt(Tower.OPEN_COST), func(): p.msg = Tower.open_doors(b, Game), 400, "Needs at least one finished floor.")
	if not t.floors.is_empty():
		col.add_child(Retro.section("Floors"))
		for f in t.floors:
			_line(col, "%s: %s%s" % [Tower.FLOORS[f.kind].name, f.tenant, "" if f.built else "  (fitting out)"], 14)
	if Tower.is_open(b):
		col.add_child(Retro.chips([
			["RENT/WK", "$" + Retro.fmt(Tower.rent_week(b)), Color("3d7a4a")], ["UPKEEP/WK", "$" + Retro.fmt(Tower.upkeep_week(b)), Color("b8801c")],
			["OCCUPANCY", "%d%%" % roundi(float(t.occ)), Color("3d5a7a")], ["PRESTIGE", str(Tower.prestige(b)), Color("3d5a7a")]]))
		_line(col, "Mega-front: washes $%s a day with scrutiny falling. Seizure risk if scrutiny is over 90 with a case open. The back office floor needs heat under 80." % Retro.fmt(Tower.wash_cap(b)), 14, Retro.DIM)


static func _politics(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var po := Politics.pol(b)
	col.add_child(Retro.section("Own City Hall"))
	_line(col, "Cops, zoning, contracts and a rival's downfall all run through one office. Buy the office. Campaign money must be clean unless you run it through a PAC. The mayor: %s. Election in %d days (phase: %s)." % [CityHall.mayor(b).name, CityHall.days_to_election(Game), Politics.PHASES[Politics.phase(Game)]], 14, Retro.DIM)
	if not bool(po.pac):
		p._btn(col, "Set up a PAC: $%s (spend any money, leaves a trail)" % Retro.fmt(Politics.PAC_COST), func(): p.msg = Politics.setup_pac(b, Game), 600)
	if not bool(po.active):
		var cands := CityHall.candidates_any(b, Game, rng)
		for ci in cands.size():
			var cd: Dictionary = cands[ci]
			var cc: int = ci
			_line(col, "%s, %s. %s" % [cd.name, cd.kind, cd.line], 14)
			p._btn(col, "Back %s for mayor" % cd.name, func(): p.msg = Politics.start(b, Game, cc, rng), 420)
	else:
		var me: int = int(po.patron)
		col.add_child(Retro.chips([["YOUR MAN", "%d%%" % roundi(float(po.polls[me])), Color("3d7a4a")], ["RIVAL", "%d%%" % roundi(float(po.polls[1 - me])), Retro.HOT],
			["SCANDAL", "%d" % roundi(float(po.scandal)), Retro.HOT if float(po.scandal) > 60.0 else Color("b8801c")], ["SPENT", "$" + Retro.fmt(int(po.spent)), Color("3d5a7a")]]))
		col.add_child(Retro.section("Phase: " + Politics.PHASES[Politics.phase(Game)]))
		for a in Politics.actions(Game):
			var aid: String = a[0]
			var done := Politics.did(b, Game, aid)
			p._btn(col, "%s: $%s. %s%s" % [a[1], Retro.fmt(int(a[2])), a[7], "  [done]" if done else ""], func(): p.msg = Politics.act(b, Game, aid, rng), 760)
	if bool(po.office):
		col.add_child(Retro.section("%s owes you (favors owed %d)" % [po.name, int(po.owed)]))
		p._btn(col, "Patronage retainer: %s ($%s/wk)" % ["ON" if po.retainer else "OFF", Retro.fmt(Politics.RETAINER_WEEK)], func(): p.msg = Politics.toggle_retainer(b), 500, "Keeps him pliant and lets you ask for more.")
		for id in Politics.FAVORS:
			var f: Dictionary = Politics.FAVORS[id]
			var fid: String = id
			p._btn(col, "%s (owed +%d): %s" % [f.name, int(f.owed), f.blurb], func(): p.msg = Politics.favor(b, Game, fid, rng), 760)
