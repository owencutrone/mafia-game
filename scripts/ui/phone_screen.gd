class_name PhoneScreen
extends CanvasLayer
## The phone in your hand (P): a handheld device with an app grid, like GTA. Apps: Messages,
## Contacts, Jobs, Notes, Gangs. Esc or P closes it. Texts and calls still pop up on their own (phone.gd).

const APPS := [
	["messages", "Messages", Color("2a9d8f")], ["contacts", "Contacts", Color("e9c46a")],
	["jobs", "Jobs", Color("e76f51")], ["notes", "Notes", Color("8d6cab")],
	["gangs", "Gangs", Color("4a7fb5")], ["cash", "Wallet", Color("5fbf7a")],
	["cars", "Cars", Color("d9a441")], ["homes", "Homes", Color("c4604a")],
	["life", "Life", Color("b8527a")], ["services", "Services", Color("3d8c8c")], ["heists", "Heists", Color("b5483a")],
]

var _screen := VBoxContainer.new()
var _body := VBoxContainer.new()
var _clock := Retro.label("", 14, Retro.TEXT)
var _app := ""
var _svc := "" # the service page open in Services
var _msg := "" # what the last call or prep said
var _rng := RandomNumberGenerator.new()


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
	_svc = ""
	_msg = ""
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
		if a[0] in ["services", "heists"] and not Services.available(Game):
			continue # Part 2 only: you need a business first
		if a[0] == "life" and not Lifestyle.available(Game):
			continue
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
			if id == "cars" or id == "homes" or id == "life": # shop windows pause the game themselves
				close()
				if id == "cars":
					ShopPanel.open_cars(get_parent(), true)
				elif id == "life":
					ShopPanel.open_life(get_parent(), "homes")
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
		if _app == "services" and _svc != "":
			_svc = ""
		else:
			_app = ""
		_msg = ""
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
		"services": _services(v)
		"heists": _heists(v)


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
	_waypoint_section(v)


## Waypoint: mark the job, or any place in a part of town you know, and see how far it is.
func _waypoint_section(v: VBoxContainer) -> void:
	var c := Waypoint.shared_city()
	var nb := Territory.neighbors(c)
	var from: Vector2i = Game.player_tile
	v.add_child(Retro.label("WAYPOINT", 12, Retro.HOT))
	var cur := Waypoint.custom()
	if not cur.is_empty():
		var tg: Array = Waypoint.targets(c, nb).filter(func(x): return x.kind == "wp")
		v.add_child(_bubble("YOUR WAYPOINT", "%s\n%s" % [cur.name, Waypoint.how_far(c, from, tg[0])], true))
		var clr := Retro.button("Clear waypoint", 0)
		clr.pressed.connect(func():
			Waypoint.clear_custom()
			_draw())
		v.add_child(clr)
	else:
		v.add_child(Retro.label("None set. Pick a place, or Ctrl-click the map.", 14, Retro.DIM))
	var ids: Array = c.places.keys().filter(func(id): return LandmarkPins.is_famous(id) or Game.knows_district(c.district_key(Vector2i(c.places[id].rect.position) / City.BLOCK)))
	ids.sort_custom(func(a, b): return Vector2(from).distance_to(Vector2(c.places[a].door)) < Vector2(from).distance_to(Vector2(c.places[b].door)))
	var famous: Array = ids.filter(func(id): return LandmarkPins.is_famous(id))
	var rest: Array = ids.filter(func(id): return not LandmarkPins.is_famous(id))
	for id in famous + rest.slice(0, 13):
		var pid: String = id
		var pl: Dictionary = c.places[pid]
		var d := Waypoint.fmt_dist(Vector2(from).distance_to(Vector2(pl.door)))
		var b := Retro.button("%s  ·  %s" % [pl.name, d], 0)
		b.pressed.connect(func():
			Waypoint.set_custom(pl.door, pl.name)
			_draw())
		v.add_child(b)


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


func _opt_row(v: VBoxContainer, d: Dictionary, f: Callable) -> void:
	var risk: String = d.get("risk", "")
	var head := "%s   $%d%s" % [d.name, int(d.cost), ("   ·   Risk: " + risk) if risk != "" else ""]
	var b := Retro.button(head, 340)
	b.disabled = not d.ok
	b.tooltip_text = d.why if not d.ok else d.desc
	b.pressed.connect(func():
		f.call()
		_draw())
	v.add_child(b)
	v.add_child(Retro.label(d.desc if d.ok else d.why, 12, Retro.DIM if d.ok else Retro.HOT))


func _say(v: VBoxContainer) -> void:
	if _msg != "":
		v.add_child(_bubble("DONE", _msg, true))


func _services(v: VBoxContainer) -> void:
	_say(v)
	if _svc == "":
		for sid in Services.LIST:
			var d: Dictionary = Services.LIST[sid]
			var b := Retro.button("%s  ·  %s" % [d.name, d.who], 340)
			b.pressed.connect(func():
				_svc = sid
				_msg = ""
				_draw())
			v.add_child(b)
			v.add_child(Retro.label(d.blurb, 12, Retro.DIM))
		return
	v.add_child(Retro.label("%s  ·  $%d" % [Services.LIST[_svc].name, Game.money], 18, Retro.EDGE, true))
	if _svc == "evidence":
		_evidence(v)
		return
	if _svc == "payoffs":
		_payoffs(v)
		return
	for d in Services.options(Game, _svc):
		_opt_row(v, d, func():
			_msg = Services.use(Game, _svc, d.id, _rng)
			if Game.facts.has("taxi_to"):
				close())


func _evidence(v: VBoxContainer) -> void:
	var t := Evidence.board(Game)
	if t.is_empty():
		v.add_child(Retro.label("The board is empty. Nothing happened. Nothing ever happens.", 13, Retro.DIM))
		return
	v.add_child(Retro.label("%d on the board. Cops lean on it: pressure %d of 3. Files close after %d days." % [t.size(), Evidence.pressure(Game), Evidence.EXPIRE], 13, Retro.DIM))
	for i in t.size():
		var k: String = t[i].kind
		v.add_child(Retro.label("%s  ·  day %d  ·  %s" % [Evidence.KINDS[k].name, int(t[i].day), Evidence.KINDS[k].tip], 13, Retro.TEXT))
		for cid in Evidence.CLEANERS:
			var idx := i
			var cl: String = cid
			var b := Retro.button("%s: $%d" % [Evidence.CLEANERS[cl].name, Evidence.price(Game, k, cl)], 340)
			b.pressed.connect(func():
				_msg = Evidence.remove(Game, idx, cl, _rng)
				_draw())
			v.add_child(b)


func _payoffs(v: VBoxContainer) -> void:
	v.add_child(Retro.label("Paid slots are billed with the weekly bills. Can't cover them and they all lapse.", 13, Retro.DIM))
	for id in Payoffs.SLOTS:
		var pid: String = id
		var on := Payoffs.paid(Game, pid)
		var b := Retro.button("%s: $%d/wk  [%s]" % [Payoffs.SLOTS[pid].name, Payoffs.price(Game, pid), "PAID" if on else "off"], 340)
		b.pressed.connect(func():
			_msg = Payoffs.toggle(Game, pid)
			_draw())
		v.add_child(b)
		v.add_child(Retro.label(Payoffs.SLOTS[pid].help, 12, Retro.DIM))


func _heists(v: VBoxContainer) -> void:
	_say(v)
	var p := HeistJob.plan(Game)
	if p.is_empty():
		v.add_child(Retro.label("Pick a target. Prep is optional, but it changes everything.", 13, Retro.DIM))
		for id in HeistJob.TARGETS:
			var t: Dictionary = HeistJob.TARGETS[id]
			var b := Retro.button("%s   ·   about $%d" % [t.name, int(t.pay)], 340)
			b.pressed.connect(func():
				_msg = HeistJob.start(Game, id)
				_draw())
			v.add_child(b)
			v.add_child(Retro.label(t.blurb, 12, Retro.DIM))
		return
	var t: Dictionary = HeistJob.TARGETS[p.target]
	v.add_child(_bubble(t.name.to_upper(), "Risk with your prep: %s\nScouting %d/2  ·  Getaway %d/3%s%s" % [HeistJob.risk_word(Game, p), int(p.intel), int(p.ride),
		"  ·  safecracker" if p.safecracker != "" else "", "  ·  inside man" if p.insider else ""], true))
	var gear: Array = Services.svc(Game).gear
	if not gear.is_empty():
		v.add_child(Retro.label("Gear: " + ", ".join(gear), 12, Retro.DIM))
	var group := ""
	for d in HeistJob.prep_options(Game):
		if d.group != group:
			group = d.group
			v.add_child(Retro.label(group, 16, Retro.EDGE, true))
		_opt_row(v, d, func(): _msg = HeistJob.prep(Game, d.id, _rng))
	v.add_child(Retro.label("Gear (vests, drills, jammers) comes from the Services app.", 12, Retro.DIM))
	var go := Retro.button("Go tonight", 340)
	go.pressed.connect(func():
		var why := HeistJob.launch(Game)
		if why != "":
			_msg = why
			_draw()
		else:
			close())
	v.add_child(go)
	var drop := Retro.button("Call it off", 340)
	drop.pressed.connect(func():
		HeistJob.cancel(Game)
		_msg = "Called off. The money you spent stays spent."
		_draw())
	v.add_child(drop)
