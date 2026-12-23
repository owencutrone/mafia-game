class_name CasinoOwnPanel
extends RefCounted
## Owner's screens for the Golden Horseshoe. Rules: scripts/world/casino_own.gd.
## build(p, col): the manager's office (used by the casino's "Your casino" tab and the business panel's Casino tab).
## offer(p, col): the "buy it" card shown to people who do not own it yet.
## p needs: _btn(col, text, callable, wide, tip), msg, _build(), rng.

static func _usd(n: int) -> String:
	return "%s$%s" % ["-" if n < 0 else "", Retro.fmt(absi(n))]


## One compact card (title, then whatever the caller adds).
static func _card(grid: Control, title: String) -> VBoxContainer:
	var c := Retro.card(Retro.EDGE)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(c)
	var v: VBoxContainer = c.get_child(0)
	var t := MenuStyle.label(title.to_upper(), 14, Retro.EDGE, false, 800)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(t)
	return v


static func offer(p, col: Control) -> void:
	if CasinoOwn.owned(Game):
		return
	col.add_child(Retro.section("Buy the Golden Horseshoe"))
	var why := CasinoOwn.why_not(Game)
	if why != "":
		col.add_child(Retro.label("Lou isn't selling yet. " + why, 15, Retro.DIM))
		return
	var f := {}
	CasinoOwn.own(Game).on = 1 # preview the starting floor, then undo
	f = CasinoOwn.forecast(Game)
	CasinoOwn.own(Game).on = 0
	col.add_child(Retro.label("Lou is tired of the heat. Price $%s. You get a small floor at first (about %s a night after wages, with good and bad nights), you pay a weekly gaming licence, and every dollar you wash through the cage adds scrutiny. Staff, security and a bigger floor come after." % [Retro.fmt(CasinoOwn.price(Game)), _usd(int(f.net))], 15, Retro.TEXT))
	p._btn(col, "Buy the Horseshoe for $%s" % Retro.fmt(CasinoOwn.price(Game)), func(): p.msg = CasinoOwn.buy(Game), 0, "Selling back later only returns half.")


