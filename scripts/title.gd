extends Node2D
## Start screen: the city drifts slowly behind the menu. New game, Continue, Settings, Quit.
## New game opens the gang choice (Santoro, Kim, Hernandez); picking one starts its intro.

const DRIFT := Vector2(14, 6) # pixels per second
const FAMILY := ["player", "sal", "lucia", "frankie", "joey", "angie"]

var view: Node2D
var cam := Camera2D.new()
var _menu := VBoxContainer.new()
var _gangs: Control
var _settings: SettingsPanel
var _city := City.new()
var _ui_root: Control


func _ready() -> void:
	Game.facts["hour"] = 20.5 # the title city is always a lit night: lamps, neon and glowing windows
	view = load("res://scripts/view/city_view.gd").new()
	view.show_player = false
	view.label_alpha = 0.0
	add_child(view)
	view.set_city(_city)
	cam.zoom = Vector2(0.85, 0.85)
	cam.position = _start_pos()
	add_child(cam)
	_build_ui()
	var bl := Label.new()
	var bf := FileAccess.open("res://launcher/build.txt", FileAccess.READ)
	bl.text = "Build: " + (bf.get_as_text().strip_edges() if bf else "unknown (not started from the launcher)")
	bl.add_theme_font_size_override("font_size", 14)
	bl.modulate = Color(1, 1, 1, 0.7)
	bl.position = Vector2(12, 8)
	add_child(bl)
	var fade := create_tween()
	_ui_root.modulate.a = 0.0
	fade.tween_property(_ui_root, "modulate:a", 1.0, 1.2)
	Audio.play_music("title")
	Audio.set_district("")


## The title drifts over the lit streets around Nonna Lucia's (the map has wide empty margins).
func _start_pos() -> Vector2:
	var door: Vector2i = _city.places["lucia"].door if _city.places.has("lucia") else Vector2i(40, 40)
	return Vector2(door) * view.TS - Vector2(500, 300)


