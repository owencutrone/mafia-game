extends Camera2D
## Arrow keys to pan, mouse wheel to zoom, right or middle drag to pan.
## WASD drives the car (city.gd); while driving, the camera follows it.

const PAN_SPEED := 700.0
const ZOOM_STEP := 1.1
const MIN_ZOOM := 0.3
const MAX_ZOOM := 3.0

var follow := false # set by the city while the player drives with WASD
var follow_pos := Vector2.ZERO
var drive_speed := 0.0 ## px/s of the player's car (city.gd sets it each frame); zooms the view out as you go faster
var user_zoom := 0.0 ## the zoom the player chose with the wheel; 0 until first set
const SPEED_ZOOM_OUT := 0.2 # fraction of zoom given up at 300 px/s


func _ready() -> void:
	user_zoom = zoom.x


func _process(delta: float) -> void:
	var dir := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if dir != Vector2.ZERO:
		follow = false
	position += dir.limit_length(1.0) * PAN_SPEED * delta / zoom.x
	if follow:
		position = position.lerp(follow_pos, minf(1.0, delta * 6.0))
	_speed_zoom(delta)
	var t: float = Juice.trauma * Juice.trauma # shake: random offset scaled by trauma squared, in screen px
	offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 14.0 * t / zoom.x if t > 0.0005 else Vector2.ZERO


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


## Driving fast pulls the camera back a little so you see the road ahead; it eases back when you slow down or stop following.
func _speed_zoom(delta: float) -> void:
	if user_zoom <= 0.0:
		return
	var out := clampf(absf(drive_speed) / 300.0, 0.0, 1.0) * SPEED_ZOOM_OUT if follow else 0.0
	var want := clampf(user_zoom * (1.0 - out), MIN_ZOOM, MAX_ZOOM)
	if absf(zoom.x - want) > 0.0005:
		var z := lerpf(zoom.x, want, minf(1.0, delta * 2.5))
		zoom = Vector2(z, z)


func _set_zoom(z: float) -> void:
	z = clampf(z, MIN_ZOOM, MAX_ZOOM)
	user_zoom = z
	zoom = Vector2(z, z)