static func build(p, col: Control) -> void:
	if not CasinoOwn.owned(Game):
		offer(p, col)
		return
	var o := CasinoOwn.own(Game)
	var b: Dictionary = Game.facts.biz
	var f := CasinoOwn.forecast(Game)
	var lv := CasinoOwn.level(Game)
	# the numbers that matter, first
	var last: Dictionary = o.last
	var tiles := HFlowContainer.new()
	tiles.add_theme_constant_override("h_separation", 10)
	tiles.add_theme_constant_override("v_separation", 8)
	col.add_child(tiles)
	tiles.add_child(Retro.tile("Typical night", _usd(int(f.net)), Color("3d7a4a") if int(f.net) >= 0 else Retro.HOT))
	tiles.add_child(Retro.tile("Last night", _usd(int(last.net)) if not last.is_empty() else "none yet", Color("3d5a7a")))
	tiles.add_child(Retro.tile("Floor full", "%d%%" % roundi(float(f.fill) * 100.0), Color("b8801c")))
	tiles.add_child(Retro.tile("Name", "%d / 100" % roundi(float(o.rep)), Color("8a52b8")))
	tiles.add_child(Retro.tile("Wash room / day", "$" + Retro.fmt(int(f.wash)), Color("3d5a7a")))
	if int(o.shut) >= Game.day:
		col.add_child(Retro.banner("SHUT until day %d. Inspectors closed the floor." % (int(o.shut) + 1), Retro.HOT, 17))
	if not o.pending.is_empty():
		var pd: Dictionary = o.pending
		col.add_child(Retro.banner("INSPECTORS AT THE DOOR. Answer today or it goes badly.", Retro.HOT, 17))
		var r := HFlowContainer.new()
		col.add_child(r)
		p._btn(r, "Pay $%s and make it go away" % Retro.fmt(int(pd.pay)), func(): p.msg = CasinoOwn.raid_decide(Game, true), 0)
		p._btn(r, "Let it play out (fine $%s, shut 4 days)" % Retro.fmt(int(pd.fine)), func(): p.msg = CasinoOwn.raid_decide(Game, false), 0)
	col.add_child(Retro.label("Forecast per night: house wins $%s, minus comps $%s, tax $%s and wages $%s. Real nights swing a lot either way." % [Retro.fmt(int(f.win)), Retro.fmt(int(f.comps)), Retro.fmt(int(f.tax)), Retro.fmt(int(f.costs))], 14, Retro.DIM))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(grid)
	# the floor
	var v := _card(grid, "The floor: " + str(lv.name))
	v.add_child(Retro.label("%d tables. Wages $%s a night." % [int(lv.tables), Retro.fmt(CasinoOwn.px(Game, int(lv.wage)))], 14, Retro.DIM))
	var up := CasinoOwn.upgrade_cost(Game)
	if up > 0:
		p._btn(v, "Build bigger: %s ($%s)" % [CasinoOwn.LEVELS[int(o.lvl) + 1].name, Retro.fmt(up)], func(): p.msg = CasinoOwn.upgrade(Game), 0)
	else:
		v.add_child(Retro.label("The biggest floor in town.", 14, Retro.GREEN))
	# house rules
	v = _card(grid, "House rules")
	var pr := HFlowContainer.new()
	v.add_child(pr)
	for id in CasinoOwn.POLICIES:
		var pid: String = id
		p._btn(pr, ("> " if o.policy == pid else "") + str(CasinoOwn.POLICIES[pid].name), func(): CasinoOwn.set_policy(Game, pid), 100)
	v.add_child(Retro.label(CasinoOwn.POLICIES[o.policy].blurb, 14, Retro.DIM))
	# staff and security
	v = _card(grid, "Staff and security")
	var staff := [["dealers", "Dealers", int(o.dealers), 3, "Better dealers: fewer mistakes, a better name."],
		["sec", "Security", int(o.sec), 3, "Guards cut cheats and robberies and walk counters out."],
		["acct", "Count-room bookkeeper", int(o.acct), 1, "Stops staff skimming the count room."]]
	for s in staff:
		var sid: String = s[0]
		var cost := CasinoOwn.hire_cost(Game, sid)
		var txt := "%s %d/%d" % [s[1], s[2], s[3]]
		if cost > 0:
			p._btn(v, "Upgrade " + txt + " ($%s)" % Retro.fmt(cost), func(): p.msg = CasinoOwn.hire(Game, sid), 0, s[4])
		else:
			v.add_child(Retro.label(txt + ": full", 14, Retro.GREEN))
	p._btn(v, "Billboards %d/2%s" % [int(o.ads), "" if int(o.ads) >= 2 else " (+1: $%s/night)" % Retro.fmt(CasinoOwn.px(Game, int(CasinoOwn.ADS_PAY[mini(2, int(o.ads) + 1)])))], func(): p.msg = CasinoOwn.hire(Game, "ads"), 0, "More crowd, more cost.")
	if int(o.ads) > 0:
		p._btn(v, "Take one billboard down", func(): CasinoOwn.cut_ads(Game), 0)
	# the rival
	v = _card(grid, CasinoOwn.RIVAL_NAME)
	if int(o.rival.gone) == 1:
		v.add_child(Retro.label("Out of business. You own the high rollers.", 14, Retro.GREEN))
	else:
		var rs := CasinoOwn.rival_str(Game)
		v.add_child(Retro.meter("Rival strength", rs / 100.0, str(roundi(rs)), Retro.HOT if rs >= 60.0 else Color("b8801c"), "A strong rival steals your crowd and, above 70, smashes your machines."))
		p._btn(v, "Promo war ($%s): strength -10" % Retro.fmt(CasinoOwn.rival_cost(Game, "promo")), func(): p.msg = CasinoOwn.rival_act(Game, "promo", p.rng), 0)
		p._btn(v, "Lean on his floor ($%s): -18, heat +4" % Retro.fmt(CasinoOwn.rival_cost(Game, "muscle")), func(): p.msg = CasinoOwn.rival_act(Game, "muscle", p.rng), 0, "Works fast. Loud, and the cops notice.")
		p._btn(v, "Buy him out ($%s, below 25)" % Retro.fmt(CasinoOwn.rival_cost(Game, "buyout")), func(): p.msg = CasinoOwn.rival_act(Game, "buyout", p.rng), 0)
	# books
	v = _card(grid, "Books and laundering")
	var sc := float(Fronts.st(b).get("scr", 0.0))
	v.add_child(Retro.meter("Scrutiny", sc / 100.0, str(roundi(sc)), Retro.HOT if sc >= 60.0 else Color("b8801c"), "Dirty money washed beyond what your fronts can hold, and loud trouble, raise this. High scrutiny brings raids."))
	v.add_child(Retro.label("The cage can wash up to $%s a day. Wash it in the Fronts & Law tab of the business screen." % Retro.fmt(int(f.wash)), 14, Retro.DIM))
	for ln in o.log.slice(maxi(0, o.log.size() - 2)):
		v.add_child(Retro.label(str(ln), 13, Retro.DIM))
	# sell
	v = _card(grid, "Sell up")
	v.add_child(Retro.label("Lou's price back is half what you paid. Floor upgrades are lost.", 14, Retro.DIM))
	p._btn(v, "Sell for $%s" % Retro.fmt(roundi(float(CasinoOwn.price(Game)) * CasinoOwn.SELL_BACK)), func(): p.msg = CasinoOwn.sell(Game), 0)
