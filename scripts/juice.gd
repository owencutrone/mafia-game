extends CanvasLayer
## Autoload. Fades every newly loaded scene in from black (city <-> interiors <-> heist), so cuts feel soft.
## Never blocks input: the cover ignores the mouse and only lasts 0.35 s.

var _cover := ColorRect.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover.color = Color.BLACK
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.modulate.a = 0.0
	add_child(_cover)
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
	if n.get_parent() == get_tree().root and n != self and not (n is Window) and n.name != "Audio":
		if n.scene_file_path != "":
			fade_in()


func fade_in(secs := 0.35) -> void:
	_cover.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_cover, "modulate:a", 0.0, secs)
