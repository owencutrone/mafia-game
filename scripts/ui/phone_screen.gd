class_name PhoneScreen
extends CanvasLayer
## The phone in your hand (P): a handheld device with an app grid, like GTA. Apps: Messages,
## Contacts, Jobs, Notes, Gangs. Esc or P closes it. Texts and calls still pop up on their own (phone.gd).

const APPS := [
	["messages", "Messages", Color("2a9d8f")], ["contacts", "Contacts", Color("e9c46a")],
	["jobs", "Jobs", Color("e76f51")], ["notes", "Notes", Color("8d6cab")],
	["gangs", "Gangs", Color("4a7fb5")], ["cash", "Wallet", Color("5fbf7a")],
	["cars", "Cars", Color("d9a441")], ["homes", "Homes", Color("c4604a")],
]

var _screen := VBoxContainer.new()
var _body := VBoxContainer.new()
var _clock := Retro.label("", 14, Retro.TEXT)
var _app := ""


func _ready() -> void:
	layer = 17
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var body := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0d0b0a")
	sb.set_corner_radius_all(40)
	sb.set_border_width_all(4)
	sb.border_color = Retro.CREAM
	sb.set_content_margin_all(18)
	sb.shadow_color = Color(0, 0, 0, 0.7)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(10, 10)
	body.add_theme_stylebox_override("panel", sb)
	body.custom_minimum_size = Vector2(400, 700)
	center.add_child(body)
	_screen.add_theme_constant_override("separation", 10)
	body.add_child(_screen)


func open() -> void:
	_app = ""
	_draw()
	visible = true
	get_tree().paused = true
	Audio.play_sfx("phone_unlock")


func close() -> void:
	visible = false
	get_tree().paused = false
	Audio.play_sfx("phone_lock")


func _draw() -> void:
	for c in _screen.get_children():
		c.queue_free()
	var bar := HBoxContainer.new()
	_clock.text = Clock.label(Game.hour())
	_clock.autowrap_mode = TextServer.AUTOWRAP_OFF
	_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _clock.get_parent() != null:
		_clock.get_parent().remove_child(_clock)
	bar.add_child(_clock)
	var net := Retro.label("MADE MAN  ·  5G", 12, Retro.DIM)
	net.autowrap_mode = TextServer.AUTOWRAP_OFF
	bar.add_child(net)
	_screen.add_child(bar)
	if _app == "":
		_home()
	else:
		_page()
	var home := ColorRect.new() # home bar: tap to go back / close
	home.color = Color(1, 1, 1, 0.5)
	home.custom_minimum_size = Vector2(120, 5)
	home.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_screen.add_child(home)


