class_name BusinessPanel
extends PanelContainer
## Part 2 business screen (reads/writes Game.facts.biz through Business). Open with B in the city
## or from Your Apartment. Tabs: Sell, Buy, Hideout. "End the day" runs the sleep tick.

var tab := "sell"
var van_good := "cigarettes"
var van_to := "D"
var van_route := "main"
var market := "H"
var msg := ""
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	add_theme_stylebox_override("panel", Retro.box())
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


## Guided first day: [hint, tab to show, done-check]. biz.guide counts finished steps.
const GUIDE := [
	["Step 1 of 4: buy your first stock. Old Marco costs more, but his batches are clean.", "buy"],
	["Step 2 of 4: sell some on the street. Pick a district, then sell. Downtown pays best.", "sell"],
	["Step 3 of 4: look at your hideout and bills. Rent is due every 7 days.", "home"],
	["Step 4 of 4: end the day. Prices move overnight, and the morning paper says why.", ""],
]


## Tabs in display order. The first four are open on day one; the rest unlock as the player gets there.
const TABS := [["sell", "Sell"], ["buy", "Buy stock"], ["make", "Production"], ["hire", "Hire"], ["home", "Hideout & bills"], ["van", "Deliveries"], ["turf", "Turf & rivals"], ["heat", "Heat & hideout"], ["report", "Weekly report"]]


## Is a tab shown yet? Day one shows 4. Bills after the guide, the rest by day or when they matter.
static func tab_unlocked(id: String, b: Dictionary, day: int) -> bool:
	match id:
		"sell", "buy", "make", "hire":
			return true
		"home":
			return int(b.get("guide", 0)) >= 2 or day >= 2
		"van":
			return b.has("van") or day >= 4
		"turf", "report":
			return day >= 4
		"heat":
			return float(b.get("heat", 0)) > 0 or day >= 4
	return true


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


func _btn(col: Control, text: String, f: Callable, wide := 260, tip := "") -> void:
	var b := Retro.button(text, wide)
	b.tooltip_text = tip
	b.pressed.connect(func():
		f.call()
		_build())
	col.add_child(b)


