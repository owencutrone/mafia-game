class_name BusinessPanel
extends Slab
## Part 2 business screen (reads/writes Game.facts.biz through Business). Open with B in the city
## or from Your Apartment. Tabs: Sell, Buy, Hideout. "End the day" runs the sleep tick.

var tab := "sell"
var fsub := "fronts"
var nsub := "tonight"
var tgood := ""
var setup_site := ""
var van_good := "cigarettes"
var van_to := "D"
var van_route := "main"
var market := "H"
var msg := ""
var cut_pick := ""
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	visibility_changed.connect(func(): if not visible: Audio.biz_close())


## Guided first day: [hint, tab to show, done-check]. biz.guide counts finished steps.
const GUIDE := [
	["Step 1 of 4: buy your first stock. Old Marco costs more, but his batches are clean.", "buy"],
	["Step 2 of 4: sell some on the street. Pick a district, then sell. Downtown pays best.", "sell"],
	["Step 3 of 4: look at your hideout and bills. Rent is due every 7 days.", "home"],
	["Step 4 of 4: end the day. Prices move overnight, and the morning paper says why.", ""],
]


## Is a rail tab shown yet? Day one shows 4 (Sell, Buy, Production, Hire); the rest unlock by
## progress or day, or at once when the tab has something waiting "(!)".
static func tab_unlocked(id: String, b: Dictionary, day: int, alert := false) -> bool:
	if id == "depots": # the ladder is always on show in Part 2; buying needs a real warehouse
		return not PerroBiz.quiet(b)
	if id == "casino":
		return CasinoOwn.offered(Game)
	if PerroBiz.hidden(id, b): # Santo Perro story: a tab shows once a mission opened it
		return false
	if PerroBiz.quiet(b) or PerroBiz.part2() != "":
		return true # opened by a mission, or Part 2 where everything is open
	if alert:
		return true
	if id == "hire" and PerroBiz.part2() == "E" and int(b.get("storage", 0)) < 1:
		return false # early hands before the lockup drove a careful bot into Fat Benny's debt; the tab opens with the lockup
	match id:
		"sell", "buy", "make", "hire":
			return true
		"home":
			return int(b.get("guide", 0)) >= 2 or day >= 2
		"van":
			return b.has("van") or day >= 3
		"nightlife":
			return day >= 6 or not Nightclub.mine(b).is_empty()
		"turf", "report", "heat":
			return day >= 4 or float(b.get("heat", 0)) > 0
	return day >= 7


## Business Empire: the next goal, its progress bar, the ladder as dots and a button to the right tab.
func _goal_card(col: VBoxContainer, b: Dictionary) -> void:
	EmpireGoals.update(b, Game)
	var i := EmpireGoals.index(b)
	var n := EmpireGoals.GOALS.size()
	if i >= n:
		col.add_child(Retro.banner("Every goal done. Pick your ending in the Empire tab, or keep growing.", Retro.HOT, 17))
		return
	var g: Array = EmpireGoals.GOALS[i]
	col.add_child(Retro.banner("GOAL %d OF %d: %s. %s" % [i + 1, n, str(g[1]).to_upper(), g[2]], Retro.HOT, 17))
	var pt := EmpireGoals.progress_text(b, Game, i)
	var dots := ""
	for k in n:
		dots += "O " if k < i else ("> " if k == i else ". ")
	col.add_child(Retro.label(dots.strip_edges() + ("     " + pt if pt != "" else ""), 15, Retro.DIM))
	var go: String = g[3]
	if go != "" and go != tab:
		_btn(col, "Take me there", func(): tab = go; msg = "", 200)


func _guide_step(b: Dictionary) -> int:
	var g := int(b.get("guide", 0))
	if g == 0 and Business.stock(b) > 0: g = 1
	if g == 1 and int(b.sold_today) > 0: g = 2
	if g == 2 and tab == "home": g = 3
	b.guide = g
	return g


func open() -> void:
	if not Game.facts.has("biz"):
		return
	if not visible:
		modulate.a = 0.0 # fades in
		create_tween().tween_property(self, "modulate:a", 1.0, 0.16)
	visible = true
	msg = ""
	var b: Dictionary = _b()
	if not b.has("guide"):
		b.guide = 0
		var era: Dictionary = Game.content.get("business", {}).get("eras", {}).get(Business.storage(b).id, {}).get(Game.gang, {})
		msg = str(era.get("intro", "Your own place. Your own rules. Your own rent."))
		tab = "buy"
	_build()
	Audio.ui_open()
	Audio.biz_open(_biz_stage())
	var scene := get_tree().current_scene
	if scene != null:
		Coach.once("biz", scene.get("hud"))


