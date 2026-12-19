class_name BusinessPanel
extends PanelContainer
## Part 2 business screen (reads/writes Game.facts.biz through Business). Open with B in the city
## or from Your Apartment. Tabs: Sell, Buy, Hideout. "End the day" runs the sleep tick.

var tab := "sell"
var market := "H"
var msg := ""
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	add_theme_stylebox_override("panel", Retro.box())
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open() -> void:
	if not Game.facts.has("biz"):
		return
	visible = true
	msg = ""
	_build()
	Audio.ui_open()


func _b() -> Dictionary:
	return Game.facts.biz


func _btn(col: Control, text: String, f: Callable, wide := 260) -> void:
	var b := Retro.button(text, wide)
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
	var tabs := HBoxContainer.new()
	col.add_child(tabs)
	for t in [["sell", "Sell"], ["buy", "Buy stock"], ["home", "Hideout & bills"]]:
		var tid: String = t[0]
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
				_btn(col, "Sell %s: $%d each here (have %d)" % [Business.GOODS[g].name, Business.price(b, market, g), n],
					func(): msg = Business.sell(b, Game, market, gg, 3), 700)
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
					_btn(row, "%s $%d" % [Business.SUPPLIERS[s].name, Business.buy_cost(g, s)], func(): msg = Business.buy(b, Game, gg, ss, rng), 230)
			col.add_child(Retro.label("%d boxes a lot. Lenny is cheap, but his batches go bad more often. Old Marco costs more and almost never lets you down." % Business.BUY_LOT, 14, Retro.DIM))
		"home":
			var i := int(b.storage) + 1
			if i < Business.STORAGE.size():
				var nx: Dictionary = Business.STORAGE[i]
				_btn(col, "Move to a %s: $%d (%d boxes, rent $%d/week)" % [nx.name.to_lower(), int(nx.price), int(nx.cap), int(nx.rent)], func(): msg = Business.upgrade(b, Game), 700)
			if int(b.debt) > 0:
				_btn(col, "Pay back Fat Benny", func(): msg = Business.repay(b, Game), 700)
			col.add_child(Retro.label("Bills are due every 7 days (%d days to go): rent, crew wages, the sergeant's envelope (grows with heat), loan interest." % (7 - int(b.week_day)), 15, Retro.DIM))
			for l in b.ledger:
				col.add_child(Retro.label("  Last week: %s  $%d" % [l[0], int(l[1])], 14, Retro.DIM))
	if msg != "":
		col.add_child(Retro.label(msg, 16, Retro.EDGE))
	var bottom := HBoxContainer.new()
	col.add_child(bottom)
	_btn(bottom, "End the day", func(): msg = Game.sleep(), 260)
	var close := Retro.button("Close (B)", 200)
	close.pressed.connect(func(): visible = false)
	bottom.add_child(close)
	size = Vector2.ZERO
	await get_tree().process_frame
	size = get_combined_minimum_size()
	var vp := get_viewport().get_visible_rect().size
	position = (vp - size) / 2
