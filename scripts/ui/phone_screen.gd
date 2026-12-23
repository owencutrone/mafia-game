class_name PhoneScreen
extends CanvasLayer
## The phone in your hand (P): a modern handheld with a wallpaper, widget, app grid and dock.
## Apps: Messages, Contacts, Jobs, Notes, Gangs, Wallet, Cars, Homes, Services, Heists. Esc or P closes it.
## Texts and calls still pop up on their own (phone.gd). Look is in PK (phone_kit.gd).

const APPS := [
	["messages", "Messages", Color("34c759")], ["contacts", "Contacts", Color("ff9f0a")],
	["jobs", "Jobs", Color("ff453a")], ["notes", "Notes", Color("bf5af2")],
	["gangs", "Gangs", Color("0a84ff")], ["cash", "Wallet", Color("30d158")],
	["cars", "Cars", Color("ffb340")], ["homes", "Homes", Color("ff6b57")],
	["life", "Life", Color("d6477f")], ["stats", "Stats", Color("5e60ce")], ["medals", "Medals", Color("e9c46a")], ["perks", "Perks", Color("8ac926")], ["hustle", "Hustles", Color("f4a261")], ["services", "Services", Color("2ec4b6")], ["heists", "Heists", Color("e63946")], ["turf", "Turf", Color("c0713a")],
]
## Apps that open a shop window instead of a phone page.
const SHOP_APPS := ["cars", "homes", "life"]
const DOCK := ["messages", "contacts", "jobs", "cash"]
const PHONE := Vector2(392, 716)

var _screen := VBoxContainer.new()
var _app := ""
var _sky: Control
var _svc := "" # the service page open in Services
var _msg := "" # what the last call or prep said
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 17
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var body := PanelContainer.new() # the metal frame
	var sb := PK.sb(Color("1a1a1e"), 54, Color("5b5b63"), 9)
	sb.set_border_width_all(3)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 28
	sb.shadow_offset = Vector2(0, 12)
	body.add_theme_stylebox_override("panel", sb)
	body.custom_minimum_size = PHONE
	center.add_child(body)
	var glass := Panel.new() # the screen: clips the wallpaper to its rounded corners
	glass.add_theme_stylebox_override("panel", PK.sb(Color.BLACK, 44, Color(0, 0, 0, 0), 0))
	glass.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	body.add_child(glass)
	var wall := TextureRect.new()
	wall.texture = PK.gradient(Color("5a1f2b"), Color("0c0d14"))
	wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wall.stretch_mode = TextureRect.STRETCH_SCALE
	wall.set_anchors_preset(Control.PRESET_FULL_RECT)
	glass.add_child(wall)
	var sky := Skyline.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.add_child(sky)
	_sky = sky
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right"]:
		m.add_theme_constant_override("margin_" + k, 16)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 8)
	glass.add_child(m)
	_screen.add_theme_constant_override("separation", 10)
	m.add_child(_screen)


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
	var bar := StatusBar.new()
	bar.time = Clock.label(Game.hour())
	bar.custom_minimum_size = Vector2(0, 26)
	_screen.add_child(bar)
	_sky.modulate.a = 1.0 if _app == "" else 0.25
	if _app == "":
		_home()
	else:
		_page()
	var home := Button.new() # home bar: tap to go back / close
	home.flat = true
	home.custom_minimum_size = Vector2(0, 16)
	home.focus_mode = Control.FOCUS_NONE
	var pill := ColorRect.new()
	pill.color = Color(1, 1, 1, 0.7)
	pill.set_anchors_preset(Control.PRESET_CENTER)
	pill.custom_minimum_size = Vector2(130, 5)
	pill.size = Vector2(130, 5)
	pill.position = Vector2(-65, -2)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home.add_child(pill)
	home.pressed.connect(func():
		if _app == "":
			close()
		else:
			_go_back())
	_screen.add_child(home)


func _app_info(id: String) -> Array:
	for a in APPS:
		if a[0] == id:
			return a
	return []


func _icon(a: Array, px: float) -> Button:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(px, px)
	b.focus_mode = Control.FOCUS_ALL
	var ic := PhoneIcon.new()
	ic.kind = a[0]
	ic.tile = a[2]
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	b.mouse_entered.connect(func(): ic.modulate = Color(1.18, 1.18, 1.18))
	b.mouse_exited.connect(func(): ic.modulate = Color.WHITE)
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
	return b


