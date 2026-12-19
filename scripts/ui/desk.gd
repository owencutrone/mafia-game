class_name Desk
extends CanvasLayer
## The player's desk (Tab, or "Desk" in the pause menu): a notebook with the current job on a
## paper card with a danger stamp, a rolodex of people you know, and the gangs' standing.

const PAPER := Color("e8dcc0")
const INK := Color("2a1d14")
const WOOD := Color("4a2e1c")
var _body := VBoxContainer.new()


## Stamp word for a job danger 1-10. Story jobs with no danger are Easy.
static func danger_stamp(d: int) -> String:
	if d <= 2: return "EASY"
	if d <= 4: return "FAIR"
	if d <= 7: return "RISKY"
	return "UGLY"


static func stamp_color(word: String) -> Color:
	return {"EASY": Color("2a9d8f"), "FAIR": Color("c9922e"), "RISKY": Color("e76f51"), "UGLY": Color("9b2226")}.get(word, Color("2a9d8f"))


func _ready() -> void:
	layer = 16
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var top := ColorRect.new()
	top.color = WOOD
	top.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(top)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 40)
	top.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 16)
	scroll.add_child(_body)


func open() -> void:
	for c in _body.get_children():
		c.queue_free()
	_build()
	visible = true
	get_tree().paused = true
	Audio.ui_open()


func close() -> void:
	visible = false
	get_tree().paused = false
	Audio.ui_close()


func _page(bg := PAPER) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Retro.box(bg, Color("b9a97f"), 2, 18))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	return v


func _build() -> void:
	var head := HBoxContainer.new()
	_body.add_child(head)
	var t := Retro.label("Your desk  ·  Day %d  ·  $%d" % [Game.day, Game.money], 30, Retro.EDGE, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var x := Retro.button("Close (Tab)", 160)
	x.pressed.connect(close)
	head.add_child(x)
	# job card with danger stamp
	var card := _page()
	card.add_child(Retro.label("TODAY'S JOB", 13, INK.lightened(0.35)))
	var title: String = Game.job.get("title", "Nothing on the books")
	card.add_child(Retro.label(title, 26, INK, true))
	card.add_child(Retro.label(Game.job.get("text", "Enjoy the quiet. It won't last."), 17, INK))
	var word := danger_stamp(int(Game.job.get("danger", 1)))
	var stamp := Retro.label(word, 24, stamp_color(word), true)
	stamp.autowrap_mode = TextServer.AUTOWRAP_OFF
	stamp.add_theme_stylebox_override("normal", Retro.box(Color(0, 0, 0, 0), stamp_color(word), 3, 6))
	stamp.rotation_degrees = -6
	stamp.pivot_offset = Vector2(40, 20)
	stamp.size_flags_horizontal = Control.SIZE_SHRINK_END
	card.add_child(stamp)
	# rolodex
	_body.add_child(Retro.label("Rolodex", 24, Retro.EDGE, true))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_body.add_child(grid)
	var any := false
	for id in Game.PEOPLE:
		var st: Dictionary = Game.people[id]
		if not st.met:
			continue
		any = true
		grid.add_child(_rolodex_card(id, st))
	if not any:
		_body.add_child(Retro.label("Nobody yet. Go meet people.", 16, Retro.DIM))
	# notebook
	_body.add_child(Retro.label("Notebook", 24, Retro.EDGE, true))
	var nb := _page(Color("f1ead2"))
	for i in range(Game.memories.size() - 1, maxi(-1, Game.memories.size() - 9), -1):
		nb.add_child(Retro.label(Game.memories[i], 15, INK))
	nb.add_child(HSeparator.new())
	for f in Game.FACTIONS:
		var fd: Dictionary = Game.FACTIONS[f]
		var you := " (yours)" if f == Game.gang else ""
		nb.add_child(Retro.label("%s%s: %s" % [fd.name, you, Game.stance(Game.reps[f])], 15, INK))


func _rolodex_card(id: String, st: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Retro.box(PAPER, Color("b9a97f"), 2, 8))
	p.custom_minimum_size = Vector2(300, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	var face := Portrait.new()
	face.person = id
	face.round_frame = true
	face.custom_minimum_size = Vector2(64, 64)
	row.add_child(face)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var d: Dictionary = Game.PEOPLE[id]
	col.add_child(Retro.label(d.name, 16, INK, true))
	var status := "DECEASED" if not st.alive else Game.feeling(st.rel)
	col.add_child(Retro.label(status, 13, Retro.HOT if not st.alive else INK.lightened(0.3)))
	col.add_child(Retro.label(d.role, 12, INK.lightened(0.2)))
	return p


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or _is_tab(event)):
		close()
		get_viewport().set_input_as_handled()


static func _is_tab(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB
