class_name SettingsPanel
extends VBoxContainer
## Volume sliders (Master, Music, Effects) and a Back button. Saves on every change.

signal back_pressed

var _value_labels := {}


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	add_child(MenuStyle.label("Settings", 34, MenuStyle.TEXT, true))
	var hint := MenuStyle.label("Sound", 16, MenuStyle.GOLD)
	add_child(hint)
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
		add_child(row)
	add_child(MenuStyle.label("Text speed", 16, MenuStyle.GOLD))
	var ts := HBoxContainer.new()
	ts.add_theme_constant_override("separation", 10)
	add_child(ts)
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
	add_child(MenuStyle.label("Display (F11 toggles fullscreen)", 16, MenuStyle.GOLD))
	var dr := HBoxContainer.new()
	dr.add_theme_constant_override("separation", 10)
	add_child(dr)
	var fs := MenuStyle.button("Fullscreen")
	fs.toggle_mode = true
	fs.button_pressed = Settings.fullscreen
	fs.custom_minimum_size = Vector2(140, 40)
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
	var sg := ButtonGroup.new()
	for i in Settings.UI_SCALES.size():
		var b := MenuStyle.button(Settings.UI_SCALES[i][0])
		b.toggle_mode = true
		b.button_group = sg
		b.button_pressed = Settings.ui_scale == i
		b.custom_minimum_size = Vector2(90, 40)
		var ii := i
		b.pressed.connect(func():
			Settings.ui_scale = ii
			Settings.apply_display()
			Settings.save())
		dr.add_child(b)
	var vb := MenuStyle.button("Talking voices: On" if Settings.babble else "Talking voices: Off")
	vb.custom_minimum_size = Vector2(260, 40)
	vb.pressed.connect(func():
		Settings.babble = not Settings.babble
		vb.text = "Talking voices: On" if Settings.babble else "Talking voices: Off"
		Settings.save())
	add_child(vb)
	var nt := MenuStyle.button("Timed choices: Off" if Settings.no_timer else "Timed choices: On")
	nt.custom_minimum_size = Vector2(260, 40)
	nt.pressed.connect(func():
		Settings.no_timer = not Settings.no_timer
		nt.text = "Timed choices: Off" if Settings.no_timer else "Timed choices: On"
		Settings.save())
	add_child(nt)
	var back := MenuStyle.button("Back")
	back.custom_minimum_size = Vector2(200, 50)
	back.pressed.connect(func(): back_pressed.emit())
	add_child(back)


func _show(bus: String, v: float) -> void:
	_value_labels[bus].text = "%d%%" % roundi(v * 100.0)