func _home() -> void:
	# widget: big clock, day, cash and rank
	var w := PK.card(Color(0, 0, 0, 0), 16)
	_screen.add_child(w)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	w.add_child(col)
	var day := PK.text("%s  ·  DAY %d" % [Weather.DAYS[Weather.weekday(Game.day)].to_upper(), Game.day], 12, PK.MUTE, 700)
	day.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(day)
	col.add_child(PK.display(Clock.label(Game.hour()), 56))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_child(PK.chip("$" + Retro.fmt(Game.money), PK.GREEN))
	row.add_child(PK.chip(str(Game.rank()), PK.GOLD))
	col.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_screen.add_child(grid)
	for a in APPS:
		if a[0] in DOCK or (a[0] in ["services", "heists"] and not Services.available(Game)):
			continue # Part 2 only: you need a business first
		if a[0] == "life" and not Lifestyle.available(Game):
			continue
		if a[0] == "hustle" and not SideGames.available(Game):
			continue
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 5)
		cell.add_child(_icon(a, 74))
		var l := PK.text(a[1], 12, PK.WHITE, 600)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(l)
		grid.add_child(cell)
	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override("panel", PK.sb(Color(1, 1, 1, 0.14), 30, PK.LINE, 10))
	_screen.add_child(dock)
	var dr := HBoxContainer.new()
	dr.alignment = BoxContainer.ALIGNMENT_CENTER
	dr.add_theme_constant_override("separation", 16)
	dock.add_child(dr)
	for id in DOCK:
		dr.add_child(_icon(_app_info(id), 66))


func _go_back() -> void:
	if _app == "services" and _svc != "":
		_svc = ""
	else:
		_app = ""
	_msg = ""
	_draw()


func _page() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var back := Button.new()
	back.text = "‹"
	back.flat = true
	back.add_theme_font_size_override("font_size", 38)
	back.add_theme_color_override("font_color", PK.WHITE)
	back.add_theme_color_override("font_hover_color", PK.GOLD)
	back.custom_minimum_size = Vector2(34, 40)
	back.pressed.connect(_go_back)
	head.add_child(back)
	var a := _app_info(_app)
	var dot := PhoneIcon.new()
	dot.kind = _app
	dot.tile = a[2]
	dot.custom_minimum_size = Vector2(34, 34)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(dot)
	var ttl: String = a[1]
	if _app == "services" and _svc != "" and Services.LIST.has(_svc):
		ttl = Services.LIST[_svc].name # a sub-page names itself
	head.add_child(PK.display(ttl.to_upper(), 36 if ttl.length() < 14 else 28))
	_screen.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_screen.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 9)
	scroll.add_child(v)
	match _app:
		"messages": _messages(v)
		"contacts": _contacts(v)
		"jobs": _jobs(v)
		"notes": _notes(v)
		"gangs": _gangs(v)
		"turf": _turf(v)
		"cash": _wallet(v)
		"stats": _stats(v)
		"medals": _medals(v)
		"perks": _perks(v)
		"hustle": _hustle(v)
		"services": _services(v)
		"heists": _heists(v)


func _bubble(title: String, text: String, hot := false) -> Control:
	return PK.note(title, text, PK.RED if hot else Color(0, 0, 0, 0))


