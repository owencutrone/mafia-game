class_name Hud
extends CanvasLayer
## Top bar (money, respect and rank, day, what you carry), the current job card,
## People and Menu buttons, a hint line at the bottom, and pop-up news.

signal menu_pressed
signal phone_pressed

var hint := Retro.label("", 16, Retro.DIM)
var _cash_lbl := Retro.label("", 26, Retro.EDGE, true)
var _clock_lbl := Retro.label("", 18, Retro.TEXT, true)
var _day_lbl := Retro.label("", 12, Retro.DIM)
var _rank_lbl := Retro.label("", 15)
var _rank_bar := ProgressBar.new()
var _extra_lbl := Retro.label("", 14, Retro.DIM)
var _clock_icon := ClockIcon.new()
var _job_title := Retro.label("", 24, Retro.EDGE, true)
var _job_text := Retro.label("", 16)
var _toast: PanelContainer
var _toast_label := Retro.label("", 20, Retro.TEXT, true)
var _people_panel: PanelContainer
var _people_list := VBoxContainer.new()
var _shown_money := -1.0
var _target_money := -1 ## what the cash figure is heading to (floaters show the change against this, not the half-counted number)
var _money_tween: Tween
var _env: PanelContainer
var _env_box := VBoxContainer.new()
var objective := Callable() # scene gives {job, wp} text lines (Waypoint.city_lines / room_lines)
var arrows := WaypointArrows.new() # scene sets arrows.provider
var _obj_lbl := Retro.label("", 15, Color("8a1d14"), true)
var _wp_lbl := Retro.label("", 14, Color("1f5f99"), true)
var _obj_t := 0.0


func _ready() -> void:
	add_to_group("hud")
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.add_child(arrows)

	# top right: three stacked slabs. Cash (cream, big), clock (ink), rank (red ribbon with progress).
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 2)
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -26
	right.offset_top = 14
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right)
	for l in [_cash_lbl, _clock_lbl, _day_lbl, _rank_lbl, _extra_lbl]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var cash := Slab.new(Retro.CREAM, Retro.INK, 16, 4)
	cash.accent = Retro.HOT
	cash.size_flags_horizontal = Control.SIZE_SHRINK_END
	_cash_lbl.add_theme_font_size_override("font_size", 50)
	_cash_lbl.add_theme_color_override("font_color", Retro.INK)
	_cash_lbl.custom_minimum_size = Vector2(190, 0)
	_cash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cash.add_child(_cash_lbl)
	right.add_child(cash)
	var clock := Slab.new(Retro.INK, Retro.CREAM, 12, 5)
	clock.size_flags_horizontal = Control.SIZE_SHRINK_END
	clock.add_child(_clock_box())
	right.add_child(clock)
	var rank := Slab.new(Retro.HOT.darkened(0.15), Retro.CREAM, 12, 5)
	rank.size_flags_horizontal = Control.SIZE_SHRINK_END
	rank.add_child(_rank_box())
	right.add_child(rank)
	_extra_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	_extra_lbl.add_theme_constant_override("outline_size", 4)
	_extra_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_extra_lbl)

	# top left: three small buttons, then the job as a paper index card, stuck on at an angle
	var left := VBoxContainer.new()
	left.position = Vector2(18, 16)
	left.add_theme_constant_override("separation", 14)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	left.add_child(row)
	var people_b := Retro.button("People", 110)
	people_b.pressed.connect(toggle_people)
	row.add_child(people_b)
	var phone_b := Retro.button("Phone (P)", 120)
	phone_b.pressed.connect(func(): phone_pressed.emit())
	row.add_child(phone_b)
	var menu_b := Retro.button("Menu", 90)
	menu_b.pressed.connect(func(): menu_pressed.emit())
	row.add_child(menu_b)

	var job := Slab.new(Retro.CREAM, Color("b9a97f"), 0, 12)
	job.accent = Retro.HOT
	job.custom_minimum_size = Vector2(350, 0)
	job.mouse_filter = Control.MOUSE_FILTER_IGNORE
	job.rotation_degrees = -1.2
	left.add_child(job)
	var jc := VBoxContainer.new()
	jc.add_theme_constant_override("separation", 0)
	var tag := Retro.label("CURRENT JOB", 12, Retro.HOT)
	tag.add_theme_font_override("font", MenuStyle.font(MenuStyle.SANS, 800))
	jc.add_child(tag)
	_job_title.add_theme_color_override("font_color", Retro.INK)
	jc.add_child(_job_title)
	_job_text.custom_minimum_size = Vector2(320, 0)
	_job_text.add_theme_font_size_override("font_size", 14)
	_job_text.add_theme_color_override("font_color", Color("3b2d22"))
	jc.add_child(_job_text)
	for l in [_obj_lbl, _wp_lbl]:
		l.custom_minimum_size = Vector2(320, 0)
		l.visible = false
		jc.add_child(l)
	job.add_child(jc)

	var hint_bg := ColorRect.new() # dark strip so the controls line reads over water, roads and props
	hint_bg.color = Color(0, 0, 0, 0.6)
	hint_bg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint_bg.offset_top = -34
	hint_bg.name = "HintBg"
	hint_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint_bg)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -34
	hint.offset_left = 16
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 4)
	root.add_child(hint)

	_toast = Retro.panel()
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.position.y = 120
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.custom_minimum_size = Vector2(520, 0)
	_toast.add_child(_toast_label)
	root.add_child(_toast)

	_people_panel = Retro.panel()
	_people_panel.visible = false
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_people_panel.add_child(scroll)
	_people_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_people_list.custom_minimum_size = Vector2(400, 0)
	_people_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_people_list)
	root.add_child(_people_panel)

	_env = Retro.panel()
	_env.set_anchors_preset(Control.PRESET_CENTER)
	_env.position = Vector2(-170, -60)
	_env.custom_minimum_size = Vector2(340, 0)
	_env.visible = false
	_env.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_env.add_child(_env_box)
	root.add_child(_env)
	Game.payout.connect(show_payout)
	Game.recap.connect(func(t: String, l: Array): show_payout(t, l, "DAY CLOSED", "END OF DAY"))
	Game.changed.connect(refresh)
	Game.news.connect(show_news)
	refresh()


