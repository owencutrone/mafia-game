class_name CorkBoard
extends CanvasLayer
## Full-screen detective cork board that replaces the People and Gangs panel.
## One board per gang (tabs along the top). Boss pinned at the top, then the right-hand man,
## then everyone else; red string joins each rank to the one above. People you have not met
## are blank "?" cards. Your own gang's boss and right-hand man are pinned from the start.
## Rank names/data from the builder thread can go in Game.PEOPLE[id].rank (shown on the card).

const CORK := Color("b98a5a")
const PAPER := Color("f1ead2")
const INK := Color("2a1d14")
const STRING := Color("c1272d")
## Right-hand man per gang where one exists yet.
const RIGHT_HAND := {"romano": "tony", "kim": "han", "hernandez": "mateo"}
const CARD := Vector2(150, 200)

var gang_id := ""
var _board: Control
var _tabs := HBoxContainer.new()
var _desk: Desk


## Pure and testable. Returns {"boss": id or "", "right": id or "", "rest": [ids]} for a gang id
## (gang "" = unaffiliated contacts: boss and right stay empty).
static func tiers(gang: String) -> Dictionary:
	var boss := ""
	var right := ""
	if gang != "":
		boss = str(Game.FACTIONS[gang].get("boss", ""))
		if boss == "":
			for id in Game.PEOPLE:
				if Game.PEOPLE[id].faction == gang and str(Game.PEOPLE[id].role).begins_with("Head of"):
					boss = id
		right = RIGHT_HAND.get(gang, "")
	var rest: Array = []
	for id in Game.PEOPLE:
		if id == "stranger" or id == boss or id == right:
			continue
		if Game.PEOPLE[id].faction == gang:
			rest.append(id)
	return {"boss": boss, "right": right, "rest": rest}


## A card shows a face only once you have met the person, except your own gang's top two.
static func is_pinned(id: String, gang: String) -> bool:
	if id == "" or not Game.people.has(id):
		return false
	if Game.people[id].met:
		return true
	var t := tiers(gang)
	return gang == Game.gang and (id == t.boss or id == t.right)


func _ready() -> void:
	layer = 17
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var bg := ColorRect.new()
	bg.color = CORK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_board = Control.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.draw.connect(_draw_strings)
	bg.add_child(_board)
	var bar := Slab.new(Retro.INK, Retro.CREAM, 14, 6, 4.0)
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 10
	bar.offset_right = -10
	bar.offset_top = 8
	add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	bar.add_child(row)
	_tabs.add_theme_constant_override("separation", 6)
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_tabs)
	var ledger := Retro.button("Ledger", 100)
	ledger.pressed.connect(_open_ledger)
	row.add_child(ledger)
	var x := Retro.button("Close", 90)
	x.pressed.connect(close)
	row.add_child(x)
	get_viewport().size_changed.connect(func(): if visible: _rebuild())


func open() -> void:
	if gang_id == "" or not Game.FACTIONS.has(gang_id):
		gang_id = Game.gang
	visible = true
	get_tree().paused = true
	_rebuild()
	Audio.ui_open()


func close() -> void:
	visible = false
	get_tree().paused = false
	Audio.ui_close()


func _open_ledger() -> void:
	close()
	if _desk == null:
		_desk = Desk.new()
		get_parent().add_child(_desk)
	_desk.open()


func _tab(label: String, id: String) -> void:
	var b := Retro.button(("> " if id == gang_id else "") + label, 0)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(func():
		gang_id = id
		_rebuild())
	_tabs.add_child(b)


var _links: Array = [] # [from Vector2, to Vector2] in board space