func _empty(v: VBoxContainer, t: String) -> void:
	var l := PK.text(t, 15, PK.MUTE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.y = 80
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.add_child(l)


func _messages(v: VBoxContainer) -> void:
	if Game.text_log.is_empty():
		_empty(v, "No messages yet.")
	for i in range(Game.text_log.size() - 1, maxi(-1, Game.text_log.size() - 15), -1):
		var m: Dictionary = Game.text_log[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		var face := Portrait.new()
		face.person = m.id
		face.round_frame = true
		face.custom_minimum_size = Vector2(44, 44)
		face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(face)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		var who := PK.text("%s  ·  Day %d" % [Game.person_name(m.id), int(m.day)], 11, PK.MUTE, 700)
		who.autowrap_mode = TextServer.AUTOWRAP_OFF
		col.add_child(who)
		col.add_child(PK.bubble(m.text, false, 262))
		row.add_child(col)
		v.add_child(row)


func _contacts(v: VBoxContainer) -> void:
	var any := false
	for id in Game.PEOPLE:
		var st: Dictionary = Game.people[id]
		if not st.met:
			continue
		any = true
		var card := PK.card(Color(0, 0, 0, 0), 8)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var face := Portrait.new()
		face.person = id
		face.round_frame = true
		face.custom_minimum_size = Vector2(54, 54)
		row.add_child(face)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var d: Dictionary = Game.PEOPLE[id]
		var nm := PK.text(d.name, 16, PK.WHITE, 700)
		col.add_child(nm)
		var line := HFlowContainer.new()
		line.add_theme_constant_override("h_separation", 6)
		if not st.alive:
			line.add_child(PK.chip("Deceased", PK.RED))
		else:
			var f: String = Game.feeling(st.rel)
			var fc: Color = PK.GREEN if st.rel > 15 else (PK.RED if st.rel < -15 else PK.GOLD)
			line.add_child(PK.chip(f, fc))
		col.add_child(line)
		col.add_child(PK.text(d.role, 12, PK.MUTE))
		row.add_child(col)
		v.add_child(card)
	if not any:
		_empty(v, "Nobody yet. Go meet people.")


func _jobs(v: VBoxContainer) -> void:
	var word := Desk.danger_stamp(int(Game.job.get("danger", 1)))
	var wc: Color = {"EASY": PK.GREEN, "FAIR": PK.GOLD, "RISKY": Color("ff8a3d"), "UGLY": PK.RED}.get(word, PK.GOLD)
	var c := PK.card(wc, 13)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	c.add_child(col)
	var top := HBoxContainer.new()
	var t := PK.text("CURRENT JOB", 11, PK.MUTE, 700)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(PK.chip(word, wc))
	col.add_child(top)
	col.add_child(PK.text(Game.job.get("title", "Nothing on the books"), 19, PK.WHITE, 800))
	col.add_child(PK.text(Game.job.get("text", "Enjoy the quiet. It won't last."), 14, PK.MUTE))
	v.add_child(c)
	var done: int = (Game.facts.get("side_done", []) as Array).size()
	v.add_child(PK.text("Favours and errands done: %d" % done, 12, PK.MUTE))
	_waypoint_section(v)


## Waypoint: mark the job, or any place in a part of town you know, and see how far it is.
func _waypoint_section(v: VBoxContainer) -> void:
	var c := Waypoint.shared_city()
	var nb := Territory.neighbors(c)
	var from: Vector2i = Game.player_tile
	v.add_child(PK.text("WAYPOINT", 11, PK.RED, 800))
	var cur := Waypoint.custom()
	if not cur.is_empty():
		var tg: Array = Waypoint.targets(c, nb).filter(func(x): return x.kind == "wp")
		v.add_child(PK.note("YOUR WAYPOINT", "%s\n%s" % [cur.name, Waypoint.how_far(c, from, tg[0])], PK.RED))
		var clr := PK.button("Clear waypoint")
		clr.pressed.connect(func():
			Waypoint.clear_custom()
			_draw())
		v.add_child(clr)
	else:
		v.add_child(PK.text("None set. Pick a place, or Ctrl-click the map.", 13, PK.MUTE))
	var ids: Array = c.places.keys().filter(func(id): return LandmarkPins.is_famous(id) or Game.knows_district(c.district_key(Vector2i(c.places[id].rect.position) / City.BLOCK)))
	ids.sort_custom(func(a, b): return Vector2(from).distance_to(Vector2(c.places[a].door)) < Vector2(from).distance_to(Vector2(c.places[b].door)))
	var famous: Array = ids.filter(func(id): return LandmarkPins.is_famous(id))
	var rest: Array = ids.filter(func(id): return not LandmarkPins.is_famous(id))
	for id in famous + rest.slice(0, 13):
		var pid: String = id
		var pl: Dictionary = c.places[pid]
		var d := Waypoint.fmt_dist(Vector2(from).distance_to(Vector2(pl.door)))
		var b := PK.button("%s   ·   %s" % [pl.name, d])
		b.pressed.connect(func():
			Waypoint.set_custom(pl.door, pl.name)
			_draw())
		v.add_child(b)


func _notes(v: VBoxContainer) -> void:
	if Game.memories.is_empty():
		_empty(v, "Nothing written down yet.")
	for i in range(Game.memories.size() - 1, maxi(-1, Game.memories.size() - 13), -1):
		v.add_child(PK.note("NOTE", Game.memories[i], PK.GOLD))


## Turf map: who holds which block, live from Turf, plus the day's war and your deals.
func _turf(v: VBoxContainer) -> void:
	var grid := TurfGrid.new()
	grid.custom_minimum_size = Vector2(360, 150)
	v.add_child(grid)
	var b: Dictionary = Game.facts.get("biz", {})
	var war := TurfLife.war_gang(b, Game.day)
	if war != "":
		v.add_child(PK.chip("GANG WAR DAY: %s" % Game.FACTIONS[war].name, PK.RED))
	var own := TurfLife.owners()
	var count := {}
	for k in own:
		if own[k] != "":
			count[own[k]] = int(count.get(own[k], 0)) + 1
	for g in count:
		var card := PK.card(Territory.gang_color(g), 8)
		var line := "%s  ·  %d district%s" % [Territory.gang_name(g), count[g], "" if count[g] == 1 else "s"]
		if TurfLife.is_gang(g):
			line += "  ·  " + Game.stance(TurfLife.feeling(g))
			if TurfLife.suppressed(b, g):
				line += "  ·  deal"
		card.add_child(PK.text(line, 13, PK.WHITE, 600))
		v.add_child(card)


func _gangs(v: VBoxContainer) -> void:
	for f in Game.FACTIONS:
		var fd: Dictionary = Game.FACTIONS[f]
		var rep: int = int(Game.reps[f])
		var col: Color = PK.GREEN if rep > 15 else (PK.RED if rep < -15 else PK.GOLD)
		var card := PK.card(Color(fd.color), 10)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		if Game.PEOPLE.has(str(fd.get("boss", ""))):
			var face := Portrait.new() # the boss's face is the gang's picture
			face.person = str(fd.boss)
			face.round_frame = true
			face.custom_minimum_size = Vector2(56, 56)
			row.add_child(face)
		else: # no face for this boss yet: a coloured crest with the gang's initial
			var crest := PanelContainer.new()
			crest.custom_minimum_size = Vector2(56, 56)
			crest.add_theme_stylebox_override("panel", PK.sb(Color(fd.color).darkened(0.2), 28, Color(fd.color), 0))
			var ini := PK.display(str(fd.name).replace("The ", "").substr(0, 1), 34)
			ini.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ini.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			crest.add_child(ini)
			row.add_child(crest)
		var cc := VBoxContainer.new()
		cc.add_theme_constant_override("separation", 2)
		cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cc.add_child(PK.text(fd.name + ("  (yours)" if f == Game.gang else ""), 16, PK.WHITE, 700))
		cc.add_child(PK.text("%s  ·  %s" % [fd.culture, fd.leader], 12, PK.MUTE))
		cc.add_child(PK.chip(Game.stance(Game.reps[f]), col))
		row.add_child(cc)
		v.add_child(card)


func _hustle(v: VBoxContainer) -> void:
	_say(v)
	v.add_child(PK.text("Side work. Money for your hands, heat for your mistakes. Pays less if you repeat it today.", 12, PK.MUTE))
	for id in SideGames.HUSTLES:
		var g: Dictionary = SideGames.GAMES[id]
		var b := PK.button("%s   ·   %s" % [g.name, SideGames.quote(Game, id)])
		b.pressed.connect(func():
			visible = false
			_msg = await SideGames.run(self, id)
			visible = true
			_draw())
		v.add_child(b)
		v.add_child(PK.text(g.blurb, 12, PK.MUTE))
	v.add_child(PK.text("Driving challenges. You need a car; they start from where you are.", 12, PK.MUTE))
	for id in SideGames.DRIVES:
		var g2: Dictionary = SideGames.GAMES[id]
		var b2 := PK.button("%s   ·   %s" % [g2.name, SideGames.quote(Game, id)])
		b2.pressed.connect(func():
			var why := DriveEvents.why_not(Game, id)
			if why != "":
				_msg = why
				_draw()
				return
			Game.facts["start_drive"] = id
			visible = false)
		v.add_child(b2)
		v.add_child(PK.text(g2.blurb, 12, PK.MUTE))
	v.add_child(PK.text(Perro.t("Darts, pool, dice and the fight club are at the Anchor Pub. Nonna's stove and Jackson's chair have a job too."), 12, PK.MUTE))


func _stats(v: VBoxContainer) -> void:
	var b: Dictionary = Game.facts.get("biz", {})
	var met := 0
	var gone := 0
	for id in Game.people:
		if Game.people[id].met:
			met += 1
			if not Game.people[id].alive:
				gone += 1
	var rows: Array = [
		["DAY", str(Game.day), PK.WHITE], ["CASH", "$" + Retro.fmt(Game.money), PK.GREEN],
		["RANK", str(Game.rank()), PK.GOLD], ["RESPECT", str(Game.respect), PK.GOLD],
		["CREW", str(Game.crew.alive_ids().size()) if Game.crew != null else "0", PK.WHITE],
		["HEAT", str(roundi(float(b.get("heat", 0)))), PK.RED],
		["PEOPLE MET", str(met), PK.WHITE], ["LOST", str(gone), PK.RED],
		["FAVOURS DONE", str((Game.facts.get("side_done", []) as Array).size()), PK.WHITE],
		["EARNED, ALL TIME", "$" + Retro.fmt(int(Medals.life(Game).get("earned", 0))), PK.GREEN],
		["MEDALS", "%d / %d" % [Medals.earned(Game).size(), Medals.defs().size()], PK.GOLD]]
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 9)
	g.add_theme_constant_override("v_separation", 9)
	for r in rows:
		var c := PK.card(Color(0, 0, 0, 0), 12)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		c.add_child(col)
		col.add_child(PK.text(r[0], 10, PK.MUTE, 800))
		col.add_child(PK.display(r[1], 30, r[2]))
		g.add_child(c)
	v.add_child(g)


func _medals(v: VBoxContainer) -> void:
	Medals.check(Game)
	var have := Medals.earned(Game)
	var ever := Medals.meta_ids()
	if Game.is_perro() and Missions.st().get("ended", false):
		for l in Endgame.story_cards(Game):
			v.add_child(PK.note("AFTER THE END", l, PK.GOLD))
	v.add_child(PK.text("%d of %d medals this life. %d ever." % [have.size(), Medals.defs().size(), ever.size()], 12, PK.MUTE))
	for set_name in Medals.SETS:
		v.add_child(PK.text(set_name.to_upper(), 11, PK.GOLD, 800))
		for d in Medals.defs():
			if d.set != set_name:
				continue
			var got: bool = d.id in have
			v.add_child(PK.note(d.name if got else "???  " + d.name, (d.line + "  " if got and d.line != "" else "") + d.need, PK.GOLD if got else Color(0, 0, 0, 0)))


func _perks(v: VBoxContainer) -> void:
	_say(v)
	v.add_child(PK.note("PERK POINTS", "%d to spend. One per rank, one per 3 medals." % Perks.points(Game), PK.GOLD))
	for k in Perks.SKILLS:
		var d: Dictionary = Perks.SKILLS[k]
		var lv := Perks.level(Game, k)
		var b := PK.button("%s  %s  (%d/%d)" % [d.name, "●".repeat(lv) + "○".repeat(Perks.MAX - lv), lv, Perks.MAX])
		b.disabled = Perks.points(Game) <= 0 or lv >= Perks.MAX
		b.pressed.connect(func():
			_msg = Perks.spend(Game, k)
			_draw())
		v.add_child(b)
		v.add_child(PK.text(d.line, 12, PK.MUTE))


func _wallet(v: VBoxContainer) -> void:
	var c := PK.card(PK.GREEN, 16)
	var col := VBoxContainer.new()
	c.add_child(col)
	col.add_child(PK.text("CASH ON HAND", 11, PK.MUTE, 700))
	col.add_child(PK.display("$" + Retro.fmt(Game.money), 54, PK.GREEN))
	v.add_child(c)
	v.add_child(PK.note("RANK", "%s  ·  Respect %d" % [Game.rank(), Game.respect], PK.GOLD))


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or is_key(event)):
		close()
		get_viewport().set_input_as_handled()