func _process(delta: float) -> void:
	cam.position += DRIFT * delta
	if cam.position.x > view.size_px().x - 900 or cam.position.y > view.size_px().y - 500:
		cam.position = _start_pos()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.03, 0.06, 0.12)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 80 if side == "left" else 48)
	layer.add_child(margin)
	_ui_root = margin
	var holder := VBoxContainer.new()
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(holder)

	var card := Retro.panel()
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	holder.add_child(card)
	_menu.add_theme_constant_override("separation", 12)
	card.add_child(_menu)
	var logo := HBoxContainer.new() # one strong line: SANTO in gold, PERRO in mob red
	logo.add_theme_constant_override("separation", 16)
	var perro := Game.NEW_GAME_CAMPAIGN == "perro"
	for w in ([["SANTO", Retro.EDGE], ["PERRO", Retro.HOT]] if perro else [["MADE", Retro.EDGE], ["MAN", Retro.HOT]]):
		var lw := Retro.label(w[0], 76, w[1], true)
		lw.autowrap_mode = TextServer.AUTOWRAP_OFF
		logo.add_child(lw)
	_menu.add_child(logo)
	if perro:
		var sub := Retro.label("THE TERRACE SAINT", 26, Retro.EDGE, true)
		sub.autowrap_mode = TextServer.AUTOWRAP_OFF
		_menu.add_child(sub)
		var rule := ColorRect.new() # thin gold rule under the name
		rule.color = Retro.EDGE
		rule.custom_minimum_size = Vector2(0, 2)
		_menu.add_child(rule)
		_menu.add_child(Retro.label("Forty dollars. One duffel bag. A county that owes you nothing.", 14, Retro.HOT))
	else:
		_menu.add_child(Retro.label("From the bottom of the family to the top.", 16, Retro.DIM))
		_menu.add_child(Retro.label("A city. A family. A debt.", 14, Retro.HOT))
	if Game.NEW_GAME_CAMPAIGN != "perro": # the Santoro family faces belong to the dormant old story
		_menu.add_child(_family_strip())
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	_menu.add_child(spacer)
	var emp_b := Retro.button("Business Empire", 320)
	emp_b.tooltip_text = "No story. Start with a trailer and $300 and build a criminal business empire."
	emp_b.pressed.connect(_start_empire)
	_menu.add_child(emp_b)
	var new_b := Retro.button("Story mode", 320)
	if Game.NEW_GAME_CAMPAIGN == "perro":
		new_b.pressed.connect(_start_perro)
	else:
		new_b.pressed.connect(_show_gangs if Game.MULTI_FAMILY else _pick_ultimate.bind("romano"))
	_menu.add_child(new_b)
	if Game.MULTI_FAMILY and not Game.finished_families().is_empty():
		var again := Retro.button("Play another family", 320)
		again.tooltip_text = "You finished a story. Start over with any family, with $300 put aside."
		again.pressed.connect(_show_gangs)
		_menu.add_child(again)
	if Game.DEV_SKIP and _dev_menu(): # temporary testing aid, hidden from players
		var skip_b := Retro.button("[TEST] Skip to business", 320)
		skip_b.tooltip_text = "Testing only: start already in Part 2 (your own outfit)."
		skip_b.pressed.connect(_start_dev)
		_menu.add_child(skip_b)
	if PerroKeep.has_checkpoint():
		var rep := Retro.button("Replay The Cistern", 320)
		rep.tooltip_text = "Santo Perro: start again from the heist, with your choices so far."
		rep.pressed.connect(func():
			if PerroKeep.replay():
				_continue_loaded())
		_menu.add_child(rep)
	var cont := Retro.button("Continue", 320)
	cont.disabled = not Game.has_save()
	if cont.disabled:
		cont.tooltip_text = "No saved game yet. Start a New game first."
	cont.pressed.connect(_continue)
	_menu.add_child(cont)
	if Game.has_save():
		var last := Retro.label(Game.slot_info(Game.latest_slot()), 14, Retro.DIM)
		last.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_menu.add_child(last)
	if not PerroKeep.seen().is_empty():
		_menu.add_child(_ending_strip())
	var load_b := Retro.button("Load game", 320)
	load_b.disabled = not Game.has_save()
	if load_b.disabled:
		load_b.tooltip_text = "No saved game yet."
	load_b.pressed.connect(func(): _overlay(_slots_panel))
	_menu.add_child(load_b)
	var set_b := Retro.button("Settings", 320)
	set_b.pressed.connect(func():
		_menu.visible = false
		_settings.visible = true)
	_menu.add_child(set_b)
	var cred := Retro.button("Credits", 320)
	cred.pressed.connect(func(): _overlay(_credits_panel))
	_menu.add_child(cred)
	if Game.DEV_ARENA and _dev_menu():
		var arena_b := Retro.button("[TEST] Arena", 320)
		arena_b.pressed.connect(func(): Arena.start(get_tree()))
		_menu.add_child(arena_b)
	var quit := Retro.button("Quit", 320)
	quit.pressed.connect(func(): get_tree().quit())
	_menu.add_child(quit)
	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.back_pressed.connect(func():
		_settings.visible = false
		_menu.visible = true)
	card.get_child(0).add_sibling(_settings)
	var both := VBoxContainer.new()
	card.remove_child(_menu)
	card.remove_child(_settings)
	both.add_child(_menu)
	both.add_child(_settings)
	card.add_child(both)

	_gangs = _gang_picker()
	_gangs.visible = false
	layer.add_child(_gangs)


## Rocco and the Santoros, small, under the title: the family is the point.
func _family_strip() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for id in FAMILY:
		var p := Portrait.new()
		p.person = id
		p.custom_minimum_size = Vector2(52, 52)
		row.add_child(p)
	return row


