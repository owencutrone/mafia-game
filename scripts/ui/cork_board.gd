class_name CorkBoard
extends CanvasLayer
## Full-screen detective cork board that replaces the People and Gangs panel.
## One board per gang you have met (tabs along the top). Boss at the top, then the right-hand man,
## then everyone else; red string joins each rank to the one above. People fill in as you learn them:
## heard of (name only), met (face, role, gang), met again (rank and who they answer to).
## Your starting family never appears; the outfit you found in Part 2 does.

const CORK := Color("b98a5a")
const PAPER := Color("f1ead2")
const INK := Color("2a1d14")
const STRING := Color("c1272d")
## Right-hand man per gang where one exists yet.
const RIGHT_HAND := {"romano": "tony", "kim": "han", "hernandez": "mateo"}
const CARD := Vector2(150, 200)
const OWN := "_own" # tab id for the outfit you found in Part 2

var gang_id := ""
var _board: Control
var _tabs := HBoxContainer.new()
var _desk: Desk


## Pure and testable. Returns {"boss": id or "", "right": id or "", "rest": [ids]} for a gang id
## (gang "" = unaffiliated contacts; OWN = your own Part 2 outfit: boss is "you").
static func tiers(gang: String) -> Dictionary:
	var boss := ""
	var right := ""
	var rest: Array = []
	if gang == OWN:
		boss = "you"
		if Game.crew != null:
			right = Game.crew.right_hand
		for id in own_members():
			if id != right:
				rest.append(id)
		return {"boss": boss, "right": right, "rest": rest}
	if gang != "":
		boss = str(Game.FACTIONS[gang].get("boss", ""))
		if boss == "":
			for id in Game.PEOPLE:
				if Game.PEOPLE[id].faction == gang and str(Game.PEOPLE[id].role).begins_with("Head of"):
					boss = id
		right = RIGHT_HAND.get(gang, "")
	for id in Game.PEOPLE:
		if id == "stranger" or id == boss or id == right:
			continue
		if Game.PEOPLE[id].faction == gang:
			rest.append(id)
	return {"boss": boss, "right": right, "rest": rest}


## Everyone who works for the outfit you founded: your crew and your hires.
static func own_members() -> Array:
	var out: Array = []
	if Game.crew != null:
		out.append_array(Game.crew.members.keys())
	for id in Game.facts.get("hires", {}):
		if not id in out:
			out.append(id)
	return out


## How much you know about a person: 0 nothing, 1 heard the name, 2 met (role, gang), 3 met twice (rank, ties).
static func know(id: String) -> int:
	if id == "you" or Game.facts.get("hires", {}).has(id):
		return 3
	if Game.people.has(id):
		var p: Dictionary = Game.people[id]
		return int(p.get("know", 2 if p.met else 0))
	return 0


## True when assets/portraits has a face for this id (PEOPLE, street regulars and hires all count).
static func has_portrait(id: String) -> bool:
	return id != "" and (ResourceLoader.exists("res://assets/portraits/%s_neutral.png" % id) or ResourceLoader.exists("res://assets/portraits/%s.png" % id))


## A face and name show once you have at least heard of them. Your starting family never shows.
static func is_pinned(id: String, gang := "") -> bool:
	return id != "" and know(id) >= 1 and (gang == OWN or not hidden(id))


## Rocco's starting family is his own: it never gets a board, and its people never show up as contacts.
static func hidden(id: String) -> bool:
	return Game.PEOPLE.has(id) and Game.PEOPLE[id].faction == Game.gang


## Tabs to show: gangs you have met someone from (never your starting family), your own outfit, and contacts.
static func visible_gangs() -> Array:
	var out: Array = []
	for f in Game.FACTIONS:
		if f == Game.gang:
			continue
		for id in Game.PEOPLE:
			if Game.PEOPLE[id].faction == f and know(id) >= 1:
				out.append(f)
				break
	if Game.owns_gang:
		out.push_front(OWN)
	return out


## Street regulars you have chatted with (content/street_people.json): [{id, name, role}].
static func street_contacts() -> Array:
	var out: Array = []
	var met: Array = Game.facts.get("street_met", [])
	for x in Game.content.get("street_people", {}).get("people", []):
		if x.id in met:
			out.append(x)
	return out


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
	var vis := visible_gangs()
	if not gang_id in vis and gang_id != "":
		gang_id = vis[0] if not vis.is_empty() else ""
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
	for f in visible_gangs():
		_tab("Your outfit" if f == OWN else str(Game.FACTIONS[f].name).replace("The ", "").split(" ")[0], f)
	_tab("Contacts", "")
	for c in _board.get_children():
		c.queue_free()
	_links = []
	var vp := get_viewport().get_visible_rect().size
	var t := tiers(gang_id)
	var title: String = "Contacts and civilians" if gang_id == "" else ("Your outfit" if gang_id == OWN else str(Game.FACTIONS[gang_id].name))
	var tl := Retro.plate(title.to_upper(), Retro.HOT, Retro.CREAM, 34, 4)
	tl.position = Vector2(24, 64)
	_board.add_child(tl)
	var y0 := 110.0
	var gap := (vp.y - y0 - CARD.y - 20) / 2.0
	var boss_pos := Vector2(vp.x / 2, y0 + CARD.y / 2)
	var right_pos := Vector2(vp.x / 2, y0 + CARD.y / 2 + gap)
	var rest_y := y0 + CARD.y / 2 + gap * 2
	var rest: Array = t.rest
	if gang_id != "":
		_pin(t.boss, boss_pos, "The Boss")
		_pin(t.right, right_pos, "Right hand")
		_links.append([boss_pos, right_pos])
		var slots := maxi(rest.size(), 3)
		for i in slots:
			var pos := Vector2(vp.x / 2 + (i - (slots - 1) / 2.0) * (CARD.x + 20), rest_y)
			_pin(rest[i] if i < rest.size() else "", pos, "")
			_links.append([right_pos, pos])
	else:
		var pinned: Array = rest.filter(func(id): return is_pinned(id, ""))
		_contact_grid(pinned, vp)
		if pinned.is_empty() and street_contacts().is_empty():
			var hint := Retro.plate("NOBODY PINNED YET. GO TALK TO PEOPLE.", Retro.CREAM, Retro.INK, 22, 3)
			hint.position = Vector2(50, 170)
			_board.add_child(hint)
	_board.queue_redraw()