## The cash figure ticks up (or down) to its new value instead of jumping.
func _count_money() -> void:
	if _shown_money < 0 or not is_inside_tree():
		_shown_money = Game.money
		_target_money = Game.money
		_last_rank = Game.rank()
		return
	_rank_flourish()
	if _target_money == Game.money:
		return
	_floater(Game.money - _target_money)
	_target_money = Game.money
	if _money_tween:
		_money_tween.kill()
	_money_tween = create_tween()
	_money_tween.tween_method(func(v: float):
		_shown_money = v
		_set_stats(), _shown_money, float(Game.money), 0.9)


var _last_rank := ""
var _stamp_t: Tween


## "+$250" (green) or "-$40" (red) pops under the cash slab and drifts up.
func _floater(delta: int) -> void:
	var l := Retro.label("%s$%s" % ["+" if delta > 0 else "-", Retro.fmt(int(absi(delta)))], 28, Color("7fd18b") if delta > 0 else Retro.HOT, true)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.position = Vector2(get_child(0).size.x - 360, 30)
	get_child(0).add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", -6.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)
	if delta >= 100:
		CoinBurst.spawn(get_child(0), Vector2(get_child(0).size.x - 300, 60), MoneyFeel.coins_for(delta) / 2)
	_cash_lbl.pivot_offset = _cash_lbl.size / 2.0
	var bump := create_tween()
	bump.tween_property(_cash_lbl, "scale", Vector2(1.12, 1.12), 0.08)
	bump.tween_property(_cash_lbl, "scale", Vector2.ONE, 0.18)


## Big-moment fanfare: stamp, coin fountain from the cash slab, a bell.
func _milestones() -> void:
	if not Game.facts.has("biz") or not is_inside_tree():
		return
	if EmpireGoals.active(Game.facts.biz):
		EmpireGoals.sync(Game.facts.biz, Game)
		for t in EmpireGoals.take_cheers(Game.facts.biz):
			var goal_text: String = t
			get_tree().create_timer(1.0).timeout.connect(func():
				stamp("GOAL DONE\n" + goal_text)
				Audio.reward()
				show_news("Goal done: %s. Next: %s" % [goal_text, str(Game.job.get("title", ""))]))
	var stg := MoneyFeel.new_stage(Game)
	if stg >= 0:
		show_payout("Empire: " + str(Warehouses.STAGES[stg][0]), MoneyFeel.summary(Game).map(func(r): return [r[0], r[1], "plain"]), "NEW STAGE", "YOUR EMPIRE")
	var wait := 4.0 if stg >= 0 else 0.0 # one fanfare at a time: after the stage card has counted in
	for m in MoneyFeel.check(Game):
		if stg >= 0 and (str(m[0]).begins_with("warehouse") or str(m[0]) == "lockup"):
			continue # the stage card already cheers for the move
		var text := str(m[1])
		get_tree().create_timer(wait).timeout.connect(func():
			stamp("MILESTONE\n" + text)
			Audio.reward()
			Audio.payday()
			CoinBurst.spawn(get_child(0), Vector2(get_child(0).size.x * 0.5, 330), 36)
			show_news("Milestone: " + text.capitalize()))
		wait += 2.4


