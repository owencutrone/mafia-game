class_name SettingsPanel
extends VBoxContainer
## Volume sliders (Master, Music, Effects) and a Back button. Saves on every change.

signal back_pressed

var _value_labels := {}
var _scroll := ScrollContainer.new()
var _body := VBoxContainer.new()
var _key_btns := {}
var _waiting := ""
var _wait_btn: Button


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	add_child(MenuStyle.label("Settings", 34, MenuStyle.TEXT, true))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED # a small window scrolls the options; Back stays on screen
	add_child(_scroll)
	_body.add_theme_constant_override("separation", 12)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	var hint := MenuStyle.label("Sound", 16, MenuStyle.GOLD)
	_body.add_child(hint)
	for bus in Settings.BUSES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var name_l := MenuStyle.label("Effects" if bus == "Effects" else bus, 20, MenuStyle.TEXT, false, 400)
		name_l.custom_minimum_size = Vector2(110, 0)
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(name_l)
		var sl := MenuStyle.slider()
		sl.value = Settings.volumes[bus]
		row.add_child(sl)
		var val := MenuStyle.label("", 18, MenuStyle.DIM)
		val.custom_minimum_size = Vector2(52, 0)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(val)
		_value_labels[bus] = val
		_show(bus, sl.value)
		sl.value_changed.connect(func(v: float):
			Settings.set_volume(bus, v)
			_show(bus, v))
		# a click sound when you let go lets you judge the Effects level
		sl.drag_ended.connect(func(_c: bool):
			Settings.save()
			if bus != "Music":
				Audio.play_sfx("ui_click"))
		_body.add_child(row)
	_body.add_child(MenuStyle.label("Text speed", 16, MenuStyle.GOLD))
	var ts := HBoxContainer.new()
	ts.add_theme_constant_override("separation", 10)
	_body.add_child(ts)
	var group := ButtonGroup.new()
	for i in Settings.TEXT_SPEEDS.size():
		var b := MenuStyle.button(Settings.TEXT_SPEEDS[i][0])
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = Settings.text_speed == i
		b.custom_minimum_size = Vector2(110, 40)
		var ii := i
		b.pressed.connect(func():
			Settings.text_speed = ii
			Settings.save())
		ts.add_child(b)
	_body.add_child(MenuStyle.label("Display (F11 toggles fullscreen)", 16, MenuStyle.GOLD))
	var dr := HBoxContainer.new()
	dr.add_theme_constant_override("separation", 10)
	_body.add_child(dr)
	var fs := MenuStyle.button("Fullscreen")
	fs.toggle_mode = true
	fs.button_pressed = Settings.fullscreen
	fs.custom_minimum_size = Vector2(180, 40)
	fs.toggled.connect(func(on: bool):
		Settings.fullscreen = on
		Settings.apply_display()
		Settings.save())
	dr.add_child(fs)
	var lg := MenuStyle.button("Low graphics")
	lg.toggle_mode = true
	lg.button_pressed = Settings.low_graphics
	lg.tooltip_text = "Fewer lights and details in the city. Try this if the game stutters."
	lg.custom_minimum_size = Vector2(160, 40)
	lg.toggled.connect(func(on: bool):
		Settings.low_graphics = on
		Settings.save())
	dr.add_child(lg)
	var rsh := MenuStyle.button("Reduce shake")
	rsh.toggle_mode = true
	rsh.button_pressed = Settings.reduce_shake
	rsh.tooltip_text = "No camera shake or hit-stop on crashes and hits."
	rsh.custom_minimum_size = Vector2(160, 40)
	rsh.toggled.connect(func(on: bool):
		Settings.reduce_shake = on
		Settings.save())
	dr.add_child(rsh)
	_body.add_child(MenuStyle.label("Interface size", 16, MenuStyle.GOLD))
	var ur := HBoxContainer.new()
	ur.add_theme_constant_override("separation", 10)
	_body.add_child(ur)
	var sg := ButtonGroup.new()
	for i in Settings.UI_SCALES.size():
		var b := MenuStyle.button(Settings.UI_SCALES[i][0])
		b.toggle_mode = true
		b.button_group = sg
		b.button_pressed = Settings.ui_scale == i
		b.custom_minimum_size = Vector2(110, 40)
		var ii := i
		b.pressed.connect(func():
			Settings.ui_scale = ii
			Settings.apply_display()
			Settings.save())
		ur.add_child(b)
	var vb := MenuStyle.button("Talking voices: On" if Settings.babble else "Talking voices: Off")
	vb.custom_minimum_size = Vector2(260, 40)
	vb.pressed.connect(func():
		Settings.babble = not Settings.babble
		vb.text = "Talking voices: On" if Settings.babble else "Talking voices: Off"
		Settings.save())
	_body.add_child(vb)
	var nt := MenuStyle.button("Timed choices: Off" if Settings.no_timer else "Timed choices: On")
	nt.custom_minimum_size = Vector2(260, 40)
	nt.pressed.connect(func():
		Settings.no_timer = not Settings.no_timer
		nt.text = "Timed choices: Off" if Settings.no_timer else "Timed choices: On"
		Settings.save())
	_body.add_child(nt)
	_body.add_child(MenuStyle.label("City controls (click a key, then press the new one)", 16, MenuStyle.GOLD))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	_body.add_child(grid)
	for a in Keys.ACTIONS:
		var al := MenuStyle.label(a[1], 17, MenuStyle.TEXT, false, 400)
		al.custom_minimum_size = Vector2(300, 0)
		al.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(al)
		var kb := MenuStyle.button(Keys.name_of(a[0]))
		kb.custom_minimum_size = Vector2(150, 36)
		var act: String = a[0]
		kb.pressed.connect(func():
			kb.text = "Press a key..."
			_waiting = act
			_wait_btn = kb)
		_key_btns[act] = kb
		grid.add_child(kb)
	var rs := MenuStyle.button("Reset keys")
	rs.custom_minimum_size = Vector2(160, 36)
	rs.pressed.connect(func():
		Keys.reset()
		_refresh_keys())
	_body.add_child(rs)
	var back := MenuStyle.button("Back")
	back.custom_minimum_size = Vector2(200, 50)
	back.pressed.connect(func(): back_pressed.emit())
	add_child(back)




func _show(bus: String, v: float) -> void:
	_value_labels[bus].text = "%d%%" % roundi(v * 100.0)


func _process(_d: float) -> void:
	if visible:
		var h := get_viewport().get_visible_rect().size.y - 260.0 # heading + Back + panel padding
		_scroll.custom_minimum_size.y = clampf(minf(_body.get_combined_minimum_size().y, h), 120.0, 2000.0)


func _refresh_keys() -> void:
	for a in _key_btns:
		_key_btns[a].text = Keys.name_of(a)


## While a key button waits, the next key press (not Esc) becomes the binding.
func _input(event: InputEvent) -> void:
	if _waiting == "" or not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	if event.physical_keycode != KEY_ESCAPE:
		Keys.rebind(_waiting, event.physical_keycode)
	_waiting = ""
	_refresh_keys()
