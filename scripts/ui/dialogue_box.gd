class_name DialogueBox
extends CanvasLayer
## Talking, drawn over the world so the city stays visible (and pannable with WASD) behind it:
## the person stands big on the right, their words sit in a bar along the bottom, and a small
## card at the top right says who they are and how they feel about you.
## All words come from Game.talk(); this only shows them and passes your pick back.
## Phone calls use the same box with "On the phone" and a round portrait.

signal closed

var person := ""
var _portrait := Portrait.new()
var _bar: PanelContainer
var _ribbon: Slab
var _name := Retro.label("", 32, Retro.CREAM, true)
var _text := Retro.label("", 20)
var _options := VBoxContainer.new()
var _card: PanelContainer
var _card_name := Retro.label("", 20, Retro.EDGE, true)
var _card_role := Retro.label("", 15, Retro.DIM)
var _card_gang := Retro.label("", 15)
var _card_feel := Retro.label("", 15)
var _phone := false
var _babble := Babble.new()
var _scroll := ScrollContainer.new()   # the bar never grows past the screen: long talk scrolls
var _col: VBoxContainer
var _type_tween: Tween   # the text typing in; click the bar to finish it at once


func _ready() -> void:
	layer = 15
	add_child(_babble)
	visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_portrait)

	_bar = PanelContainer.new()
	var sb := Retro.box(Color(0.078, 0.063, 0.05, 0.96), Retro.CREAM, 0, 18)
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_bottom = 0
	sb.border_width_top = 4
	sb.shadow_size = 0
	_bar.add_theme_stylebox_override("panel", sb)
	root.add_child(_bar)
	_bar.gui_input.connect(_skip_typing)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bar.add_child(_scroll)
	_scroll.add_child(col)
	_col = col
	var ribbon := Slab.new(Retro.HOT, Retro.CREAM, 16, 2) # red name ribbon, like the reference
	_ribbon = ribbon
	ribbon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	ribbon.add_child(_name)
	col.add_child(ribbon)
	_text.add_theme_font_size_override("font_size", 21)
	col.add_child(_text)
	_options.add_theme_constant_override("separation", 6)
	col.add_child(_options)

	_card = Retro.panel()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_card)
	var cc := VBoxContainer.new()
	cc.custom_minimum_size = Vector2(300, 0)
	_card.add_child(cc)
	cc.add_child(_card_name)
	cc.add_child(_card_role)
	cc.add_child(_card_gang)
	cc.add_child(_card_feel)
	get_viewport().size_changed.connect(_layout)


func open(id: String, phone := false) -> void:
	person = id
	_phone = phone
	if not phone and not Game.people[id].met:
		await Rides.play_moment(Game, get_parent(), "boss_intro", id, "intro_" + id) # first meeting with a boss
	visible = true
	Audio.ui_open()
	_fill_card()
	_layout()
	Game.meet(id)
	_show(Game.call_text(id) if phone else Game.talk(id))


func _skip_typing(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _text.visible_ratio < 1.0:
		_finish_typing()


## Keyboard: Enter / Space / E finish the typing at once; 1-9 pick the numbered reply.
func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey and e.pressed and not e.echo):
		return
	var k: int = e.physical_keycode
	if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E] and _text.visible_ratio < 1.0:
		_finish_typing()
		get_viewport().set_input_as_handled()
	elif k >= KEY_1 and k <= KEY_9 and not (get_viewport().gui_get_focus_owner() is LineEdit):
		var i := k - KEY_1
		if i < _options.get_child_count():
			var b := _options.get_child(i) as Button
			if b != null and not b.is_queued_for_deletion() and not b.disabled:
				b.pressed.emit()
				get_viewport().set_input_as_handled()


func _finish_typing() -> void:
	if _type_tween != null and _type_tween.is_valid():
		_type_tween.kill()
	_text.visible_ratio = 1.0
	_babble.stop()


func close() -> void:
	visible = false
	_babble.stop()
	person = ""
	Audio.ui_close()
	closed.emit()


