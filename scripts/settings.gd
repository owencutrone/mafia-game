extends Node
## Autoload "Settings": player options saved to user://settings.cfg, plus a one-shot flag
## the title screen uses to tell the game scene to load the saved game instead of a new one.
## Creates the "Music" and "Effects" audio buses (both feed Master) so they get their own sliders.

const PATH := "user://settings.cfg"
const BUSES := ["Master", "Music", "Effects", "Ambience"]
const TEXT_SPEEDS := [["Instant", 0.0], ["Fast", 90.0], ["Normal", 45.0], ["Slow", 22.0]] # letters per second, 0 = all at once

var volumes := {"Master": 0.8, "Music": 0.7, "Effects": 0.8, "Ambience": 0.6} # linear 0..1
var text_speed := 0 # index into TEXT_SPEEDS
var load_on_start := false # set by the title screen's Continue, read once by the city scene
const UI_SCALES := [["Small", 0.85], ["Normal", 1.0], ["Large", 1.2], ["Huge", 1.4]] # multiplies the whole UI

var fullscreen := false
var ui_scale := 1 # index into UI_SCALES
var look := 0 # which art style (see Look.STYLES), picked in Settings


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	cfg.set_value("video", "ui_scale", ui_scale)
	cfg.save(PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for b in BUSES:
		volumes[b] = clampf(float(cfg.get_value("volume", b, volumes[b])), 0.0, 1.0)
	look = int(cfg.get_value("video", "look", 0))
	fullscreen = bool(cfg.get_value("video", "fullscreen", false))
	ui_scale = clampi(int(cfg.get_value("video", "ui_scale", 1)), 0, UI_SCALES.size() - 1)
	text_speed = clampi(int(cfg.get_value("text", "speed", 0)), 0, TEXT_SPEEDS.size() - 1)


func _apply(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	var v: float = volumes[bus]
	AudioServer.set_bus_mute(i, v < 0.005)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