func _gang_picker() -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var p := Retro.panel()
	center.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	p.add_child(col)
	col.add_child(Retro.label("CHOOSE YOUR FAMILY", 36, Retro.EDGE, true))
	col.add_child(Retro.label("Who you work for decides where you start, who you know, and who wants you dead.", 17, Retro.DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	for id in Game.FACTIONS:
		var f: Dictionary = Game.FACTIONS[id]
		if not f.playable:
			continue
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", Retro.box(Color("3a2618"), Color(f.color), 6, 16))
		c.custom_minimum_size = Vector2(330, 360)
		row.add_child(c)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		c.add_child(v)
		var stripe := ColorRect.new()
		stripe.color = Color(f.color)
		stripe.custom_minimum_size = Vector2(0, 10)
		v.add_child(stripe)
		v.add_child(Retro.label(f.name, 24, Color(f.color).lightened(0.2), true))
		v.add_child(Retro.label("%s  ·  led by %s" % [f.culture, f.leader], 15, Retro.DIM))
		var done: Dictionary = Game.finished_families()
		if done.has(id):
			v.add_child(Retro.label("Finished: " + str(done[id]), 15, Retro.HOT))
		elif not done.is_empty():
			v.add_child(Retro.label("Not played yet", 15, Retro.EDGE))
		var pitch := Retro.label(f.pitch, 17)
		pitch.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(pitch)
		var ready: bool = f.get("ready", false)
		var b := Retro.button("Start here" if ready else "Story coming soon", 0)
		b.disabled = not ready
		b.pressed.connect(func(): _pick_ultimate(id))
		v.add_child(b)
	var back := Retro.button("Back", 160)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func():
		_gangs.visible = false
		_menu.get_parent().get_parent().visible = true)
	col.add_child(back)
	return center


func _show_gangs() -> void:
	_menu.get_parent().get_parent().visible = false
	_gangs.visible = true


## Pick your one locked Ultimate (X-Factor) before the story starts.
func _pick_ultimate(gang_id: String) -> void:
	if not Crew.ABILITIES:
		_start(gang_id)
		return
	_gangs.visible = false
	_menu.get_parent().get_parent().visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gangs.get_parent().add_child(center)
	var p := Retro.panel()
	center.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	p.add_child(col)
	col.add_child(Retro.label("WHAT ARE YOU BEST AT?", 36, Retro.EDGE, true))
	col.add_child(Retro.label("Everyone in this city has one thing they're great at. Pick yours. It's locked for good.", 17, Retro.DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	for uid in Game.PLAYER_ULTIMATES:
		var u: Dictionary = Game.ultimate_info(uid)
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", Retro.box(Color("3a2618"), Retro.EDGE, 6, 16))
		c.custom_minimum_size = Vector2(300, 230)
		row.add_child(c)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		c.add_child(v)
		v.add_child(Retro.label(u.name, 26, Retro.EDGE, true))
		var d := Retro.label(u.desc, 17)
		d.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(d)
		var b := Retro.button("This is me", 0)
		b.pressed.connect(func(): _start(gang_id, uid))
		v.add_child(b)
	var back := Retro.button("Back", 160)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func():
		center.queue_free()
		_gangs.visible = Game.MULTI_FAMILY
		_menu.get_parent().get_parent().visible = not Game.MULTI_FAMILY)
	col.add_child(back)


func _start(id: String, ult := "") -> void:
	Game.save_slot = Game.free_slot() # never write over a story you're still playing, unless all slots are full
	Game.new_game(id, ult)
	if Game.gang == "romano": # the opening is a real scene: harbor, the restaurant kitchen, who Rocco is and why tonight matters
		await StoryScenes.play(self, "c1_dish_pit")
		Game.facts.intro_seen = true
	else:
		await IntroCard.play(self)
	if Game.location == "":
		get_tree().change_scene_to_file("res://scenes/city.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/interior.tscn")


func _start_perro() -> void:
	Game.save_slot = Game.free_slot()
	Game.new_game("jackson", "", false, "perro")
	get_tree().change_scene_to_file("res://scenes/city.tscn")


func _start_empire() -> void:
	Game.save_slot = Game.free_slot()
	Perro.start_empire()
	get_tree().change_scene_to_file("res://scenes/city.tscn")


func _start_dev() -> void: # temporary: see Game.DEV_SKIP
	Game.save_slot = Game.free_slot()
	Game.dev_skip_to_business()
	get_tree().change_scene_to_file("res://scenes/city.tscn")


## Shows a panel over the menu; the builder gets the column and a close callback.
func _overlay(build: Callable) -> void:
	var menu_box: Control = _menu.get_parent().get_parent()
	menu_box.visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gangs.get_parent().add_child(center)
	var p := Retro.panel()
	center.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	p.add_child(col)
	var close := func():
		center.queue_free()
		menu_box.visible = true
	build.call(col, close)
	var back := Retro.button("Back", 160)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(close)
	col.add_child(back)


func _slots_panel(col: VBoxContainer, close: Callable) -> void:
	col.add_child(Retro.label("LOAD GAME", 36, Retro.EDGE, true))
	for n in range(1, Game.SLOTS + 1):
		var d: Dictionary = Game.slot_summary(n)
		var slot: int = n
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		col.add_child(row)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Retro.box(Color("3a2618"), Retro.EDGE if n == Game.latest_slot() else Retro.DIM, 4, 10))
		card.custom_minimum_size = Vector2(600, 0)
		row.add_child(card)
		var inner := HBoxContainer.new()
		inner.add_theme_constant_override("separation", 14)
		card.add_child(inner)
		if d.is_empty() or d.get("damaged", false):
			inner.add_child(Retro.label("Slot %d:  %s" % [n, "empty" if d.is_empty() else "damaged save"], 18, Retro.DIM))
		else:
			inner.add_child(_photo(int(d.chapter)))
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 2)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			inner.add_child(v)
			v.add_child(Retro.label("SLOT %d  ·  %s" % [n, str(d.where).to_upper()], 20, Retro.EDGE, true))
			v.add_child(Retro.label("Rocco Santoro, %s" % d.rank, 16))
			v.add_child(Retro.label("Week %d   ·   $%s" % [d.week, Retro.fmt(int(d.money))], 16, Retro.DIM))
			var load_b := Retro.button("Load", 120)
			load_b.pressed.connect(func():
				if Game.load_game(slot):
					get_tree().change_scene_to_file("res://scenes/interior.tscn" if Game.location != "" else "res://scenes/city.tscn"))
			inner.add_child(load_b)
		if not d.is_empty():
			var del := Retro.button("Delete", 110)
			del.pressed.connect(func():
				if del.text == "Delete":
					del.text = "Sure?"
					return
				Game.delete_slot(slot)
				close.call()
				get_tree().reload_current_scene())
			row.add_child(del)


