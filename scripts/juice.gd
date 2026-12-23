extends CanvasLayer
## Autoload. Fades every newly loaded scene in from black (city <-> interiors <-> heist), so cuts feel soft.
## Never blocks input: the cover ignores the mouse and only lasts 0.35 s.

var _cover := ColorRect.new()
var trauma := 0.0 ## camera shake 0..1 (squared for the offset); decays by itself, read by CameraController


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


## Camera shake: crashes, rams, big hits. amount 0..1 adds to the current trauma (capped at 1).
func shake(amount: float) -> void:
	if Settings.reduce_shake:
		return
	trauma = minf(1.0, trauma + clampf(amount, 0.0, 1.0))


## Hit-stop: freezes the game for a few frames on a hard impact. Ignores the slowdown itself so it always ends.
func hitstop(secs := 0.06) -> void:
	if Settings.reduce_shake or Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.05
	get_tree().create_timer(secs, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


func _process(delta: float) -> void:
	trauma = maxf(0.0, trauma - delta * 1.6)
