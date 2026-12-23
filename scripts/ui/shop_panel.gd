class_name ShopPanel
extends CanvasLayer
## One list window for every place you spend money: stores, the car lot, the Cars and Homes phone apps.
## It only uses Retro (scripts/ui/retro.gd) for looks, so it follows the game's UI style automatically.
## rows: Callable -> Array of {id, name, desc, price, state}; buy: Callable(id) -> message.
## state: "buy" (button shows the price), "wear" / "drive" (free action), "worn" / "driving" / "owned" (disabled).

signal closed

var title := ""
var blurb := ""
var rows: Callable = func() -> Array: return []
var buy: Callable = func(_id: String) -> String: return ""
var extras: Array = [] # [label, Callable() -> String]
var _list: VBoxContainer
var _msg: Label
var _cash: HBoxContainer
var bought_sfx := "register" # played when a purchase takes money (homes use "keys")
var _was_paused := false


var _scroll: ScrollContainer
var _col: VBoxContainer


## A short window shrinks the list so the tab buttons and Leave stay on screen (the list scrolls instead).
func _process(_d: float) -> void:
	if _scroll == null:
		return
	var others := _col.get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	var avail := get_viewport().get_visible_rect().size.y - 70.0 - others
	_scroll.custom_minimum_size.y = clampf(avail, 100.0, 400.0)


## Keyboard and gamepad: focus the first buy button (or Leave) so arrows and Enter / A work at once.
func _focus_first(fallback: Button) -> void:
	for b in _list.find_children("", "Button", true, false):
		if not (b as Button).disabled:
			b.grab_focus()
			return
	fallback.grab_focus()


