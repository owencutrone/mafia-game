extends Node
## F12 saves a clean screenshot (HUD hidden) of whatever is on screen; Shift+F12 keeps the HUD.
## Files go to user://screenshots/ (the toast shows the full folder path).


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F12:
		get_viewport().set_input_as_handled()
		_shoot(not event.shift_pressed)


func _shoot(clean: bool) -> void:
	var hidden: Array = []
	if clean:
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
			if n.visible:
				n.visible = false
				hidden.append(n)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	for n in hidden:
		n.visible = true
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var path := "user://screenshots/mafia_%s.png" % stamp
	var err := img.save_png(path)
	var msg := "Screenshot saved: " + ProjectSettings.globalize_path(path) if err == OK else "Could not save the screenshot."
	print(msg)
	if Game.has_signal("news"):
		Game.news.emit(msg)