## The family photo on a save card: the more story you have lived, the more of the table is in it.
func _photo(chapter: int) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Retro.box(Color("f2e8d0"), Color("14100d"), 2, 4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	frame.add_child(row)
	for i in clampi(chapter + 1, 2, FAMILY.size()):
		var p := Portrait.new()
		p.person = FAMILY[i]
		p.custom_minimum_size = Vector2(40, 40)
		row.add_child(p)
	return frame


func _credits_panel(col: VBoxContainer, _close: Callable) -> void:
	var perro := Game.NEW_GAME_CAMPAIGN == "perro"
	col.add_child(Retro.label("SANTO PERRO" if perro else "MADE MAN", 44, Retro.EDGE, true))
	col.add_child(Retro.label("Shawn Price, Mama Edie and everyone on the Terrace thank you for coming by." if perro else "The Santoro family thanks you for coming to dinner.", 15, Retro.DIM))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 380)
	list.add_child(pad)
	for line in [
		["Created by", "Owen"],
		["Built with", "Claude (Anthropic)"],
		["Starring", "Shawn Price, Mama Edie, Moss, Lisa, Kee, Big Soup, Tito and Duque the dog"] if perro else ["Starring", "Rocco Santoro, Sal, Nonna Lucia, Uncle Frankie, Cousin Joey and Cousin Angie"],
		["Engine", "Godot Engine, godotengine.org (MIT license)"],
		["Fonts", "Bebas Neue and Inter (SIL Open Font License)"],
		["Music and sound", "Made for this game (CC0)"],
		["Thanks", "Everyone who washed a dish and dreamed bigger."],
	]:
		list.add_child(Retro.label(String(line[0]).to_upper(), 15, Retro.HOT))
		list.add_child(Retro.label(line[1], 20))
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 14)
		list.add_child(gap)
	var lic := Retro.label("Godot Engine: Copyright (c) 2014-present Godot Engine contributors; (c) 2007-2014 Juan Linietsky, Ariel Manzur. Licensed under the MIT license.", 12, Retro.DIM)
	lic.custom_minimum_size = Vector2(560, 0)
	list.add_child(lic)
	var end := Control.new()
	end.custom_minimum_size = Vector2(0, 300)
	list.add_child(end)
	# slow auto-roll; scrolling by hand or the wheel takes over
	var tw := scroll.create_tween()
	tw.tween_method(func(v: float): scroll.scroll_vertical = int(v), 0.0, 1400.0, 40.0)
	scroll.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton:
			tw.kill())


## Four silhouettes: each shows its ending's name once you have seen it.
func _ending_strip() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	var seen := PerroKeep.seen()
	for id in PerroKeep.ENDINGS:
		var l := Retro.label(PerroKeep.ENDINGS[id].capitalize() if id in seen else "? ? ?", 12, Retro.EDGE if id in seen else Retro.DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(l)
	return row


func _continue() -> void:
	if not Game.load_game(Game.latest_slot()):
		return
	_continue_loaded()


func _continue_loaded() -> void:
	get_tree().change_scene_to_file("res://scenes/interior.tscn" if Game.location != "" else "res://scenes/city.tscn")


## Test buttons show only when the game is started with --dev (or MADEMAN_DEV=1), never for players.
static func _dev_menu() -> bool:
	return OS.get_cmdline_user_args().has("--dev") or OS.get_cmdline_args().has("--dev") or OS.get_environment("MADEMAN_DEV") == "1"


## Esc steps back out of Settings, Load game, the family and ultimate pickers (same as their Back button).
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var b := _visible_back(self)
		if b != null:
			b.pressed.emit()
			get_viewport().set_input_as_handled()


func _visible_back(n: Node) -> Button:
	for c in n.get_children():
		if c is Button and c.text == "Back" and c.is_visible_in_tree() and not c.disabled:
			return c
		var r := _visible_back(c)
		if r != null:
			return r
	return null