func _home() -> void:
	_screen.add_child(Retro.label("%s  ·  $%d" % [Weather.DAYS[Weather.weekday(Game.day)], Game.money], 30, Retro.EDGE, true))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_screen.add_child(grid)
	for a in APPS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(92, 92)
		for k in ["normal", "hover", "pressed", "focus"]:
			var s := StyleBoxFlat.new()
			s.bg_color = a[2].lightened(0.15) if k == "hover" else a[2]
			s.set_corner_radius_all(22)
			b.add_theme_stylebox_override(k, s)
		var ic := PhoneIcon.new()
		ic.kind = a[0]
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		var id: String = a[0]
		b.pressed.connect(func():
			Audio.play_sfx("phone_tap")
			if id == "cars" or id == "homes": # shop windows pause the game themselves
				close()
				if id == "cars":
					ShopPanel.open_cars(get_parent(), true)
				else:
					ShopPanel.open_homes(get_parent())
				return
			_app = id
			_draw())
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 4)
		cell.add_child(b)
		var l := Retro.label(a[1], 14, Retro.TEXT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(l)
		grid.add_child(cell)


func _page() -> void:
	var head := HBoxContainer.new()
	var back := Retro.button("< Home", 110)
	back.pressed.connect(func():
		_app = ""
		_draw())
	head.add_child(back)
	var name_: String = ""
	for a in APPS:
		if a[0] == _app:
			name_ = a[1]
	var t := Retro.label(name_, 26, Retro.EDGE, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(t)
	_screen.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_screen.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	scroll.add_child(v)
	match _app:
		"messages": _messages(v)
		"contacts": _contacts(v)
		"jobs": _jobs(v)
		"notes": _notes(v)
		"gangs": _gangs(v)
		"cash": _wallet(v)


func _bubble(title: String, text: String, hot := false) -> Control:
	var p := PanelContainer.new()
	var s := Retro.box(Color(1, 1, 1, 0.08), Retro.HOT if hot else Retro.EDGE, 14, 12)
	s.border_width_top = 1
	s.shadow_size = 0
	p.add_theme_stylebox_override("panel", s)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 2)
	p.add_child(c)
	var h := Retro.label(title, 12, Retro.DIM)
	h.autowrap_mode = TextServer.AUTOWRAP_OFF
	c.add_child(h)
	c.add_child(Retro.label(text, 15, Retro.TEXT))
	return p


func _messages(v: VBoxContainer) -> void:
	if Game.text_log.is_empty():
		v.add_child(Retro.label("No messages yet.", 15, Retro.DIM))
	for i in range(Game.text_log.size() - 1, maxi(-1, Game.text_log.size() - 15), -1):
		var m: Dictionary = Game.text_log[i]
		v.add_child(_bubble("%s  ·  Day %d" % [Game.person_name(m.id), int(m.day)], m.text))


func _contacts(v: VBoxContainer) -> void:
	var any := false
	for id in Game.PEOPLE:
		var st: Dictionary = Game.people[id]
		if not st.met:
			continue
		any = true
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var face := Portrait.new()
		face.person = id
		face.round_frame = true
		face.custom_minimum_size = Vector2(52, 52)
		row.add_child(face)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		var d: Dictionary = Game.PEOPLE[id]
		var nm := Retro.label(d.name, 18, Retro.TEXT, true)
		nm.autowrap_mode = TextServer.AUTOWRAP_OFF
		col.add_child(nm)
		var status := "Deceased" if not st.alive else "%s  ·  %s" % [d.role, Game.feeling(st.rel)]
		col.add_child(Retro.label(status, 12, Retro.HOT if not st.alive else Retro.DIM))
		row.add_child(col)
		v.add_child(row)
	if not any:
		v.add_child(Retro.label("Nobody yet. Go meet people.", 15, Retro.DIM))


func _jobs(v: VBoxContainer) -> void:
	var word := Desk.danger_stamp(int(Game.job.get("danger", 1)))
	v.add_child(_bubble("CURRENT JOB  ·  " + word, "%s\n%s" % [Game.job.get("title", "Nothing on the books"), Game.job.get("text", "Enjoy the quiet. It won't last.")]))
	var done: int = (Game.facts.get("side_done", []) as Array).size()
	v.add_child(Retro.label("Favours and errands done: %d" % done, 14, Retro.DIM))


func _notes(v: VBoxContainer) -> void:
	if Game.memories.is_empty():
		v.add_child(Retro.label("Nothing written down yet.", 15, Retro.DIM))
	for i in range(Game.memories.size() - 1, maxi(-1, Game.memories.size() - 13), -1):
		v.add_child(_bubble("NOTE", Game.memories[i]))


func _gangs(v: VBoxContainer) -> void:
	for f in Game.FACTIONS:
		var fd: Dictionary = Game.FACTIONS[f]
		var you := "  (yours)" if f == Game.gang else ""
		v.add_child(_bubble(fd.name.to_upper() + you, Game.stance(Game.reps[f])))


func _wallet(v: VBoxContainer) -> void:
	v.add_child(_bubble("CASH ON HAND", "$%d" % Game.money))
	v.add_child(_bubble("RANK", "%s  ·  Respect %d" % [Game.rank(), Game.respect]))


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or is_key(event)):
		close()
		get_viewport().set_input_as_handled()


static func is_key(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_P
