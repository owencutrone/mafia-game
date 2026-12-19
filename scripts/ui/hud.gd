class_name Hud
extends CanvasLayer
## Top bar (money, respect and rank, day, what you carry), the current job card,
## People and Menu buttons, a hint line at the bottom, and pop-up news.

signal menu_pressed

var hint := Retro.label("", 16, Retro.DIM)
var _stats := Retro.label("", 18)
var _job_title := Retro.label("", 20, Retro.EDGE, true)
var _job_text := Retro.label("", 16)
var _toast: PanelContainer
var _toast_label := Retro.label("", 20, Retro.TEXT, true)
var _people_panel: PanelContainer
var _people_list := VBoxContainer.new()
var _shown_money := -1.0
var _money_tween: Tween
var _env: PanelContainer
var _env_box := VBoxContainer.new()


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", Retro.box(Retro.BG, Retro.EDGE, 0, 10))
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	root.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)
	_stats.autowrap_mode = TextServer.AUTOWRAP_OFF
	_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_stats)
	var people_b := Retro.button("People & Gangs", 170)
	people_b.pressed.connect(toggle_people)
	row.add_child(people_b)
	var menu_b := Retro.button("Menu", 90)
	menu_b.pressed.connect(func(): menu_pressed.emit())
	row.add_child(menu_b)

	var job := Retro.panel()
	job.position = Vector2(16, 70)
	job.custom_minimum_size = Vector2(380, 0)
	job.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(job)
	var jc := VBoxContainer.new()
	jc.add_child(Retro.label("CURRENT JOB", 12, Retro.DIM))
	jc.add_child(_job_title)
	_job_text.custom_minimum_size = Vector2(350, 0)
	jc.add_child(_job_text)
	job.add_child(jc)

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
	Game.changed.connect(refresh)
	Game.news.connect(show_news)
	refresh()


## The cash figure ticks up (or down) to its new value instead of jumping.
func _count_money() -> void:
	if _shown_money < 0 or not is_inside_tree():
		_shown_money = Game.money
		return
	if int(round(_shown_money)) == Game.money:
		return
	if _money_tween:
		_money_tween.kill()
	_money_tween = create_tween()
	_money_tween.tween_method(func(v: float):
		_shown_money = v
		_set_stats(), _shown_money, float(Game.money), 0.9)


func _set_stats() -> void:
	var nr := Game.next_rank()
	var next := "  (next: %s at %d)" % [nr[1], nr[0]] if not nr.is_empty() else ""
	var carry := "   ·   Carrying: %s" % Game.item if Game.item != "" else ""
	_stats.text = "$%d   ·   Respect %d, %s%s   ·   Day %d%s" % [int(round(_shown_money)), Game.respect, Game.rank(), next, Game.day, carry]


## Counted envelope: lines appear one by one with a tick, the cut in red, the total last.
func show_payout(title: String, lines: Array) -> void:
	for c in _env_box.get_children():
		c.queue_free()
	_env_box.add_child(Retro.label("ENVELOPE", 12, Retro.DIM))
	_env_box.add_child(Retro.label(title, 18, Retro.EDGE, true))
	_env.visible = true
	_env.modulate.a = 1.0
	var tw := create_tween()
	for ln in lines:
		tw.tween_interval(0.55)
		tw.tween_callback(func():
			var kind: String = ln[2]
			var amt: int = ln[1]
			var txt := "%s    %s$%d" % [ln[0], "-" if amt < 0 else "+", absi(amt)]
			var col := Retro.HOT if kind == "cut" else (Retro.EDGE if kind == "total" else Retro.TEXT)
			_env_box.add_child(Retro.label(txt, 22 if kind == "total" else 18, col, kind == "total"))
			if kind == "total":
				Audio.cash()
			else:
				Audio.play_sfx("cash"))
	tw.tween_interval(3.0)
	tw.tween_property(_env, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func(): _env.visible = false)


func refresh() -> void:
	_count_money()
	_set_stats()
	_job_title.text = Game.job.get("title", "")
	_job_text.text = Game.job.get("text", "")
	if _people_panel.visible:
		_fill_people()


var _news_q: Array = []
var _news_busy := false


## News has one fixed spot (top centre) and queues, so a headline never covers another.
func show_news(text: String) -> void:
	_news_q.append(text)
	if not _news_busy:
		_next_news()


func _next_news() -> void:
	if _news_q.is_empty():
		_news_busy = false
		return
	_news_busy = true
	var text: String = _news_q.pop_front()
	_toast_label.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.8)
	tw.tween_callback(func():
		_toast.visible = false
		_next_news())


func toggle_people() -> void:
	_people_panel.visible = not _people_panel.visible
	var vp := get_viewport().get_visible_rect().size
	_people_panel.position = Vector2(vp.x - 456, 64)
	_people_panel.size = Vector2(440, vp.y - 80)
	if _people_panel.visible:
		_fill_people()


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
		_people_list.add_child(Retro.label("Day %d  %s$%d  %s" % [en.day, "-" if en.amount < 0 else "+", absi(en.amount), en.label], 14, Retro.HOT if en.amount < 0 else Retro.TEXT))
	_people_list.add_child(HSeparator.new())
	_people_list.add_child(Retro.label("What happened", 22, Retro.EDGE, true))
	for i in range(Game.memories.size() - 1, maxi(-1, Game.memories.size() - 9), -1):
		_people_list.add_child(Retro.label(Game.memories[i], 14, Retro.DIM))