func _ready() -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := Retro.panel()
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := Retro.label(title.to_upper(), 38, Retro.EDGE, true)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	_cash = HBoxContainer.new()
	head.add_child(_cash)
	if blurb != "":
		var b := Retro.label(blurb, 16, Retro.DIM)
		b.custom_minimum_size = Vector2(620, 0)
		col.add_child(b)
	var scroll := ScrollContainer.new()
	_scroll = scroll
	_col = col
	scroll.custom_minimum_size = Vector2(640, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_msg = Retro.label("", 17, Retro.HOT)
	_msg.custom_minimum_size = Vector2(620, 0)
	col.add_child(_msg)
	var xbox: Container = col
	if extras.size() > 3: # many tabs: a wrapped row of small buttons
		xbox = HFlowContainer.new()
		xbox.custom_minimum_size = Vector2(640, 0)
		col.add_child(xbox)
	for e in extras:
		var eb := Retro.button(str(e[0]), 640 if extras.size() <= 3 else 100)
		var fn: Callable = e[1]
		eb.pressed.connect(func() -> void:
			_msg.text = fn.call()
			_refresh())
		xbox.add_child(eb)
	var close := Retro.button("Leave", 640)
	close.pressed.connect(_close)
	col.add_child(close)
	_refresh()
	_focus_first.call_deferred(close)
	Audio.ui_open()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()


func _refresh() -> void:
	for c in _cash.get_children():
		c.queue_free()
	_cash.add_child(Retro.money(Game.money, 28))
	for c in _list.get_children():
		c.queue_free()
	for r in rows.call():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var card := Retro.card(Retro.GREEN if str(r.state) in ["worn", "driving", "owned"] else Retro.EDGE)
		_list.add_child(card)
		card.get_child(0).add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(Retro.label(str(r.name).to_upper(), 26, Retro.TEXT, true))
		var d := Retro.label(str(r.desc), 14, Retro.DIM)
		d.custom_minimum_size = Vector2(440, 0)
		info.add_child(d)
		var st: String = r.state
		var label: String = {"wear": "Wear", "drive": "Drive", "worn": "Wearing", "driving": "Driving", "owned": "Owned"}.get(st, "$" + Retro.fmt(int(r.price)))
		var b := Retro.button(label, 150)
		b.disabled = st in ["worn", "driving", "owned"] or (st == "buy" and Game.money < int(r.price))
		var id: String = r.id
		b.pressed.connect(func() -> void:
			var before: int = Game.money
			_msg.text = buy.call(id)
			if Game.money < before:
				Audio.call(bought_sfx)
			elif b.disabled == false:
				Audio.menu_error() # nothing was bought
			_refresh())
		row.add_child(b)


# ---------- ready-made windows ----------
static func _open(parent: Node, panel: ShopPanel) -> ShopPanel:
	parent.add_child(panel)
	return panel


static func open_store(parent: Node, store: String) -> ShopPanel:
	var p := ShopPanel.new()
	p.title = Shops.STORES[store].name
	p.blurb = Shops.STORES[store].blurb
	p.rows = func() -> Array: return Shops.rows(Game, store)
	p.buy = func(id: String) -> String: return Shops.buy(Game, store, id)
	Audio.shop_bell()
	return _open(parent, p)


## Cape Marina: buy boats (they stay in your slip; runs and cruises are in the phone's Services app).
static func open_marina(parent: Node) -> ShopPanel:
	var p := ShopPanel.new()
	p.title = "Cape Marina"
	p.blurb = "Slip fees run 0.1% of the boat's price a day. Cargo runs and cruises: phone, Services, Marina."
	p.rows = func() -> Array:
		var out: Array = []
		for id in Boats.BOATS:
			var b: Dictionary = Boats.BOATS[id]
			out.append({"id": id, "name": str(b.name), "price": int(b.price), "desc": "%s  Cargo %d, speed %.1f." % [str(b.pitch), int(b.cargo), float(b.speed)], "state": "owned" if id in Boats.owned(Game) else "buy"})
		return out
	p.buy = func(id: String) -> String: return Boats.buy(Game, id)
	Audio.shop_bell()
	return _open(parent, p)


## The car lot (in person) or the Cars app (remote = true: $400 delivery, no test drive).
static func open_cars(parent: Node, remote: bool) -> ShopPanel:
	var p := ShopPanel.new()
	p.title = "Cars app" if remote else "Sunset Motors"
	p.blurb = "Delivered to your door for $%d extra. Or visit the lot and kick the tires." % Cars.DELIVERY_FEE if remote else "Walk the lot. Pick one. Sal the mechanic (no relation) is out back."
	p.rows = func() -> Array:
		var out: Array = []
		for cid in Cars.CARS:
			if cid == "beater":
				continue
			var c: Dictionary = Cars.CARS[cid]
			var heat: String = ["no heat", "a little heat", "some heat", "a lot of heat"][clampi(roundi(float(c.heat) * 2.0), 0, 3)]
			var st := "buy"
			if cid == Game.vehicle:
				st = "driving"
			elif cid in Cars.garage(Game):
				st = "drive"
			out.append({"id": cid, "name": str(c.name), "price": int(c.price) + (Cars.DELIVERY_FEE if remote else 0),
				"desc": "%s  %s  (%s)" % [str(c.pitch), Cars.stats_line(cid), heat], "state": st})
		return out
	p.buy = func(id: String) -> String:
		return Cars.buy_remote(Game, id) if remote else Cars.buy(Game, id)
	if not remote:
		p.extras.append(["Test drive the next car on the lot (1 hour)", func() -> String:
			if Game.facts.has("test_drive"):
				return StreetLeague.end_test_drive(Game)
			var lot: Array = []
			for cid in Cars.CARS:
				if not cid in Cars.garage(Game) and int(Cars.CARS[cid].price) > 0:
					lot.append(cid)
			if lot.is_empty():
				return "You own the whole lot."
			var i: int = int(Game.facts.get("showroom_i", 0)) % lot.size()
			Game.facts["showroom_i"] = i + 1
			return StreetLeague.test_drive(Game, lot[i])])
		p.extras.append(["Mechanic: tune-up ($%s)" % Retro.fmt(int(Cars.TUNE_PRICE)), func() -> String: return Cars.tune(Game)])
		p.extras.append(["Mechanic: repair bodywork ($%s)" % Retro.fmt(int(Cars.repair_cost(Game, Game.vehicle))), func() -> String: return Cars.repair(Game)])
		for m in Cars.MODS:
			p.extras.append(["Garage: %s ($%s)" % [Cars.MODS[m].name, Retro.fmt(int(Cars.MODS[m].price))], func() -> String: return Cars.install(Game, m)])
		p.extras.append(["Mechanic: patch flat tire ($%s)" % Retro.fmt(int(CarTrouble.PATCH_PRICE)), func() -> String: return CarTrouble.patch(Game)])
		p.extras.append(["Mechanic: new paint ($%s)" % Retro.fmt(int(Cars.PAINT_PRICE)), func() -> String: return Cars.respray(Game)])
	return _open(parent, p)


## The Homes app: buy buildings that pay rent every morning.
static func open_homes(parent: Node) -> ShopPanel:
	var p := ShopPanel.new()
	p.title = "Homes app"
	p.bought_sfx = "keys"
	p.blurb = "Buy a building, collect rent every morning. Currently earning $%s a day." % Retro.fmt(int(Property.daily_rent(Game)))
	p.rows = func() -> Array:
		var out: Array = []
		for pid in Property.PROPS:
			var d: Dictionary = Property.PROPS[pid]
			out.append({"id": pid, "name": str(d.name), "price": int(d.price),
				"desc": "%s Rent $%s a day." % [str(d.desc), Retro.fmt(int(d.rent))], "state": "owned" if pid in Property.owned(Game) else "buy"})
		return out
	p.buy = func(id: String) -> String: return Property.buy(Game, id)
	return _open(parent, p)


## The Life app: spend profits on homes, cars, style, nightlife, art, a yacht, giving, family, rest and security.
static func open_life(parent: Node, cat: String) -> ShopPanel:
	var p := ShopPanel.new()
	p.title = "Life: " + str(Lifestyle.CATS[cat])
	p.bought_sfx = "register"
	p.blurb = Lifestyle.summary(Game)
	p.rows = func() -> Array: return Lifestyle.rows(Game, cat)
	p.buy = func(id: String) -> String: return Lifestyle.buy(Game, id)
	for c in Lifestyle.CATS:
		if c == cat:
			continue
		var target: String = c
		p.extras.append(["-> " + str(Lifestyle.CATS[c]), func() -> String:
			p._close()
			open_life(parent, target)
			return ""])
	return _open(parent, p)
