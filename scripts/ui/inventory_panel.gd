class_name InventoryPanel
extends CanvasLayer
## The inventory window (I, or "Inventory" in the pause menu). Three slabs: On you, Car trunk, Hideout stash.
## Click a button on an item to move it. Crew list below: hand a gun or vest to a crewman.
## What you can reach depends on where you stand: city = you + car, hideout = you + car + stash, other rooms = you.

signal closed
var _where := "city"
var _body := VBoxContainer.new()
var _msg := Retro.label("", 15, Retro.DIM)
var _was_paused := false


static func where_now() -> String:
	if Game.location == "":
		return "city"
	return "hideout" if str(Game.location).begins_with("hideout") else "inside"


static func open(parent: Node) -> InventoryPanel:
	var p := InventoryPanel.new()
	parent.add_child(p)
	return p


func _ready() -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	_where = where_now()
	_was_paused = get_tree().paused
	get_tree().paused = true
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := Retro.panel()
	center.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(900, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_body)
	_draw()
	Audio.ui_open()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_I):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()


func _place_name(loc: String) -> String:
	return {"carry": "On you", "trunk": "Car trunk", "stash": "Hideout stash"}[loc]


func _draw() -> void:
	for c in _body.get_children():
		c.queue_free()
	var risk := Inventory.stop_risk(Game)
	_body.add_child(Retro.header("Inventory", Game.money, "Police risk if you are stopped today: %s" % risk if risk != "None" else "Nothing on you the law would care about."))
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(_msg)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	_body.add_child(cols)
	for loc in ["carry", "trunk", "stash"]:
		cols.add_child(_column(loc))
	_body.add_child(Retro.section("Crew loadouts"))
	var any := false
	for id in (Game.crew.alive_ids() if Game.crew != null else []):
		any = true
		_body.add_child(_crew_row(str(id)))
	if not any:
		_body.add_child(Retro.label("No crew yet. Hire from the hideout.", 14, Retro.DIM))
	var b := Retro.button("Close", 300)
	b.pressed.connect(_close)
	_body.add_child(b)


func _column(loc: String) -> Control:
	var reach: bool = loc in Inventory.PLACES[_where] and (loc != "trunk" or Inventory.has_trunk(Game))
	var card := Retro.card(Retro.EDGE if reach else Retro.DIM)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	card.get_child(0).add_child(v)
	var cap := Inventory.cap(Game, loc) if (loc != "trunk" or Inventory.has_trunk(Game)) else 0
	v.add_child(Retro.label("%s  %d/%d" % [_place_name(loc).to_upper(), Inventory.used(Game, loc) if cap > 0 else 0, cap], 20, Retro.TEXT, true))
	if not reach:
		v.add_child(Retro.label("No car." if loc == "trunk" and not Inventory.has_trunk(Game) else "Not here. Go to the %s." % ("hideout" if loc == "stash" else "car"), 13, Retro.DIM))
		return card
	var empty := true
	for id in Inventory.items_in(Game, loc):
		empty = false
		var it: Dictionary = Inventory.ITEMS[id]
		v.add_child(Retro.label("%s x%d" % [it.name, Inventory.count(Game, loc, id)], 16, Retro.TEXT))
		var row := HBoxContainer.new()
		v.add_child(row)
		for to in Inventory.PLACES[_where]:
			if to == loc or (to == "trunk" and not Inventory.has_trunk(Game)):
				continue
			var mb := Retro.button({"carry": "To you", "trunk": "To trunk", "stash": "To stash"}[to])
			var iid: String = id
			var f: String = loc
			var t: String = to
			mb.pressed.connect(func() -> void:
				_msg.text = Inventory.move(Game, _where, iid, f, t)
				_draw())
			row.add_child(mb)
	if empty:
		v.add_child(Retro.label("Empty.", 14, Retro.DIM))
	return card


func _crew_row(id: String) -> Control:
	var card := Retro.card(Retro.GREEN)
	var v := VBoxContainer.new()
	card.get_child(0).add_child(v)
	var lo: Dictionary = Inventory.loadout(Game, id)
	var gun: String = "none" if lo.gun == "" else str(Inventory.ITEMS[lo.gun].name).to_lower()
	var vest: String = "none" if lo.vest == "" else "vest"
	v.add_child(Retro.label("%s   ·   gun: %s   ·   vest: %s" % [Game.person_name(id), gun, vest], 16, Retro.TEXT))
	var row := HFlowContainer.new()
	v.add_child(row)
	for slot in ["gun", "vest"]:
		if lo[slot] != "":
			var tb := Retro.button("Take back " + slot)
			var s: String = slot
			tb.pressed.connect(func() -> void:
				_msg.text = Inventory.take_back(Game, id, s)
				_draw())
			row.add_child(tb)
	for from in ["carry", "stash"]:
		if not from in Inventory.PLACES[_where]:
			continue
		for iid in Inventory.items_in(Game, from):
			var gb := Retro.button("Give %s (from %s)" % [str(Inventory.ITEMS[iid].name).to_lower(), "you" if from == "carry" else "stash"])
			var item: String = iid
			var f: String = from
			gb.pressed.connect(func() -> void:
				_msg.text = Inventory.give(Game, _where, id, item, f)
				_draw())
			row.add_child(gb)
	return card
