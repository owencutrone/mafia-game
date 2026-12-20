class_name IntroCard
extends CanvasLayer
## Short tone-setting intro before a new game: three lines fade in over black. Click or Space continues; Esc skips. Nothing leaves on its own.

const LINES := [
	["Every family has a table.", 22, false],
	["Yours has a Nonna who feeds everyone, a crazy uncle, loud cousins, and a few secrets.", 20, false],
	["ROCCO SANTORO is the boss's son. So naturally he washes the dishes.", 26, true],
]
const HOLD := 1.7

var _skipped := false
var _next := false


static func play(parent: Node) -> void:
	var c := IntroCard.new()
	parent.add_child(c)
	await c._run()
	c.queue_free()


func _run() -> void:
	layer = 60
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.02, 1.0)
	dim.modulate.a = 0.0
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	box.custom_minimum_size = Vector2(760, 0)
	center.add_child(box)
	var labels: Array[Label] = []
	for l in LINES:
		var lb := Retro.label(l[0], l[1], Retro.EDGE if l[2] else Retro.TEXT, l[2])
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.modulate.a = 0.0
		box.add_child(lb)
		labels.append(lb)
	var tw := create_tween()
	tw.tween_property(dim, "modulate:a", 1.0, 0.6)
	await tw.finished
	for lb in labels:
		if _skipped:
			break
		create_tween().tween_property(lb, "modulate:a", 1.0, 0.7)
		_next = false
		await _wait(HOLD) # lines appear on their own, but a click reveals the next one sooner
	_next = false
	while not _next and not _skipped: # then it stays until the player is done reading
		await get_tree().process_frame


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec and not _skipped and not _next:
		await get_tree().process_frame
		t += get_process_delta_time()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k == KEY_ESCAPE or k == KEY_TAB:
			_skipped = true
		elif k == KEY_SPACE or k == KEY_ENTER or k == KEY_E:
			_next = true
		else:
			return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_next = true
		get_viewport().set_input_as_handled()