func _rebuild() -> void:
	for c in _tabs.get_children():
		c.queue_free()
	for f in Game.FACTIONS:
		_tab(str(Game.FACTIONS[f].name).replace("The ", "").split(" ")[0], f)
	_tab("Contacts", "")
	for c in _board.get_children():
		c.queue_free()
	_links = []
	var vp := get_viewport().get_visible_rect().size
	var t := tiers(gang_id)
	var title: String = Game.FACTIONS[gang_id].name if gang_id != "" else "Contacts and civilians"
	var tl := Retro.plate(title.to_upper(), Retro.HOT, Retro.CREAM, 34, 4)
	tl.position = Vector2(24, 64)
	_board.add_child(tl)
	var y0 := 110.0
	var gap := (vp.y - y0 - CARD.y - 20) / 2.0
	var boss_pos := Vector2(vp.x / 2, y0 + CARD.y / 2)
	var right_pos := Vector2(vp.x / 2, y0 + CARD.y / 2 + gap)
	var rest_y := y0 + CARD.y / 2 + gap * 2
	if gang_id != "":
		_pin(t.boss, boss_pos, "The Boss")
		_pin(t.right, right_pos, "Right hand")
		_links.append([boss_pos, right_pos])
	var rest: Array = t.rest
	var slots := maxi(rest.size(), 3 if gang_id != "" else 0)
	for i in slots:
		var px := vp.x / 2 + (i - (slots - 1) / 2.0) * (CARD.x + 20)
		var pos := Vector2(px, rest_y)
		_pin(rest[i] if i < rest.size() else "", pos, "")
		if gang_id != "":
			_links.append([right_pos, pos])
	if gang_id == "":
		_contact_grid(rest, vp)
	if gang_id == Game.gang:
		var me := Retro.plate("YOU: %s" % str(Game.rank()).to_upper(), Retro.INK, Retro.EDGE, 22, 3)
		me.position = Vector2(24, vp.y - 56)
		_board.add_child(me)
	_board.queue_redraw()


func _title(id: String, d: Dictionary) -> String:
	var r := Game.rank_of(id)
	return Game.rank_title(d.faction, r) if r >= 0 and d.faction != "" else "Contact"


func _contact_grid(ids: Array, vp: Vector2) -> void:
	var cols := maxi(1, int((vp.x - 60) / (CARD.x + 20)))
	for i in ids.size():
		_pin(ids[i], Vector2(50 + CARD.x / 2 + (i % cols) * (CARD.x + 20), 110 + CARD.y / 2 + (i / cols) * (CARD.y + 20)), "")


func _pin(id: String, center: Vector2, slot_label: String) -> void:
	var known := is_pinned(id, gang_id)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Retro.box(PAPER if known else PAPER.darkened(0.12), Color("b9a97f"), 2, 8))
	card.custom_minimum_size = CARD
	card.size = CARD
	card.position = center - CARD / 2
	card.pivot_offset = CARD / 2
	card.rotation_degrees = (hash(id + slot_label + str(center.x)) % 7) - 3.0
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	if known:
		var face := Portrait.new()
		face.frame = Portrait.Frame.POLAROID
		face.person = id
		face.custom_minimum_size = Vector2(0, 110)
		col.add_child(face)
		var d: Dictionary = Game.PEOPLE[id]
		col.add_child(Retro.label(str(d.name).to_upper(), 20, INK, true))
		var st: Dictionary = Game.people[id]
		var line: String = "DECEASED" if not st.alive else (_title(id, d) if st.met else "Not met yet")
		col.add_child(Retro.label(str(line), 13, Retro.HOT if not st.alive else INK.lightened(0.2)))
		if st.met:
			col.add_child(Retro.label(Game.feeling(st.rel) if st.alive else "", 13, INK.lightened(0.1)))
			card.tooltip_text = d.role
	else:
		var q := Retro.label("?", 70, INK.lightened(0.5), true)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(q)
		col.add_child(Retro.label(slot_label if slot_label != "" else "Unknown", 13, INK.lightened(0.4)))
	var pin := ColorRect.new()
	pin.color = STRING
	pin.size = Vector2(12, 12)
	pin.position = card.position + Vector2(CARD.x / 2 - 6, -4)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	_board.add_child(card)
	_board.add_child(pin) # a sibling: a PanelContainer would stretch it over the whole card


func _draw_strings() -> void:
	for l in _links:
		var a: Vector2 = l[0] + Vector2(0, -CARD.y / 2 + 2) # pin of the upper card
		var b: Vector2 = l[1] + Vector2(0, -CARD.y / 2 + 2) # pin of the lower card
		_board.draw_line(a, b, STRING.darkened(0.3), 5.0)
		_board.draw_line(a, b, STRING, 2.5)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
