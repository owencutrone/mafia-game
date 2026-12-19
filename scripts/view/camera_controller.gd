extends Camera2D
## Arrow keys to pan, mouse wheel to zoom, right or middle drag to pan.
## WASD drives the car (city.gd); while driving, the camera follows it.

const PAN_SPEED := 700.0
const ZOOM_STEP := 1.1
const MIN_ZOOM := 0.3
const MAX_ZOOM := 3.0

var follow := false # set by the city while the player drives with WASD
var follow_pos := Vector2.ZERO


func _process(delta: float) -> void:
	var dir := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if dir != Vector2.ZERO:
		follow = false
	position += dir.limit_length(1.0) * PAN_SPEED * delta / zoom.x
	if follow:
		position = position.lerp(follow_pos, minf(1.0, delta * 6.0))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if get_viewport().gui_get_hovered_control() != null:
			return # scrolling a panel (like People & Gangs) must not zoom the map
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(zoom.x * ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(zoom.x / ZOOM_STEP)
	elif event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
		follow = false
		position -= event.relative / zoom.x


func _set_zoom(z: float) -> void:
	z = clampf(z, MIN_ZOOM, MAX_ZOOM)
	zoom = Vector2(z, z)
