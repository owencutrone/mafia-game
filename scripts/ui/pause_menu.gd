class_name PauseMenu
extends CanvasLayer
## Esc in a game: Resume, Save game, Settings, Main menu. Pauses the game while open.
## The parent (main.gd) provides save_game() -> bool.

var _dim := ColorRect.new()
var _card: PanelContainer
var _col := VBoxContainer.new()
var _settings: SettingsPanel
var _desk: Desk
var _phone: PhoneScreen
var _status := MenuStyle.label("", 16, MenuStyle.GOLD)


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0, 0, 0, 0.55)
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.add_child(center)
	_card = MenuStyle.panel()
	center.add_child(_card)
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 14)
	_card.add_child(holder)
	holder.add_child(_col)
	_col.add_theme_constant_override("separation", 12)
	_col.add_child(MenuStyle.label("Paused", 40, MenuStyle.TEXT, true))
	var resume := MenuStyle.button("Resume")
	resume.pressed.connect(close)
	_col.add_child(resume)
	var desk_b := MenuStyle.button("Desk (Tab)")
	desk_b.pressed.connect(open_desk)
	_col.add_child(desk_b)
	var inv_b := MenuStyle.button("Inventory (I)")
	inv_b.pressed.connect(open_inventory)
	_col.add_child(inv_b)
	var save_b := MenuStyle.button("Save game")
	save_b.pressed.connect(_save)
	_col.add_child(save_b)
	var set_b := MenuStyle.button("Settings")
	set_b.pressed.connect(func():
		_col.visible = false
		_settings.visible = true)
	_col.add_child(set_b)
	var menu_b := MenuStyle.button("Main menu")
	menu_b.pressed.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/title.tscn"))
	_col.add_child(menu_b)
	_col.add_child(_status)
	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.back_pressed.connect(func():
		_settings.visible = false
		_col.visible = true)
	holder.add_child(_settings)


func open_inventory() -> void:
	close()
	InventoryPanel.open(get_parent())


func open_desk() -> void:
	close()
	if _desk == null:
		_desk = Desk.new()
		get_parent().add_child(_desk)
	_desk.open()


func open() -> void:
	_status.text = ""
	_col.visible = true
	_settings.visible = false
	visible = true
	get_tree().paused = true
	Audio.ui_open()
	_dim.modulate.a = 0.0
	_card.pivot_offset = _card.size / 2.0
	_card.scale = Vector2(0.94, 0.94)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_dim, "modulate:a", 1.0, 0.15)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close() -> void:
	visible = false
	Audio.ui_close()
	get_tree().paused = false


func _save() -> void:
	var ok: bool = get_parent().save_game()
	_status.text = "Game saved." if ok else "Could not save."


func open_phone() -> void:
	if _phone == null:
		_phone = PhoneScreen.new()
		get_parent().add_child(_phone)
	_phone.open()


func _unhandled_input(event: InputEvent) -> void:
	if PhoneScreen.is_key(event) and not visible and not get_tree().paused and (_phone == null or not _phone.visible) and (_desk == null or not _desk.visible):
		open_phone()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_I and not visible and not get_tree().paused:
		open_inventory()
		get_viewport().set_input_as_handled()
		return
	if Desk._is_tab(event) and not visible and not get_tree().paused and (_desk == null or not _desk.visible):
		open_desk()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if not visible:
			open()
		elif _settings.visible:
			_settings.visible = false
			_col.visible = true
		else:
			close()
		get_viewport().set_input_as_handled()
