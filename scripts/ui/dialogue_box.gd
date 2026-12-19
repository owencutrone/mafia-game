class_name DialogueBox
extends CanvasLayer
## A conversation at the bottom of the screen: who's talking, what they say, and your answers.
## All words come from Game.talk(); this only shows them and passes your pick back.

signal closed

var person := ""
var _panel: PanelContainer
var _portrait := ColorRect.new()
var _name := Retro.label("", 24, Retro.EDGE, true)
var _text := Retro.label("", 19)
var _options := VBoxContainer.new()


func _ready() -> void:
	layer = 15
	visible = false
	_panel = Retro.panel()
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -40
	_panel.custom_minimum_size = Vector2(900, 0)
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_panel.add_child(row)
	_portrait.custom_minimum_size = Vector2(84, 84)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	row.add_child(col)
	col.add_child(_name)
	_text.custom_minimum_size = Vector2(760, 0)
	col.add_child(_text)
	_options.add_theme_constant_override("separation", 6)
	col.add_child(_options)


func open(id: String) -> void:
	person = id
	visible = true
	Audio.ui_open()
	_show(Game.talk(id))


func close() -> void:
	visible = false
	person = ""
	Audio.ui_close()
	closed.emit()


func _show(r: Dictionary) -> void:
	var d: Dictionary = Game.PEOPLE[person]
	_portrait.color = Color(d.suit)
	_name.text = r.name
	_text.text = r.text
	for c in _options.get_children():
		c.queue_free()
	for o in r.options:
		var b := Retro.button("  " + o[0], 0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var choice: String = o[1]
		b.pressed.connect(func():
			if choice == "bye":
				close()
			else:
				_show(Game.talk(person, choice)))
		_options.add_child(b)
	if r.options.is_empty():
		var bye := Retro.button("  Goodbye", 0)
		bye.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bye.pressed.connect(close)
		_options.add_child(bye)