## What a card says about someone: {name, role, faction, alive, rel, know, rank}. Street regulars and hires are not in PEOPLE.
func _info(id: String) -> Dictionary:
	if id == "you":
		return {"name": str(Game.HERO.name), "role": "Boss of your outfit", "faction": "", "alive": true, "rel": 0, "know": 3, "rank": ""}
	if Game.PEOPLE.has(id):
		var d: Dictionary = Game.PEOPLE[id]
		var st: Dictionary = Game.people[id]
		return {"name": d.name, "role": d.role, "faction": d.faction, "alive": st.alive, "rel": st.rel, "know": know(id),
			"rank": Game.rank_title(d.faction, Game.rank_of(id)) if Game.rank_of(id) >= 0 and d.faction != "" else ""}
	if Game.facts.get("hires", {}).has(id):
		var alive: bool = Game.crew == null or not Game.crew.members.has(id) or Game.crew.members[id].alive
		return {"name": Game.person_name(id), "role": "Works for you", "faction": "", "alive": alive, "rel": 0, "know": 3, "rank": ""}
	for x in street_contacts():
		if x.id == id:
			return {"name": x.name, "role": x.get("role", ""), "faction": "", "alive": true, "rel": 0, "know": 2, "rank": ""}
	return {}


## Who someone answers to, as far as you have learned it.
func _ties(id: String, d: Dictionary) -> String:
	var f: String = d.faction
	if f == "" or not Game.FACTIONS.has(f):
		return ""
	var t := tiers(f)
	if id == t.boss:
		return ""
	var up: String = t.boss if id == t.right else (t.right if t.right != "" else t.boss)
	if up == "" or not Game.PEOPLE.has(up):
		return ""
	return ("Right hand to %s" if id == t.right else "Works for %s") % str(Game.PEOPLE[up].name).get_slice(" ", 0).replace("\"", "")


func _contact_grid(ids: Array, vp: Vector2) -> void:
	var all: Array = ids.duplicate()
	for x in street_contacts():
		all.append(x.id)
	var cols := maxi(1, int((vp.x - 60) / (CARD.x + 20)))
	for i in all.size():
		_pin(all[i], Vector2(50 + CARD.x / 2 + (i % cols) * (CARD.x + 20), 150 + CARD.y / 2 + (i / cols) * (CARD.y + 20)), "")


func _pin(id: String, center: Vector2, slot_label: String) -> void:
	var info := _info(id) if id != "" else {}
	var lvl: int = int(info.get("know", 0)) if not info.is_empty() and (gang_id == OWN or not hidden(id)) else 0
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Retro.box(PAPER if lvl >= 1 else PAPER.darkened(0.12), Color("b9a97f"), 2, 8))
	card.custom_minimum_size = CARD
	card.size = CARD
	card.position = center - CARD / 2
	card.pivot_offset = CARD / 2
	card.rotation_degrees = (hash(id + slot_label + str(center.x)) % 7) - 3.0
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	if lvl >= 1:
		var face_ok: bool = lvl >= 2 and has_portrait(id)
		var face := Portrait.new()
		face.frame = Portrait.Frame.POLAROID
		face.person = id if face_ok else ""
		face.custom_minimum_size = Vector2(0, 110)
		col.add_child(face)
		if not face_ok:
			var q := Retro.label(("?" if lvl < 2 else str(info.name).left(1)), 60, INK.lightened(0.5), true)
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			face.add_child(q)
		col.add_child(Retro.label(str(info.name).to_upper(), 18, INK, true))
		var alive: bool = info.alive
		var gang_name: String = str(Game.FACTIONS[info.faction].name).replace("The ", "") if info.faction != "" and Game.FACTIONS.has(info.faction) else ""
		var l1: String = "DECEASED" if not alive else ("Heard of. Role unknown" if lvl < 2 else str(info.role))
		col.add_child(Retro.label(l1, 12, Retro.HOT if not alive else INK.lightened(0.2)))
		if lvl >= 2 and alive:
			col.add_child(Retro.label(gang_name if gang_name != "" else "No gang", 12, INK.lightened(0.15)))
			var more: String = (str(info.rank) if info.rank != "" else "") if lvl >= 3 else "Rank: ?"
			var ties := _ties(id, info) if lvl >= 3 else "Ties: ?"
			col.add_child(Retro.label((more + ("  ·  " if more != "" and ties != "" else "") + ties), 12, INK.lightened(0.3)))
			col.add_child(Retro.label(Game.feeling(int(info.rel)), 12, INK.lightened(0.1)))
			card.tooltip_text = str(info.role)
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