func _biz_stage() -> int:
	return Warehouses.stage(_b())


func _b() -> Dictionary:
	return Game.facts.biz


## First crew member free to send on a business errand, or "".
func _man() -> String:
	if Game.crew == null:
		return ""
	for id in Game.crew.alive_ids():
		if Game.crew.is_available(id, Game.day):
			return id
	return ""


func _tip(action: String, id: String) -> String:
	for c in BizOptions.CHOICES.get(action, []):
		if c[0] == id:
			return c[2]
	return ""


func _btn(col: Control, text: String, f: Callable, wide := 260, tip := "", cost := 0) -> void:
	var b := Retro.button(text, wide)
	b.tooltip_text = tip
	if cost > Game.money:
		b.disabled = true
		b.tooltip_text = "Need $%s more." % Retro.fmt(cost - Game.money)
	b.pressed.connect(func():
		var before: int = Game.money
		var at := get_global_mouse_position()
		f.call()
		_build()
		var gained: int = Game.money - before
		if gained > 0: # the till rings: coins fly from the button, +$ pops
			Audio.register()
			CoinBurst.spawn(self, at, MoneyFeel.coins_for(gained), gained))
	col.add_child(b)


## A card with a section title; returns the card's inner box to fill.
func _sec(col: VBoxContainer, title: String) -> VBoxContainer:
	col.add_child(Retro.section(title))
	var c := Retro.card()
	col.add_child(c)
	return c.get_child(0)


func _bar(frac: float, color: Color) -> ProgressBar:
	return Retro.bar(frac, color)