func _rank_flourish() -> void:
	var r := Game.rank()
	if _last_rank != "" and r != _last_rank:
		stamp("RANK UP\n" + r.to_upper())
		Audio.cash()
	_last_rank = r


## A big red stamp that slams in, holds, and fades (rank up, job done).
func stamp(text: String) -> void:
	var l := Retro.label(text, 64, Retro.HOT, true)
	l.add_theme_color_override("font_outline_color", Retro.CREAM)
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.position = Vector2(-300, -140)
	l.custom_minimum_size = Vector2(600, 0)
	l.pivot_offset = Vector2(300, 60)
	l.rotation_degrees = -8
	l.scale = Vector2(2.2, 2.2)
	l.modulate.a = 0.0
	get_child(0).add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 1.0, 0.1)
	tw.tween_interval(1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


## A small desk plate: dark inset with a thin brass edge.
func _plate(content: Control, bg := Color("2a1a10")) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Retro.box(bg, Color("8a6a3a"), 4, 6))
	(p.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 0
	(p.get_theme_stylebox("panel") as StyleBoxFlat).border_width_top = 1
	p.add_child(content)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


func _clock_box() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_clock_icon.custom_minimum_size = Vector2(30, 30)
	h.add_child(_clock_icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	_clock_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_day_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(_clock_lbl)
	v.add_child(_day_lbl)
	h.add_child(v)
	return h


func _rank_box() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_rank_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(_rank_lbl)
	_rank_bar.custom_minimum_size = Vector2(210, 5)
	_rank_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Retro.CREAM
	_rank_bar.add_theme_stylebox_override("background", bg)
	_rank_bar.add_theme_stylebox_override("fill", fg)
	v.add_child(_rank_bar)
	return v


## Corner mini-map (scripts/ui/minimap.gd), bottom right above the hint line.
func add_minimap(m: Control) -> void:
	var root: Control = get_child(0)
	root.add_child(m)
	m.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	m.offset_left = -m.custom_minimum_size.x - 12
	m.offset_right = -12
	m.offset_top = -m.custom_minimum_size.y - 40
	m.offset_bottom = -40


## Speedometer and wanted stars (scripts/ui/drive_hud.gd), bottom left above the hint line.
func add_drive_hud(d: Control) -> void:
	var root: Control = get_child(0)
	root.add_child(d)
	d.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	d.offset_left = 12
	d.offset_right = 12 + d.custom_minimum_size.x
	d.offset_top = -d.custom_minimum_size.y - 40
	d.offset_bottom = -40


func _set_stats() -> void:
	var nr := Game.next_rank()
	var carry := "   ·   Carrying: %s" % Game.item if Game.item != "" else ""
	_cash_lbl.text = "$%s" % Retro.fmt(int(round(_shown_money)))
	_clock_lbl.text = Clock.label(Game.hour())
	_day_lbl.text = Missions.day_label() if Game.campaign == "perro" else "%s · DAY %d" % [Weather.DAYS[Weather.weekday(Game.day)].to_upper(), Game.day]
	_clock_icon.night = Clock.night(Game.hour())
	_clock_icon.queue_redraw()
	if Game.campaign == "perro":
		_rank_sentence()
	elif nr.is_empty():
		_rank_lbl.text = "%s  ·  Respect %d" % [Game.rank(), Game.respect]
		_rank_bar.value = 100
	else:
		_rank_lbl.text = "%s  ·  %d / %d for %s" % [Game.rank(), Game.respect, nr[0], nr[1]]
		_rank_bar.max_value = nr[0]
		_rank_bar.value = clampi(Game.respect, 0, nr[0])
	_extra_lbl.text = ("%s%s" % ["Part 2" if Game.chapter() >= 5 else "Ch %d" % Game.chapter(), carry])


# ---------- Santo Perro story UI ----------
var _hide_reasons := {}
var _sentence := ""


## No-HUD moments (the walk out of county, Edie's plate, the silent forty seconds, the eulogy, the standoff, ending cards).
## Several reasons can stack; the HUD returns when the last one is lifted.
func hide_for(reason: String) -> void:
	_hide_reasons[reason] = true
	visible = false


func show_for(reason: String) -> void:
	_hide_reasons.erase(reason)
	visible = _hide_reasons.is_empty()


static func hide_all(tree: SceneTree, reason: String) -> void:
	for h in tree.get_nodes_in_group("hud"):
		h.hide_for(reason)


static func show_all(tree: SceneTree, reason: String) -> void:
	for h in tree.get_nodes_in_group("hud"):
		h.show_for(reason)


## Reputation as a sentence, not a number. It fades in when the words change.
func _rank_sentence() -> void:
	var w := PerroCards.rep_sentence()
	_rank_bar.visible = false
	_rank_lbl.text = w
	if _sentence != "" and w != _sentence:
		_rank_lbl.modulate.a = 0.0
		create_tween().tween_property(_rank_lbl, "modulate:a", 1.0, 1.2)
	_sentence = w


## Counted envelope: lines appear one by one with a tick, the cut in red, the total last.
func show_payout(title: String, lines: Array, stamp_text := "JOB DONE", header := "") -> void:
	stamp(stamp_text)
	for c in _env_box.get_children():
		c.queue_free()
	_env_box.add_child(Retro.label(header if header != "" else "ENVELOPE", 12, Retro.DIM))
	_env_box.add_child(Retro.label(title, 18, Retro.EDGE, true))
	_env.visible = true
	_env.modulate.a = 1.0
	var tw := create_tween()
	for ln in lines:
		tw.tween_interval(0.55)
		tw.tween_callback(func():
			var kind: String = ln[2]
			var txt := "%s    %s" % [ln[0], ln[1]] # a text value (stage summary)
			if ln[1] is int:
				var amt: int = ln[1]
				txt = "%s    %s$%s" % [ln[0], "-" if amt < 0 else "+", Retro.fmt(int(absi(amt)))]
			var col := Retro.HOT if kind == "cut" else (Retro.EDGE if kind == "total" else Retro.TEXT)
			_env_box.add_child(Retro.label(txt, 22 if kind == "total" else 18, col, kind == "total"))
			if kind == "total":
				Audio.cash()
			else:
				Audio.play_sfx("cash"))
	tw.tween_interval(0.5)
	tw.tween_callback(func():
		await env_dismissed # the envelope stays (news timing out must not close it) until the player clicks or presses a key
		var out := create_tween()
		out.tween_property(_env, "modulate:a", 0.0, 0.4)
		await out.finished
		_env.visible = false)


func _process(delta: float) -> void:
	hint.get_parent().get_node("HintBg").visible = hint.text != ""
	_obj_t -= delta
	if _obj_t <= 0.0:
		_obj_t = 0.3
		_set_objective()


## The objective line under the job text: where to go and how far, plus your own waypoint.
func _set_objective() -> void:
	var d := {"job": "", "wp": ""}
	if objective.is_valid():
		d = objective.call()
	_obj_lbl.text = d.job
	_obj_lbl.visible = d.job != ""
	_wp_lbl.text = d.wp
	_wp_lbl.visible = d.wp != ""


func refresh() -> void:
	_count_money()
	_milestones()
	_set_stats()
	_set_objective()
	_job_title.text = Game.job.get("title", "")
	_job_text.text = Game.job.get("text", "")
	if _people_panel.visible:
		_fill_people()


signal dismissed
signal env_dismissed ## player input only

var _news_q: Array = []
var _news_busy := false
var _news_gen := 0


## News has one fixed spot (top centre) and queues, so a headline never covers another.
## Triage: repeats of the same line collapse into "(x3)", and the waiting list is capped at 3
## (the oldest drops) so a burst of events never becomes a wall of clicks.
func show_news(text: String) -> void:
	var base := text
	var n := 1
	if not _news_q.is_empty():
		var last: String = _news_q.back()
		var m := RegEx.create_from_string("^(.*) \\(x(\\d+)\\)$").search(last)
		var lb: String = m.get_string(1) if m else last
		if lb == base:
			n = (int(m.get_string(2)) if m else 1) + 1
			_news_q.pop_back()
	_news_q.append(base if n == 1 else "%s (x%d)" % [base, n])
	while _news_q.size() > 3:
		_news_q.pop_front()
	if not _news_busy:
		_next_news()


func _next_news() -> void:
	if _news_q.is_empty():
		_news_busy = false
		return
	_news_busy = true
	var text: String = _news_q.pop_front()
	_toast_label.text = text + ("   ·   +%d more" % _news_q.size() if not _news_q.is_empty() else "")
	_toast.visible = true
	_toast_label.custom_minimum_size.x = clampf(_toast.get_parent().size.x - 760.0, 260.0, 520.0) # leave the side cards and the rank ribbon clear on small windows
	_toast.reset_size()
	_toast.position.x = (_toast.get_parent().size.x - _toast.size.x) / 2.0 # centered (the anchor alone put its left edge at the middle)
	_toast.modulate.a = 0.0
	_toast.position.y = 96
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_toast, "modulate:a", 1.0, 0.18)
	tw.tween_property(_toast, "position:y", 120.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(0.5) # grace, so the click that caused the news doesn't dismiss it
	tw.tween_callback(func():
		_news_gen += 1
		var gen := _news_gen
		get_tree().create_timer(7.0, false).timeout.connect(func():
			if gen == _news_gen:
				dismissed.emit()) # news also leaves by itself after 7 s
		await dismissed # ...or when the player clicks or presses a key
		var out := create_tween()
		out.tween_property(_toast, "modulate:a", 0.0, 0.4)
		await out.finished
		_toast.visible = false
		_next_news())


var _board: CorkBoard


func toggle_people() -> void:
	if _board == null:
		_board = CorkBoard.new()
		add_child(_board)
	_board.open()


func _fill_people() -> void:
	for c in _people_list.get_children():
		c.queue_free()
	_people_list.add_child(Retro.label("People you know", 22, Retro.EDGE, true))
	var any := false
	for id in Game.PEOPLE:
		var st: Dictionary = Game.people[id]
		if not st.met:
			continue
		any = true
		var d: Dictionary = Game.PEOPLE[id]
		var status := "Dead" if not st.alive else Game.feeling(st.rel)
		var col := Retro.HOT if not st.alive else Retro.TEXT
		_people_list.add_child(Retro.label("%s  ·  %s" % [d.name, status], 17, col))
		_people_list.add_child(Retro.label(d.role, 14, Retro.DIM))
	if not any:
		_people_list.add_child(Retro.label("Nobody yet. Go meet people.", 16, Retro.DIM))
	_people_list.add_child(HSeparator.new())
	_people_list.add_child(Retro.label("The gangs", 22, Retro.EDGE, true))
	for f in Game.FACTIONS:
		var fd: Dictionary = Game.FACTIONS[f]
		var you := "  (yours)" if f == Game.gang else ""
		var line := Retro.label("%s%s  ·  %s" % [fd.name, you, Game.stance(Game.reps[f])], 17, Color(fd.color).lightened(0.25))
		_people_list.add_child(line)
		_people_list.add_child(Retro.label("%s, led by %s" % [fd.culture, fd.leader], 14, Retro.DIM))
	_people_list.add_child(HSeparator.new())
	_people_list.add_child(Retro.label("The ledger", 22, Retro.EDGE, true))
	if Game.ledger.is_empty():
		_people_list.add_child(Retro.label("Empty. Go earn something.", 14, Retro.DIM))
	for i in range(Game.ledger.size() - 1, maxi(-1, Game.ledger.size() - 11), -1):
		var en: Dictionary = Game.ledger[i]
		_people_list.add_child(Retro.label("Day %d  %s$%s  %s" % [en.day, "-" if en.amount < 0 else "+", Retro.fmt(int(absi(en.amount))), en.label], 14, Retro.HOT if en.amount < 0 else Retro.TEXT))
	_people_list.add_child(HSeparator.new())
	_people_list.add_child(Retro.label("What happened", 22, Retro.EDGE, true))
	for i in range(Game.memories.size() - 1, maxi(-1, Game.memories.size() - 9), -1):
		_people_list.add_child(Retro.label(Game.memories[i], 14, Retro.DIM))


## A little sun or moon in a brass ring that follows the hour.


## Any click or key press dismisses what is waiting (news, job envelope). It never consumes the input.
func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton):
		dismissed.emit()
		env_dismissed.emit()


class ClockIcon extends Control:
	var night := 0.0

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, 14, Color("8a6a3a"))
		draw_circle(c, 12, Color("0f1230").lerp(Color("5fb7e6"), 1.0 - night))
		if night > 0.5:
			draw_circle(c + Vector2(-2, 0), 6, Color("f4ead5"))
			draw_circle(c + Vector2(1, -2), 5.5, Color("0f1230"))
		else:
			draw_circle(c, 5, Color("ffd24a"))
			for k in 8:
				var a := k * TAU / 8.0
				draw_line(c + Vector2(cos(a), sin(a)) * 7.0, c + Vector2(cos(a), sin(a)) * 10.0, Color("ffd24a"), 1.5)