func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var text_w := vp.x - 420.0
	_text.custom_minimum_size = Vector2(maxf(text_w - 60, 300.0), 0)
	_bar.position = Vector2(0, 0)
	_bar.size = Vector2(vp.x, 0)
	await get_tree().process_frame
	_scroll.custom_minimum_size.y = 0
	await get_tree().process_frame
	var cap := vp.y * 0.62
	_scroll.custom_minimum_size.y = minf(_col.get_combined_minimum_size().y, cap)
	var bh := _bar.get_combined_minimum_size().y
	_bar.position = Vector2(0, vp.y - bh)
	_bar.size = Vector2(vp.x, bh)
	_portrait.round_frame = _phone
	if _phone:
		_portrait.size = Vector2(220, 220)
		_portrait.position = Vector2(vp.x - 280, vp.y - bh - 250)
	else:
		var ph := clampf(vp.y - bh - 40.0, 200.0, 460.0)   # shrink to fit short windows, never off the top
		_portrait.size = Vector2(ph * 330.0 / 460.0, ph)
		_portrait.position = Vector2(vp.x - _portrait.size.x - 50, maxf(vp.y - bh - ph + 8.0, 0.0))
	_portrait.queue_redraw()
	_card.position = Vector2(vp.x - 356, 16 if vp.y < 700 else 64)


func _fill_card() -> void:
	var d: Dictionary = Game.PEOPLE[person]
	_card_name.text = ("On the phone: " if _phone else "") + d.name
	_card_role.text = d.role
	var f: String = d.faction
	if f != "":
		_card_gang.text = Game.FACTIONS[f].name
		_card_gang.add_theme_color_override("font_color", Color(Game.FACTIONS[f].color).lightened(0.25))
	else:
		_card_gang.text = "No gang"
		_card_gang.add_theme_color_override("font_color", Retro.DIM)
	_card_feel.text = "Feels about you: %s" % Game.feeling(Game.people[person].rel)


func _show(r: Dictionary) -> void:
	Game.meet_speakers(str(r.text))
	Game.mention(str(r.text))
	var same: bool = _portrait.person == person
	_portrait.frame = Portrait.Frame.NONE if _phone else Portrait.Frame.SPOTLIGHT
	_portrait.mood = str(r.get("mood", "neutral"))
	_portrait.person = person
	if not same and not _phone: # the portrait slides in before the words print
		var home := _portrait.position
		_portrait.position = home + Vector2(120, 0)
		_portrait.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_portrait, "position", home, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_portrait, "modulate:a", 1.0, 0.18)
	Retro.set_plate_text(_name, str(r.name))
	_text.text = r.text
	var cps: float = Settings.TEXT_SPEEDS[Settings.text_speed][1]   # text speed from Settings
	if cps > 0.0 and r.text.length() > 0:
		_text.visible_ratio = 0.0
		if _type_tween != null and _type_tween.is_valid():
			_type_tween.kill()
		_type_tween = create_tween()
		_type_tween.tween_property(_text, "visible_ratio", 1.0, r.text.length() / cps)
	else:
		_text.visible_ratio = 1.0
	_babble.speak(person, str(r.text), cps)
	_fill_card()
	for c in _options.get_children():
		_options.remove_child(c) # now, so numbering and 1-9 keys never see the old buttons
		c.queue_free()
	for o in r.options:
		var b := Retro.button("  %d.  %s" % [_options.get_child_count() + 1, o[0]] if _options.get_child_count() < 9 else "  " + o[0], 0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size = Vector2(460, 38)
		var choice: String = o[1]
		b.pressed.connect(func():
			if choice == "bye":
				close()
			else:
				_show(Game.talk(person, choice))
				_layout())
		_options.add_child(b)
	if r.options.is_empty():
		var bye := Retro.button("  1.  Hang up" if _phone else "  1.  Goodbye", 0)
		bye.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bye.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		bye.custom_minimum_size = Vector2(460, 38)
		bye.pressed.connect(close)
		_options.add_child(bye)