static func is_key(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_P


func _opt_row(v: VBoxContainer, d: Dictionary, f: Callable) -> void:
	var risk: String = d.get("risk", "")
	var head := "%s   $%s%s" % [Perro.t(d.name), Retro.fmt(int(d.cost)), ("   ·   Risk: " + risk) if risk != "" else ""]
	var b := PK.button(head)
	b.disabled = not d.ok
	b.tooltip_text = Perro.t(d.why if not d.ok else d.desc)
	b.pressed.connect(func():
		f.call()
		_draw())
	v.add_child(b)
	v.add_child(PK.text(Perro.t(d.desc if d.ok else d.why), 12, PK.MUTE if d.ok else PK.RED))


func _say(v: VBoxContainer) -> void:
	if _msg != "":
		v.add_child(_bubble("DONE", _msg, true))


func _services(v: VBoxContainer) -> void:
	_say(v)
	if _svc == "":
		for sid in Services.LIST:
			var d: Dictionary = Services.LIST[sid]
			var b := PK.button(Perro.t("%s  ·  %s" % [d.name, d.who]))
			b.pressed.connect(func():
				_svc = sid
				_msg = ""
				_draw())
			v.add_child(b)
			v.add_child(PK.text(Perro.t(d.blurb), 12, PK.MUTE))
		return
	v.add_child(PK.text("%s  ·  $%s" % [Services.LIST[_svc].name, Retro.fmt(int(Game.money))], 18, PK.GOLD, 800))
	if _svc == "evidence":
		_evidence(v)
		return
	if _svc == "payoffs":
		_payoffs(v)
		return
	if _svc == "van":
		_van(v)
		return
	if _svc == "cover":
		v.add_child(PK.text(Cover.status(Game), 13, PK.MUTE))
	for d in Services.options(Game, _svc):
		_opt_row(v, d, func():
			_msg = Services.use(Game, _svc, d.id, _rng)
			if Game.facts.has("taxi_to"):
				close())


func _evidence(v: VBoxContainer) -> void:
	var t := Evidence.board(Game)
	if t.is_empty():
		_empty(v, "The board is empty. Nothing happened. Nothing ever happens.")
		return
	v.add_child(PK.text("%d on the board. Cops lean on it: pressure %d of 3. Files close after %d days." % [t.size(), Evidence.pressure(Game), Evidence.EXPIRE], 13, PK.MUTE))
	for i in t.size():
		var k: String = t[i].kind
		v.add_child(PK.note("%s  ·  DAY %d" % [Evidence.KINDS[k].name.to_upper(), int(t[i].day)], Evidence.KINDS[k].tip, PK.RED))
		for cid in Evidence.CLEANERS:
			var idx := i
			var cl: String = cid
			var b := PK.button("%s: $%s" % [Evidence.CLEANERS[cl].name, Retro.fmt(int(Evidence.price(Game, k, cl)))])
			b.pressed.connect(func():
				_msg = Evidence.remove(Game, idx, cl, _rng)
				_draw())
			v.add_child(b)


func _van(v: VBoxContainer) -> void:
	if not Surveillance.active(Game):
		v.add_child(Retro.label("No van outside. Enjoy it while it lasts.", 13, Retro.DIM))
		return
	for o in Surveillance.OPTS:
		var d: Dictionary = o.duplicate()
		d.ok = Game.money >= int(d.cost)
		d.why = "Costs $%s." % Retro.fmt(int(d.cost))
		var oid: String = d.id
		_opt_row(v, d, func(): _msg = Surveillance.use(Game, oid, _rng))


func _payoffs(v: VBoxContainer) -> void:
	v.add_child(PK.text("Paid slots are billed with the weekly bills. Can't cover them and they all lapse.", 13, PK.MUTE))
	for id in Payoffs.SLOTS:
		var pid: String = id
		var on := Payoffs.paid(Game, pid)
		var b := PK.button("%s: $%s/wk  [%s]" % [Payoffs.SLOTS[pid].name, Retro.fmt(int(Payoffs.price(Game, pid))), "PAID" if on else "off"], "ok" if on else "")
		b.pressed.connect(func():
			_msg = Payoffs.toggle(Game, pid)
			_draw())
		v.add_child(b)
		v.add_child(PK.text(Payoffs.SLOTS[pid].help, 12, PK.MUTE))


func _heists(v: VBoxContainer) -> void:
	_say(v)
	var p := HeistJob.plan(Game)
	if p.is_empty():
		v.add_child(PK.text("Pick a target. Prep is optional, but it changes everything.", 13, PK.MUTE))
		for id in HeistJob.TARGETS:
			var t: Dictionary = HeistJob.TARGETS[id]
			if t.has("needs") and not Game.facts.get(t.needs, false):
				continue
			var b := PK.button(str(t.name))
			b.pressed.connect(func():
				_msg = HeistJob.start(Game, id)
				_draw())
			v.add_child(b)
			v.add_child(PK.text("About $%s. %s" % [Retro.fmt(int(t.pay)), t.blurb], 12, PK.MUTE))
		return
	var t: Dictionary = HeistJob.TARGETS[p.target]
	v.add_child(_bubble(t.name.to_upper(), "Risk with your prep: %s\nScouting %d/2  ·  Getaway %d/3%s%s" % [HeistJob.risk_word(Game, p), int(p.intel), int(p.ride),
		"  ·  safecracker" if p.safecracker != "" else "", "  ·  inside man" if p.insider else ""], true))
	var gear: Array = Services.svc(Game).gear
	if not gear.is_empty():
		v.add_child(PK.text("Gear: " + ", ".join(gear), 12, PK.MUTE))
	var group := ""
	for d in HeistJob.prep_options(Game):
		if d.group != group:
			group = d.group
			v.add_child(PK.text(group, 16, PK.GOLD, 800))
		_opt_row(v, d, func(): _msg = HeistJob.prep(Game, d.id, _rng))
	v.add_child(PK.text("Gear (vests, drills, jammers) comes from the Services app.", 12, PK.MUTE))
	var go := PK.button("Go tonight", "go")
	go.pressed.connect(func():
		var why := HeistJob.launch(Game)
		if why != "":
			_msg = why
			_draw()
		else:
			close())
	v.add_child(go)
	var drop := PK.button("Call it off")
	drop.pressed.connect(func():
		HeistJob.cancel(Game)
		_msg = "Called off. The money you spent stays spent."
		_draw())
	v.add_child(drop)


## Status bar: time, camera pill, signal bars, 5G and a battery.
class StatusBar extends Control:
	var time := ""

	func _draw() -> void:
		var f: Font = MenuStyle.font(MenuStyle.SANS, 700)
		draw_string(f, Vector2(8, 19), time, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PK.WHITE)
		var r := Rect2(size.x / 2.0 - 40, 2, 80, 22)
		var s := StyleBoxFlat.new()
		s.bg_color = Color.BLACK
		s.set_corner_radius_all(11)
		s.draw(get_canvas_item(), r)
		draw_circle(Vector2(r.end.x - 13, r.position.y + 11), 3.5, Color("1b2a44"))
		var x := size.x - 74.0
		for i in 4:
			draw_rect(Rect2(x + i * 5, 19 - 4 - i * 3, 3, 4 + i * 3), PK.WHITE)
		draw_string(f, Vector2(x + 24, 19), "5G", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PK.WHITE)
		var b := StyleBoxFlat.new()
		b.bg_color = Color(0, 0, 0, 0)
		b.set_border_width_all(1)
		b.border_color = Color(1, 1, 1, 0.6)
		b.set_corner_radius_all(3)
		b.draw(get_canvas_item(), Rect2(size.x - 28, 8, 22, 11))
		draw_rect(Rect2(size.x - 26, 10, 15, 7), PK.GREEN)


## A faint city skyline at the bottom of the wallpaper, a few windows lit.
class Skyline extends Control:
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var x := -10.0
		while x < size.x:
			var w := rng.randf_range(26, 52)
			var h := rng.randf_range(90, 260)
			draw_rect(Rect2(x, size.y - h, w, h), Color(0.04, 0.04, 0.07, 0.8))
			for wy in range(int(size.y - h + 10), int(size.y - 12), 14):
				for wx in range(int(x + 6), int(x + w - 8), 10):
					if rng.randf() < 0.16:
						draw_rect(Rect2(wx, wy, 4, 6), Color(1, 0.8, 0.4, 0.5))
			x += w + 2.0