func _build() -> void:
	for c in get_children():
		c.queue_free()
	var b := _b()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.custom_minimum_size = Vector2(760, 0)
	# Side rail of tabs on the left; the page scrolls on the right so it always fits the window.
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 18)
	add_child(root)
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 4)
	root.add_child(rail)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	scroll.add_child(col)
	var st: Dictionary = Business.storage(b)
	col.add_child(Retro.header("Your outfit", Game.money, "Day %d  ·  %s" % [Game.day, Warehouses.stage_name(b) if Warehouses.available(b) else st.name]))
	var heat := roundi(float(b.heat))
	var stats: Array = [
		["BOXES", "%d/%d" % [Business.stock(b), Business.capacity(b)], Retro.CREAM.darkened(0.55)],
		["HEAT", str(heat), Retro.HOT if heat >= 60 else (Color("b8801c") if heat >= 30 else Color("3d7a4a"))],
		["BILLS", "99+ wk" if Business.runway(b, Game) >= 99.0 else "%.1f wk" % Business.runway(b, Game), Retro.HOT if Business.runway(b, Game) < 1.0 else Color("3d5a7a")]]
	if int(b.debt) > 0:
		stats.append(["OWE BENNY", "$" + Retro.fmt(int(b.debt)), Retro.HOT])
	var tiles := HFlowContainer.new()
	tiles.add_theme_constant_override("h_separation", 10)
	tiles.add_theme_constant_override("v_separation", 8)
	for sx in stats:
		tiles.add_child(Retro.tile(sx[0], sx[1], sx[2]))
	col.add_child(tiles)
	var home_tab: bool = tab == "sell"
	if home_tab and str(b.news) != "":
		col.add_child(Retro.banner("Today: " + str(b.news), Retro.EDGE, 15))
	var prob := Business.problem(b, Game)
	if not prob.is_empty() and not home_tab:
		col.add_child(Retro.label("A problem needs you on the Sell tab.", 14, Retro.HOT))
	if not prob.is_empty() and home_tab:
		col.add_child(Retro.banner("PROBLEM: %s. %s" % [prob.title, prob.text], Retro.HOT))
		var prow := HFlowContainer.new()
		col.add_child(prow)
		for oi in prob.options.size():
			var o: Dictionary = prob.options[oi]
			var idx: int = oi
			var cost: int = int(o.get("cost", 0))
			_btn(prow, o.text + (" ($%d)" % -cost if cost < 0 else (" (+$%d)" % cost if cost > 0 else "")), func(): msg = Business.solve(b, Game, idx), 240)
	var deal := BizDeck.pending(b)
	if not deal.is_empty():
		col.add_child(Retro.banner("OPPORTUNITY: " + deal.title, Color("3d7a4a"), 17))
		var dl := Retro.label(BizDeck.text_of(b), 14, Retro.EDGE)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		dl.custom_minimum_size = Vector2(620, 0)
		col.add_child(dl)
		var drow := HFlowContainer.new()
		col.add_child(drow)
		for di in deal.opts.size():
			var dii: int = di
			_btn(drow, BizDeck.opt_label(b, di), func(): msg = BizDeck.decide(b, Game, dii, rng), 300)
	var gs := _guide_step(b)
	if EmpireGoals.active(b):
		_goal_card(col, b)
	elif gs < GUIDE.size():
		col.add_child(Retro.banner(GUIDE[gs][0], Retro.HOT, 17))
		var go: String = GUIDE[gs][1]
		if go != "" and go != tab:
			_btn(col, "Take me there", func(): tab = go; msg = "", 200)
	else:
		if tab in ["heat", "turf", "hire", "fronts"]:
			FirstWeek.see(b, tab)
		FirstWeek.sync(b, Game)
		var wh := FirstWeek.hint(b, Game)
		if wh != "" and (home_tab or Game.day <= 14):
			wh = wh.replace("Week 1 · ", "").replace("Week 2 · ", "")
			col.add_child(Retro.banner(wh, Retro.HOT, 17))
	Audio.biz_stage(_biz_stage())
	Audio.biz_tab(tab)
	var rail_t := Retro.label("MENU", 12, Retro.DIM)
	rail.add_child(rail_t)
	var groups := {"sell": "MONEY", "make": "MAKE", "hire": "PEOPLE", "home": "PROPERTY", "turf": "STREET", "fronts": "LAW & CLUB", "report": "OFFICE"}
	for t in [["sell", "Sell"], ["buy", "Buy stock"], ["make", "Production"], ["hire", "Hire"], ["home", "Hideout & bills"], ["depots", "Warehouses"], ["van", "Deliveries"], ["turf", "Turf & rivals"], ["empire", "Empire"], ["fronts", "Fronts & Law" + (" (!)" if not Fronts.st(b).pending.is_empty() else "")], ["nightlife", "Nightlife" + (" (!)" if not Nightclub.st(b).pending.is_empty() or Nightclub.st(b).has("pending_poach") or Nightclub.st(b).has("pending_offer") else "")], ["casino", "Casino" + (" (!)" if CasinoOwn.owned(Game) and not CasinoOwn.own(Game).pending.is_empty() else "")], ["report", "Weekly report"], ["cutaway", "Build rooms"], ["shake", "Shakedown"], ["house", "House rules" + (" (!)" if House.open_items(b) > 0 else "")], ["heat", "Heat & hideout"]]:
		var tid: String = t[0]
		if tid != tab and not tab_unlocked(tid, b, Game.day, str(t[1]).contains("(!)")):
			continue
		if groups.has(tid):
			rail.add_child(Retro.label(groups[tid], 12, Retro.DIM))
		var nb := Retro.nav(t[1], tab == tid)
		nb.pressed.connect(func():
			tab = tid
			msg = ""
			_build())
		rail.add_child(nb)
	var etip := EmpireGoals.tip(b, Game, tab)
	if etip != "":
		col.add_child(Retro.label(etip, 14, Retro.DIM))
	match tab:
		"sell":
			col.add_child(Retro.section("Where to sell"))
			col.add_child(Retro.label(BossMood.forecast(Game.day), 14, Retro.DIM))
			var mk := HFlowContainer.new()
			col.add_child(mk)
			for d in Business.MARKETS:
				var dd: String = d
				_btn(mk, ("> " if market == dd else "") + Business.mname(dd), func(): market = dd, 180)
			col.add_child(Retro.label("Selling yourself on the street: %d of %d boxes left today. Reputation here: %d." % [Business.STREET_PER_DAY - int(b.sold_today), Business.STREET_PER_DAY, roundi(float(b.rep[market]))], 15, Retro.DIM))
			for g in Business.GOODS:
				var n := Business.stock_of(b, g)
				if n == 0:
					continue
				var gg: String = g
				var row := HFlowContainer.new()
				col.add_child(row)
				row.add_child(BizPic.tile(gg, 44))
				_btn(row, "Sell %s: $%s here (have %d)" % [Business.GOODS[g].name, Retro.fmt(int(Business.price(b, market, g))), n],
					func(): msg = Business.sell(b, Game, market, gg, 3), 440, _tip("sell", "street"))
				_btn(row, "Runner", func(): msg = BizOptions.runner(b, Game, market, gg, 3, _man(), rng), 130, _tip("sell", "runner"))
				_btn(row, "Fence all", func(): msg = BizOptions.fence(b, Game, gg), 150, _tip("sell", "fence"))
			if Business.stock(b) == 0:
				col.add_child(Retro.label("Nothing in stock. Buy some first.", 15, Retro.DIM))
		"buy":
			for g in Business.GOODS:
				var bc := Retro.card(Retro.EDGE)
				col.add_child(bc)
				var row := HFlowContainer.new()
				bc.get_child(0).add_child(row)
				row.add_child(BizPic.tile(g, 52))
				row.add_child(Retro.row_label(Business.GOODS[g].name, 17, 150, Retro.TEXT, true))
				for s in Business.SUPPLIERS:
					var gg: String = g
					var ss: String = s
					_btn(row, "%s $%s" % [Business.SUPPLIERS[s].name, Retro.fmt(int(Business.buy_cost(g, s, b)))], func(): msg = Business.buy(b, Game, gg, ss, rng), 175, _tip("supply", "buy_" + ss), int(Business.buy_cost(g, s, b)))
				var g2: String = g
				if BizOptions.STEAL_DANGER.has(g2):
					_btn(row, "Hijack", func(): msg = BizOptions.steal(b, Game, g2, _man(), rng), 110, _tip("supply", "steal"))
				_btn(row, "Credit", func(): msg = BizOptions.credit(b, Game, g2), 110, _tip("supply", "credit"))
			col.add_child(Retro.label("%d boxes a lot. Lenny is cheap, but his batches go bad more often. Old Marco costs more and almost never lets you down." % Business.BUY_LOT, 14, Retro.DIM))
		"home":
			var cur: Control = col
			cur = _sec(col, "Your place")
			var here := HBoxContainer.new()
			here.add_theme_constant_override("separation", 10)
			here.add_child(BizPic.tile(str(Business.storage(b).id), 72))
			var hl := Retro.label("%s: %d boxes, rent $%s a week" % [Business.storage(b).name, int(Business.storage(b).cap), Retro.fmt(int(Business.storage(b).rent))], 16)
			hl.custom_minimum_size.x = 360
			hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			here.add_child(hl)
			cur.add_child(here)
			var i := int(b.storage) + 1
			if i < Business.STORAGE.size():
				var nx: Dictionary = Business.STORAGE[i]
				_btn(cur, "Move to a %s: $%s (%d boxes, rent $%s/week)" % [nx.name.to_lower(), Retro.fmt(int(nx.price)), int(nx.cap), Retro.fmt(int(nx.rent))], func(): msg = Business.upgrade(b, Game), 700, "", int(nx.price))
			var sl: int = int(b.get("security", 0))
			if sl < Business.SECURITY.size() - 1:
				_btn(cur, "Security: %s $%s (now: %s)" % [Business.SECURITY[sl + 1][0], Retro.fmt(int(Business.SECURITY[sl + 1][1])), Business.SECURITY[sl][0]], func(): msg = Business.security_upgrade(b, Game), 700, "Cuts break-ins and raids by 25% a step.", int(Business.SECURITY[sl + 1][1]))
			cur = _sec(col, "Other places")
			cur.add_child(Retro.label("%d of %d owned. Each adds room, floor space and rent, and one more door for the cops." % [Sites.owned(b).size(), Sites.SITES.size()], 15, Retro.DIM))
			var gal := HFlowContainer.new()
			gal.add_theme_constant_override("h_separation", 12)
			cur.add_child(gal)
			for sk in Sites.SITES:
				var own: bool = sk in Sites.owned(b)
				var gv := VBoxContainer.new()
				gv.add_child(BizPic.tile(sk, 72, own))
				gv.add_child(Retro.label(("Yours" if own else "$" + Retro.fmt(int(Sites.SITES[sk].price))), 13, Retro.GREEN if own else Retro.DIM))
				gal.add_child(gv)
			var sr := HFlowContainer.new()
			cur.add_child(sr)
			for sk in Sites.SITES:
				if not sk in Sites.owned(b):
					var sid: String = sk
					var sd: Dictionary = Sites.SITES[sk]
					_btn(sr, "%s $%s (+%d boxes, +%d line)" % [sd.name, Retro.fmt(int(sd.price)), int(sd.cap), int(sd.floor)], func(): msg = Sites.buy(b, Game, sid), 520, "In %s. Rent $%d a week." % [Business.mname(sd.district), int(sd.rent)], int(sd.price))
			cur = _sec(col, "Lay low (heat %d)" % roundi(float(b.heat)))
			var ll := HFlowContainer.new()
			cur.add_child(ll)
			for lk in Sites.LAYLOW:
				var lkk: String = lk
				var lo: Dictionary = Sites.LAYLOW[lk]
				_btn(ll, "%s%s (risk %s)" % [lo.name, " $%d" % int(lo.cost) if int(lo.cost) > 0 else "", Sites.laylow_risk(Game, lkk, _man())], func(): msg = Sites.laylow(b, Game, lkk, _man(), rng), 560, lo.blurb)
			var top := ""
			for g in Business.GOODS:
				if Business.stock_of(b, g) > 0:
					top = g
					break
			var stash := HFlowContainer.new()
			cur.add_child(stash)
			if top != "":
				_btn(stash, "Stash 5 at a friend's", func(): msg = BizOptions.stash(b, top, 5, "friend"), 230, _tip("store", "friend"))
				_btn(stash, "Stash 5 in your trunk", func(): msg = BizOptions.stash(b, top, 5, "trunk"), 230, _tip("store", "trunk"))
			for sname in ["friend", "trunk"]:
				var sn: String = sname
				if BizOptions.stash_count(b, sn) > 0:
					_btn(stash, "Bring back (%s)" % sn, func(): msg = BizOptions.unstash(b, sn), 200)
			cur = _sec(col, "Cops, stash and debt")
			var cop := HFlowContainer.new()
			cur.add_child(cop)
			if top != "":
				_btn(cop, "Pay the sergeant in boxes", func(): msg = BizOptions.bribe_in_goods(b, Game, top), 300, _tip("bribe", "goods"))
			_btn(cop, "Skip the sergeant this week", func(): msg = BizOptions.skip_bribe(b), 300, _tip("bribe", "skip"))
			if BizOptions.raid_warning(b):
				cur.add_child(Retro.banner("A raid is coming. Pick one:", Retro.HOT))
				var raid := HFlowContainer.new()
				cur.add_child(raid)
				_btn(raid, "Move the stock tonight", func(): msg = BizOptions.move_before_raid(b, Game, _man(), rng), 260, _tip("raid", "move"))
				_btn(raid, "Post guards $%s%s" % [Retro.fmt(int(Sites.GUARD_COST)), " (posted)" if b.get("raid_guard", false) else ""], func(): msg = Sites.hire_guards(b, Game), 230, "Cash only. They hold the door against one raid.")
				_btn(raid, "Hold the door yourself", func(): msg = Sites.defend(b, Game, _man(), rng), 230, "Free. A man stays up with a shotgun. He can get hurt.")
				_btn(raid, "Pay off the captain", func(): msg = BizOptions.payoff_captain(b, Game), 230, _tip("raid", "payoff"))
			if int(b.debt) > 0:
				var loan := HFlowContainer.new()
				cur.add_child(loan)
				_btn(loan, "Pay back Fat Benny", func(): msg = Business.repay(b, Game), 230, _tip("loan", "repay"))
				_btn(loan, "Work it off", func(): msg = BizOptions.work_off_debt(b, Game, _man(), rng), 180, _tip("loan", "work"))
				_btn(loan, "Dodge him", func(): msg = BizOptions.dodge_benny(b), 160, _tip("loan", "dodge"))
			cur = _sec(col, "Bills")
			cur.add_child(Retro.label("Due every 7 days (%d days to go): rent, crew wages, the sergeant's envelope (grows with heat), loan interest." % (7 - int(b.week_day)), 15, Retro.DIM))
			cur.add_child(Retro.label("Daily books (this week: %s$%s)" % ["+" if BizDepth.week_profit(b) >= 0 else "-", Retro.fmt(int(absi(BizDepth.week_profit(b))))], 16))
			for t in BizDepth.book_lines(b):
				cur.add_child(Retro.label("  " + t, 14, Retro.DIM))
			if Game.crew != null:
				for id in Game.crew.alive_ids():
					var tr: Dictionary = BizDepth.TRAITS[BizDepth.trait_of(str(id))]
					cur.add_child(Retro.label("  %s: %s (%s), wage $%s" % [Game.PEOPLE.get(id, {}).get("name", id), tr.name, tr.tip, Retro.fmt(int(BizDepth.wage_of(str(id))))], 13, Retro.DIM))
			for l in b.ledger:
				cur.add_child(Retro.label("  Last week: %s  $%s" % [l[0], Retro.fmt(int(l[1]))], 14, Retro.DIM))
		"house":
			House.st(b).seen = true
			col.add_child(Retro.label(House.standing(b), 18))
			col.add_child(Retro.label("Laws (up to %d). Each has a perk and a cost. Honour opens friendships, fear makes shops pay." % House.MAX_LAWS, 15, Retro.DIM))
			for lid in House.LAWS:
				var ll: String = lid
				var on := House.has_law(b, ll)
				_btn(col, ("[ON] " if on else "[off] ") + House.LAWS[ll].name, func(): msg = House.toggle(b, ll), 520, "Perk: %s  Cost: %s" % [House.LAWS[ll].perk, House.LAWS[ll].cost])
			col.add_child(Retro.section("This week's agenda"))
			var ag: Array = House.st(b).agenda
			if ag.is_empty():
				col.add_child(Retro.label("Nothing yet. The first sit-down comes with the next weekly bills.", 14, Retro.DIM))
			for ai in ag.size():
				var item: Dictionary = House.AGENDA[int(ag[ai].k)]
				if ag[ai].get("done", false):
					col.add_child(Retro.label("  Done: " + item.title, 14, Retro.DIM))
					continue
				col.add_child(Retro.label(item.title, 16))
				var arow := HBoxContainer.new()
				col.add_child(arow)
				for oi in item.opts.size():
					var a2: int = ai
					var o2: int = oi
					_btn(arow, str(item.opts[oi][0]), func(): msg = House.answer(b, Game, a2, o2), 260)
		"shake":
			col.add_child(Retro.label("Lean on shops in free or your own turf. Pressure pays weekly but the shop gets angrier; at 85 mood they call the cops. Rival turf is off limits.", 15, Retro.DIM))
			col.add_child(Retro.label("Shop income last week: $%s. Family envelope is due weekly until you hold %d districts." % [Retro.fmt(int(int(Shakedown.state(b).last_income))), Shakedown.TRIBUTE_UNTIL_DISTRICTS], 15))
			for d in Business.MARKETS:
				var by := Shakedown.blocked_by(b, Game, d)
				col.add_child(Retro.label("%s  [%s]%s" % [Business.mname(d), ", ".join(Shakedown.tags(d)), ("  (%s's turf)" % by) if by != "" else ""], 17))
				if by != "":
					continue
				for k in Shakedown.keys(d):
					var kk: String = k
					var sh := Shakedown.shop(b, kk)
					var row := HBoxContainer.new()
					col.add_child(row)
					var sl := Retro.label("  %s: %s, mood %d" % [Shakedown.shop_name(d, int(kk.get_slice(":", 1))), Shakedown.LEVELS[int(sh.p)], int(sh.mood)], 14, Retro.DIM)
					sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					sl.custom_minimum_size.x = 220
					row.add_child(sl)
					_btn(row, "Push", func(): msg = Shakedown.press(b, Game, kk, "up"), 90, "Raise the pressure one level.")
					_btn(row, "Ease off", func(): msg = Shakedown.press(b, Game, kk, "down"), 110, "Lower pressure, calm them down.")
					_btn(row, "Fruit basket $300", func(): msg = Shakedown.press(b, Game, kk, "gift"), 200, "Costs $300, takes a lot of anger off.")
			if Game.crew != null:
				for id in Game.crew.alive_ids():
					var sp := Shakedown.specialist_of(str(id))
					col.add_child(Retro.label("  %s is your %s: %s" % [Game.PEOPLE.get(id, {}).get("name", id), sp, Shakedown.SPEC_TIPS[sp]], 13, Retro.DIM))
		"van":
			for o: Dictionary in b.get("contract_board", []):
				col.add_child(Retro.label("On the board: %s wants %d %s. %d days left." % [o.buyer, int(o.qty), Business.GOODS[o.good].name, int(o.days)], 14, Retro.DIM))
			if b.has("contract"):
				var ct: Dictionary = b.contract
				col.add_child(Retro.banner("CONTRACT: %s wants %d %s for about $%s. %d days left." % [ct.buyer, int(ct.qty), Business.GOODS[ct.good].name, Retro.fmt(Contracts.base_value(ct)), int(ct.days)], Retro.EDGE))
				var cr := HFlowContainer.new()
				col.add_child(cr)
				for mk in Contracts.METHODS:
					var mm: String = mk
					_btn(cr, "%s (risk %s)" % [Contracts.METHODS[mk].name, Contracts.risk(Game, mm, _man())], func(): msg = Contracts.fulfil(b, Game, mm, _man(), rng), 380, Contracts.METHODS[mk].blurb)
			if not b.get("has_van", false):
				_btn(col, "Buy a delivery van ($%s)" % Retro.fmt(int(Delivery.VAN_PRICE)), func(): msg = Delivery.buy_van(b, Game), 400)
			elif b.has("van"):
				col.add_child(Retro.banner("The van is out: %d boxes to %s. Watch it on the map." % [int(b.van.qty), Business.mname(b.van.to, "")], Retro.GREEN))
			else:
				col.add_child(Retro.label("Load up to %d boxes of one thing. Bulk sells at 90%% of street price, with no daily limit." % Delivery.VAN_CAP, 15, Retro.DIM))
				var gr := HFlowContainer.new()
				col.add_child(gr)
				for g in Business.GOODS:
					if Business.stock_of(b, g) > 0:
						var gg: String = g
						_btn(gr, ("> " if van_good == gg else "") + "%s (%d)" % [Business.GOODS[g].name.get_slice(" ", 0), Business.stock_of(b, g)], func(): van_good = gg, 150)
				var dr := HFlowContainer.new()
				col.add_child(dr)
				for d in Business.MARKETS:
					var dd: String = d
					_btn(dr, ("> " if van_to == dd else "") + Business.mname(d), func(): van_to = dd, 170)
				var rr := HFlowContainer.new()
				col.add_child(rr)
				for rk in Delivery.ROUTES:
					var rkk: String = rk
					_btn(rr, ("> " if van_route == rkk else "") + Delivery.ROUTES[rk].name, func(): van_route = rkk, 200,
						"Faster, but cops stop vans here. Heat makes it worse." if rk == "main" else "Slower, and hijackers like dark alleys.")
				var driver := _man()
				_btn(col, "Send the van (%s driving)" % (Game._short(driver) if driver != "" else "you"), func(): msg = Delivery.start(b, Game, van_good, van_to, van_route, driver), 400)
		"make":
			var ls: Array = Production.lines(b)
			for i in ls.size():
				var l: Dictionary = ls[i]
				var card := Retro.card()
				var cc: VBoxContainer = card.get_child(0)
				col.add_child(card)
				var pd: Dictionary = Production.PRODUCTS[l.product]
				var who := ", ".join(l.workers.map(func(w): return Game._short(w))) if not l.workers.is_empty() else "nobody (it barely moves)"
				var head := HBoxContainer.new()
				head.add_theme_constant_override("separation", 10)
				head.add_child(BizPic.tile(str(pd.good), 56))
				var hl2 := Retro.label("%s  ·  %s %d%%" % [pd.name.to_upper(), pd.stages[int(l.stage)], roundi(float(l.progress) * 100.0)], 24, Retro.EDGE, true)
				hl2.custom_minimum_size.x = 360
				hl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				head.add_child(hl2)
				cc.add_child(head)
				cc.add_child(_bar(float(l.progress), Retro.GREEN))
				cc.add_child(Retro.label("Working: %s  ·  Care %d%%" % [who, roundi(float(l.care) * 100.0)], 15))
				cc.add_child(Retro.label("Supplies %d%%  ·  %s" % [roundi(float(l.get("supplies", 1.0)) * 100.0), Production.EQUIP_NAMES[int(l.get("equip", 0))]], 15, Retro.HOT if float(l.get("supplies", 1.0)) < 0.25 else Retro.DIM))
				var row := HFlowContainer.new()
				cc.add_child(row)
				var li: int = i
				var free := ""
				if Game.crew != null:
					for id in Game.crew.alive_ids():
						if not id in Production.busy(b):
							free = id
							break
				_btn(row, "Put %s on it" % (Game._short(free) if free != "" else "someone"), func(): msg = Production.assign(b, Game, li, free), 180)
				_btn(row, "Take one off", func(): msg = Production.unassign(b, li), 130)
				_btn(row, "Lend a hand (1 hour)", func(): msg = Production.tend(b, Game, li), 190)
				_btn(row, "Harvest", func(): msg = Production.harvest(b, Game, li, rng), 110)
				var rs := HFlowContainer.new()
				cc.add_child(rs)
				var scost := Production.supply_cost(l)
				_btn(rs, "Buy supplies $%s" % Retro.fmt(int(scost)), func(): msg = Production.resupply(b, Game, li, "buy", "", rng), 200, "Safe and instant.")
				_btn(rs, "Steal a truck (risk %s)" % Contracts.risk(Game, "convoy", _man()).replace("Low", "Low").to_lower(), func(): msg = Production.resupply(b, Game, li, "steal", _man(), rng), 260, "Free supplies. A man goes out; he can get hurt or caught, and heat rises.")
				_btn(rs, "Take it on credit", func(): msg = Production.resupply(b, Game, li, "credit", "", rng), 190, "Nothing now. Marco wants 30% more next week.")
				if int(l.get("staff", 0)) < 2:
					_btn(rs, "Add a work station $%s" % Retro.fmt(int(Production.staff_cost(l))), func(): msg = Production.add_station(b, Game, li), 230, "Room for one more person on this line.")
				if int(l.get("equip", 0)) < Production.MAX_EQUIP:
					_btn(rs, "%s $%s" % [Production.EQUIP_NAMES[int(l.get("equip", 0)) + 1], Retro.fmt(int(Production.equip_cost(l)))], func(): msg = Production.equip(b, Game, li), 260, "Faster production and bigger yield.")
			col.add_child(Retro.section("Start a new line"))
			var where := HFlowContainer.new()
			col.add_child(where)
			for sk2 in [""] + Sites.owned(b):
				var sk3: String = sk2
				_btn(where, ("> " if setup_site == sk3 else "") + ("Main hideout" if sk3 == "" else Sites.SITES[sk3].name) + " (%d/%d lines)" % [Production.at_site(b, sk3).size(), Production.floor_space(b, sk3)], func(): setup_site = sk3, 420, "Pick where the next line goes.")
			for pk in Production.PRODUCTS:
				var pp: String = pk
				var pd2: Dictionary = Production.PRODUCTS[pk]
				_btn(col, "Set up a %s: $%s (needs a %s)" % [pd2.name.to_lower(), Retro.fmt(int(pd2.cost)), Business.STORAGE[int(pd2.min_storage)].name.to_lower()], func(): msg = Production.setup(b, Game, pp, setup_site), 600)
			col.add_child(Retro.label("Workers make it grow. Their skill and your care decide the quality. Low quality can turn into a bad batch.", 14, Retro.DIM))
		"hire":
			col.add_child(Retro.label("This week's faces at the garage. You get a report, not the truth. Ask up to %d questions each: answers sharpen the report." % Hiring.MAX_ASKS, 15, Retro.DIM))
			for cid in Hiring.pool(Game):
				var id: String = cid
				var hc := Retro.card()
				col.add_child(hc)
				var hrow := HBoxContainer.new()
				hrow.add_theme_constant_override("separation", 12)
				var pt := Portrait.new()
				pt.person = id
				pt.frame = Portrait.Frame.POLAROID
				pt.custom_minimum_size = Vector2(72, 92)
				hrow.add_child(pt)
				var rl := Retro.label(Hiring.report(Game, id), 16)
				rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				rl.custom_minimum_size.x = 300
				hrow.add_child(rl)
				hc.get_child(0).add_child(hrow)
				var row := HFlowContainer.new()
				hc.get_child(0).add_child(row)
				for pk in Hiring.PROMPTS:
					var pr: String = pk
					if not pr in Hiring.asked(Game, id) and Hiring.asked(Game, id).size() < Hiring.MAX_ASKS:
						_btn(row, Hiring.PROMPTS[pr], func(): msg = Hiring.ask(Game, id, pr), 200)
				_btn(row, "Hire", func(): msg = Hiring.hire(Game, id), 110)
			if Game.crew != null and not Game.facts.get("hires", {}).is_empty():
				col.add_child(Retro.label("Your hires: " + ", ".join(Game.facts.hires.values().map(func(h): return h.name)), 15, Retro.DIM))
		"depots":
			WarehousePanel.build(self, col, b)
		"cutaway":
			col.add_child(Retro.label("Click rubble to dig out a room. Pick a room below, then click an empty slot. Production rooms are your lines; people on a line work there.", 14, Retro.DIM))
			var cut := HideoutBuilder.new(b)
			cut.pick = cut_pick
			cut.message.connect(func(t: String):
				msg = t
				cut_pick = ""
				_build())
			col.add_child(cut)
			var trow := HFlowContainer.new()
			col.add_child(trow)
			cut.tray_buttons(trow, func():
				cut_pick = cut.pick
				_build())
			if cut.pick != "":
				col.add_child(Retro.label("Placing: " + cut.pick, 14, Retro.EDGE))
		"heat":
			HeatPanel.build(self, col, b, rng)
		"empire":
			EmpirePanel.build(self, col, b)
		"fronts":
			FrontsPanel.build(self, col, b, rng)
		"nightlife":
			NightlifePanel.build(self, col, b, rng)
		"casino":
			CasinoOwnPanel.build(self, col)
		"turf", "report":
			TurfPanel.build(self, col, b, tab, rng)
	if msg != "":
		col.add_child(Retro.banner(msg, Retro.EDGE))
	var bottom := HFlowContainer.new()
	col.add_child(bottom)
	_btn(bottom, "End the day", func():
		if int(b.get("guide", 0)) == 3:
			b.guide = 4
		msg = Game.sleep(), 260)
	var close := Retro.button("Close (B)", 200)
	close.pressed.connect(func(): visible = false)
	bottom.add_child(close)
	var vp := get_viewport().get_visible_rect().size
	var maxw := vp.x * 0.94 - 80
	var maxh := vp.y * 0.92 - 70
	col.custom_minimum_size = Vector2(minf(clampf(vp.x * 0.62, 760.0, 1040.0), maxw), 0) # wider on big windows, 760 on small ones
	size = Vector2.ZERO
	await get_tree().process_frame
	if not is_instance_valid(col):
		return
	var cm := col.get_combined_minimum_size()
	scroll.custom_minimum_size = Vector2(minf(cm.x, maxw), minf(maxf(cm.y, vp.y * 0.62), maxh)) # steady height so tabs do not jump
	size = Vector2.ZERO
	await get_tree().process_frame
	size = get_combined_minimum_size()
	position = ((vp - size) / 2).max(Vector2.ZERO)