func _build() -> void:
	for c in get_children():
		c.queue_free()
	var b := _b()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.custom_minimum_size = Vector2(760, 0)
	add_child(col)
	var st: Dictionary = Business.storage(b)
	col.add_child(Retro.label("Your outfit  ·  Day %d" % Game.day, 26, Retro.EDGE, true))
	var info := "Cash $%d   ·   %s %d/%d boxes   ·   Heat %d   ·   Bills last %.1f weeks" % [Game.money, st.name, Business.stock(b), int(st.cap), roundi(float(b.heat)), Business.runway(b, Game)]
	if int(b.debt) > 0:
		info += "   ·   Owe Fat Benny $%d" % int(b.debt)
	col.add_child(Retro.label(info, 16))
	if str(b.news) != "":
		col.add_child(Retro.label("Today: " + str(b.news), 15, Retro.DIM))
	var prob := Business.problem(b, Game)
	if not prob.is_empty():
		col.add_child(Retro.label("PROBLEM: %s. %s" % [prob.title, prob.text], 16, Retro.HOT))
		var prow := HBoxContainer.new()
		col.add_child(prow)
		for oi in prob.options.size():
			var o: Dictionary = prob.options[oi]
			var idx: int = oi
			var cost: int = int(o.get("cost", 0))
			_btn(prow, o.text + (" ($%d)" % -cost if cost < 0 else (" (+$%d)" % cost if cost > 0 else "")), func(): msg = Business.solve(b, Game, idx), 240)
	var gs := _guide_step(b)
	if gs < GUIDE.size():
		col.add_child(Retro.label(GUIDE[gs][0], 17, Retro.HOT))
		var go: String = GUIDE[gs][1]
		if go != "" and go != tab:
			_btn(col, "Take me there", func(): tab = go; msg = "", 200)
	var tabs := HBoxContainer.new()
	col.add_child(tabs)
	for t in TABS:
		var tid: String = t[0]
		if not tab_unlocked(tid, b, Game.day):
			continue
		_btn(tabs, ("> " if tab == tid else "") + t[1], func(): tab = tid; msg = "", 180)
	match tab:
		"sell":
			var mk := HBoxContainer.new()
			col.add_child(mk)
			for d in Business.MARKETS:
				var dd: String = d
				_btn(mk, ("> " if market == dd else "") + Business.MARKET_NAMES[dd], func(): market = dd, 180)
			col.add_child(Retro.label("Selling yourself on the street: %d of %d boxes left today. Reputation here: %d." % [Business.STREET_PER_DAY - int(b.sold_today), Business.STREET_PER_DAY, roundi(float(b.rep[market]))], 15, Retro.DIM))
			for g in Business.GOODS:
				var n := Business.stock_of(b, g)
				if n == 0:
					continue
				var gg: String = g
				var row := HBoxContainer.new()
				col.add_child(row)
				_btn(row, "Sell %s: $%d here (have %d)" % [Business.GOODS[g].name, Business.price(b, market, g), n],
					func(): msg = Business.sell(b, Game, market, gg, 3), 440, _tip("sell", "street"))
				_btn(row, "Runner", func(): msg = BizOptions.runner(b, Game, market, gg, 3, _man(), rng), 130, _tip("sell", "runner"))
				_btn(row, "Fence all", func(): msg = BizOptions.fence(b, Game, gg), 150, _tip("sell", "fence"))
			if Business.stock(b) == 0:
				col.add_child(Retro.label("Nothing in stock. Buy some first.", 15, Retro.DIM))
		"buy":
			for g in Business.GOODS:
				var row := HBoxContainer.new()
				col.add_child(row)
				row.add_child(Retro.label(Business.GOODS[g].name, 15))
				for s in Business.SUPPLIERS:
					var gg: String = g
					var ss: String = s
					_btn(row, "%s $%d" % [Business.SUPPLIERS[s].name, Business.buy_cost(g, s)], func(): msg = Business.buy(b, Game, gg, ss, rng), 200, _tip("supply", "buy_" + ss))
				var g2: String = g
				if BizOptions.STEAL_DANGER.has(g2):
					_btn(row, "Hijack", func(): msg = BizOptions.steal(b, Game, g2, _man(), rng), 110, _tip("supply", "steal"))
				_btn(row, "Credit", func(): msg = BizOptions.credit(b, Game, g2), 110, _tip("supply", "credit"))
			col.add_child(Retro.label("%d boxes a lot. Lenny is cheap, but his batches go bad more often. Old Marco costs more and almost never lets you down." % Business.BUY_LOT, 14, Retro.DIM))
		"home":
			var i := int(b.storage) + 1
			if i < Business.STORAGE.size():
				var nx: Dictionary = Business.STORAGE[i]
				_btn(col, "Move to a %s: $%d (%d boxes, rent $%d/week)" % [nx.name.to_lower(), int(nx.price), int(nx.cap), int(nx.rent)], func(): msg = Business.upgrade(b, Game), 700)
			var top := ""
			for g in Business.GOODS:
				if Business.stock_of(b, g) > 0:
					top = g
					break
			var stash := HBoxContainer.new()
			col.add_child(stash)
			if top != "":
				_btn(stash, "Stash 5 at a friend's", func(): msg = BizOptions.stash(b, top, 5, "friend"), 230, _tip("store", "friend"))
				_btn(stash, "Stash 5 in your trunk", func(): msg = BizOptions.stash(b, top, 5, "trunk"), 230, _tip("store", "trunk"))
			for sname in ["friend", "trunk"]:
				var sn: String = sname
				if BizOptions.stash_count(b, sn) > 0:
					_btn(stash, "Bring back (%s)" % sn, func(): msg = BizOptions.unstash(b, sn), 200)
			var cop := HBoxContainer.new()
			col.add_child(cop)
			if top != "":
				_btn(cop, "Pay the sergeant in boxes", func(): msg = BizOptions.bribe_in_goods(b, Game, top), 300, _tip("bribe", "goods"))
			_btn(cop, "Skip the sergeant this week", func(): msg = BizOptions.skip_bribe(b), 300, _tip("bribe", "skip"))
			if BizOptions.raid_warning(b):
				col.add_child(Retro.label("A raid is coming:", 16, Retro.HOT))
				var raid := HBoxContainer.new()
				col.add_child(raid)
				_btn(raid, "Move the stock tonight", func(): msg = BizOptions.move_before_raid(b, Game, _man(), rng), 260, _tip("raid", "move"))
				_btn(raid, "Pay off the captain", func(): msg = BizOptions.payoff_captain(b, Game), 230, _tip("raid", "payoff"))
			if int(b.debt) > 0:
				var loan := HBoxContainer.new()
				col.add_child(loan)
				_btn(loan, "Pay back Fat Benny", func(): msg = Business.repay(b, Game), 230, _tip("loan", "repay"))
				_btn(loan, "Work it off", func(): msg = BizOptions.work_off_debt(b, Game, _man(), rng), 180, _tip("loan", "work"))
				_btn(loan, "Dodge him", func(): msg = BizOptions.dodge_benny(b), 160, _tip("loan", "dodge"))
			col.add_child(Retro.label("Bills are due every 7 days (%d days to go): rent, crew wages, the sergeant's envelope (grows with heat), loan interest." % (7 - int(b.week_day)), 15, Retro.DIM))
			for l in b.ledger:
				col.add_child(Retro.label("  Last week: %s  $%d" % [l[0], int(l[1])], 14, Retro.DIM))
		"van":
			if not b.get("has_van", false):
				_btn(col, "Buy a delivery van ($%d)" % Delivery.VAN_PRICE, func(): msg = Delivery.buy_van(b, Game), 400)
			elif b.has("van"):
				col.add_child(Retro.label("The van is out: %d boxes to %s. Watch it on the map." % [int(b.van.qty), Business.MARKET_NAMES.get(b.van.to, "")], 16))
			else:
				col.add_child(Retro.label("Load up to %d boxes of one thing. Bulk sells at 90%% of street price, with no daily limit." % Delivery.VAN_CAP, 15, Retro.DIM))
				var gr := HBoxContainer.new()
				col.add_child(gr)
				for g in Business.GOODS:
					if Business.stock_of(b, g) > 0:
						var gg: String = g
						_btn(gr, ("> " if van_good == gg else "") + "%s (%d)" % [Business.GOODS[g].name.get_slice(" ", 0), Business.stock_of(b, g)], func(): van_good = gg, 150)
				var dr := HBoxContainer.new()
				col.add_child(dr)
				for d in Business.MARKETS:
					var dd: String = d
					_btn(dr, ("> " if van_to == dd else "") + Business.MARKET_NAMES[d], func(): van_to = dd, 170)
				var rr := HBoxContainer.new()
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
				var pd: Dictionary = Production.PRODUCTS[l.product]
				var who := ", ".join(l.workers.map(func(w): return Game._short(w))) if not l.workers.is_empty() else "nobody (it barely moves)"
				col.add_child(Retro.label("%s: %s, %d%%  ·  Working: %s  ·  Care %d%%" % [pd.name, pd.stages[int(l.stage)], roundi(float(l.progress) * 100.0), who, roundi(float(l.care) * 100.0)], 16))
				var row := HBoxContainer.new()
				col.add_child(row)
				var li: int = i
				var free := ""
				if Game.crew != null:
					for id in Game.crew.alive_ids():
						if not id in Production.busy(b):
							free = id
							break
				_btn(row, "Put %s on it" % (Game._short(free) if free != "" else "someone"), func(): msg = Production.assign(b, Game, li, free), 220)
				_btn(row, "Take one off", func(): msg = Production.unassign(b, li), 160)
				_btn(row, "Lend a hand (1 hour)", func(): msg = Production.tend(b, Game, li), 220)
				_btn(row, "Harvest", func(): msg = Production.harvest(b, Game, li, rng), 130)
			for pk in Production.PRODUCTS:
				var pp: String = pk
				var pd2: Dictionary = Production.PRODUCTS[pk]
				_btn(col, "Set up a %s: $%d (needs a %s)" % [pd2.name.to_lower(), int(pd2.cost), Business.STORAGE[int(pd2.min_storage)].name.to_lower()], func(): msg = Production.setup(b, Game, pp), 700)
			col.add_child(Retro.label("Workers make it grow. Their skill and your care decide the quality. Low quality can turn into a bad batch.", 14, Retro.DIM))
		"hire":
			col.add_child(Retro.label("This week's faces at the garage. You get a report, not the truth. Ask up to %d questions each: answers sharpen the report." % Hiring.MAX_ASKS, 15, Retro.DIM))
			for cid in Hiring.pool(Game):
				var id: String = cid
				col.add_child(Retro.label(Hiring.report(Game, id), 16))
				var row := HBoxContainer.new()
				col.add_child(row)
				for pk in Hiring.PROMPTS:
					var pr: String = pk
					if not pr in Hiring.asked(Game, id) and Hiring.asked(Game, id).size() < Hiring.MAX_ASKS:
						_btn(row, Hiring.PROMPTS[pr], func(): msg = Hiring.ask(Game, id, pr), 200)
				_btn(row, "Hire", func(): msg = Hiring.hire(Game, id), 110)
			if Game.crew != null and not Game.facts.get("hires", {}).is_empty():
				col.add_child(Retro.label("Your hires: " + ", ".join(Game.facts.hires.values().map(func(h): return h.name)), 15, Retro.DIM))
		"heat":
			HeatPanel.build(self, col, b, rng)
		"turf", "report":
			TurfPanel.build(self, col, b, tab, rng)
	if msg != "":
		col.add_child(Retro.label(msg, 16, Retro.EDGE))
	var bottom := HBoxContainer.new()
	col.add_child(bottom)
	_btn(bottom, "End the day", func():
		if int(b.get("guide", 0)) == 3:
			b.guide = 4
		msg = Game.sleep(), 260)
	var close := Retro.button("Close (B)", 200)
	close.pressed.connect(func(): visible = false)
	bottom.add_child(close)
	size = Vector2.ZERO
	await get_tree().process_frame
	size = get_combined_minimum_size()
	var vp := get_viewport().get_visible_rect().size
	position = (vp - size) / 2
