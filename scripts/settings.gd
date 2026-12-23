extends Node
## Autoload "Settings": player options saved to user://settings.cfg, plus a one-shot flag
## the title screen uses to tell the game scene to load the saved game instead of a new one.
## Creates the "Music" and "Effects" audio buses (both feed Master) so they get their own sliders.

const PATH := "user://settings.cfg"
const BUSES := ["Master", "Music", "Effects", "Ambience"]
const TEXT_SPEEDS := [["Instant", 0.0], ["Fast", 90.0], ["Normal", 45.0], ["Slow", 22.0]] # letters per second, 0 = all at once

var volumes := {"Master": 0.8, "Music": 0.7, "Effects": 0.8, "Ambience": 0.6} # linear 0..1
var babble := true # little voiced blips while dialogue types out
var text_speed := 0 # index into TEXT_SPEEDS
var load_on_start := false # set by the title screen's Continue, read once by the city scene
const UI_SCALES := [["Small", 0.85], ["Normal", 1.0], ["Large", 1.2], ["Huge", 1.4]] # multiplies the whole UI

var fullscreen := false
var reduce_shake := false # no camera shake or hit-stop (accessibility)
var low_graphics := false # city: no rain reflections, no window glow pools, no headlight cones, no ground detail
var ui_scale := 1 # index into UI_SCALES
var no_timer := false # Santo Perro: timed choices wait for you instead of running out
var binds := {} # rebound city keys: action -> physical keycode (see Keys)
var look := 0 # which art style (see Look.STYLES), picked in Settings


func _ready() -> void:
	if OS.is_debug_build():
		_add_fps_counter() # hidden for players; F3 shows it, --dev starts with it on
		var dev := OS.get_cmdline_user_args().has("--dev") or OS.get_cmdline_args().has("--dev") or OS.get_environment("MADEMAN_DEV") == "1"
		(get_meta("fps_label") as Label).visible = dev
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fit_window()
	for n in ["Music", "Effects", "Ambience"]:
		if AudioServer.get_bus_index(n) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, n)
			AudioServer.set_bus_send(i, "Master")
	_load()
	for b in BUSES:
		_apply(b)
	apply_display()


func apply_display() -> void:
	var w := get_window()
	if w == null:
		return
	w.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	w.content_scale_factor = UI_SCALES[ui_scale][1]


func toggle_fullscreen() -> void:
	fullscreen = not fullscreen
	apply_display()
	save()


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F3 and has_meta("fps_label"):
		var lab: Label = get_meta("fps_label") # debug builds: F3 shows or hides the fps counter
		lab.visible = not lab.visible


func set_volume(bus: String, v: float) -> void:
	volumes[bus] = clampf(v, 0.0, 1.0)
	_apply(bus)


func save() -> void:
	var cfg := ConfigFile.new()
	for b in BUSES:
		cfg.set_value("volume", b, volumes[b])
	cfg.set_value("video", "look", look)
	cfg.set_value("text", "speed", text_speed)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "low_graphics", low_graphics)
	cfg.set_value("video", "reduce_shake", reduce_shake)
	cfg.set_value("video", "ui_scale", ui_scale)
	cfg.set_value("text", "babble", babble)
	cfg.set_value("text", "no_timer", no_timer)
	for k in binds:
		cfg.set_value("keys", k, int(binds[k]))
	cfg.save(PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for b in BUSES:
		volumes[b] = clampf(float(cfg.get_value("volume", b, volumes[b])), 0.0, 1.0)
	look = int(cfg.get_value("video", "look", 0))
	fullscreen = bool(cfg.get_value("video", "fullscreen", false))
	low_graphics = bool(cfg.get_value("video", "low_graphics", false))
	reduce_shake = bool(cfg.get_value("video", "reduce_shake", false))
	ui_scale = clampi(int(cfg.get_value("video", "ui_scale", 1)), 0, UI_SCALES.size() - 1)
	babble = bool(cfg.get_value("text", "babble", true))
	no_timer = bool(cfg.get_value("text", "no_timer", false))
	text_speed = clampi(int(cfg.get_value("text", "speed", 0)), 0, TEXT_SPEEDS.size() - 1)
	if cfg.has_section("keys"):
		for k in cfg.get_section_keys("keys"):
			binds[k] = int(cfg.get_value("keys", k))


func _apply(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	var v: float = volumes[bus]
	AudioServer.set_bus_mute(i, v < 0.005)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))


## The project asks for a 1600x900 window; on a smaller screen that hangs off the bottom
## (taskbar and all) and hides the dialogue bar. Shrink it to fit and center it.
func _fit_window() -> void:
	if DisplayServer.get_name() == "headless" or DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var want := DisplayServer.window_get_size()
	var fit := Vector2i(mini(want.x, usable.size.x - 40), mini(want.y, usable.size.y - 80))
	if fit != want:
		DisplayServer.window_set_size(fit)
	DisplayServer.window_set_position(usable.position + (usable.size - fit) / 2)


## Debug builds only: frames per second and city draw cost in the corner. F3 hides it.
func _add_fps_counter() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 200
	add_child(layer)
	var lab := Label.new()
	lab.position = Vector2(6, 4)
	lab.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	lab.add_theme_color_override("font_outline_color", Color.BLACK)
	lab.add_theme_constant_override("outline_size", 4)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(lab)
	var t := Timer.new()
	t.wait_time = 0.5
	t.timeout.connect(func(): lab.text = "%d fps  %.1f ms" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0)])
	add_child(t)
	t.start()
	set_meta("fps_label", lab)

