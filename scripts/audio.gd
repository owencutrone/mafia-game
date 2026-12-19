extends Node
## Autoload "Audio": hover and click sounds on every button, plus a few one-shot effects.
## The sounds were generated for the Stone Age project (our own, free to ship).
## Music comes later, in a 1930s-to-modern mafia style.

const SFX_DIR := "res://assets/audio/sfx/"

var _cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var b := node as BaseButton
		b.mouse_entered.connect(func(): if not b.disabled: play_sfx("ui_hover_0", 0.0, -10.0))
		b.pressed.connect(func(): play_sfx("ui_click_0", 0.0, -4.0))


func play_sfx(sfx_name: String, semitones := 0.0, volume_db := 0.0) -> void:
	if not _cache.has(sfx_name):
		var path := SFX_DIR + sfx_name + ".ogg"
		_cache[sfx_name] = load(path) if ResourceLoader.exists(path) else null
	if _cache[sfx_name] == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = _cache[sfx_name]
	p.bus = "Effects"
	p.volume_db = volume_db
	p.pitch_scale = pow(2.0, semitones / 12.0)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func ui_open() -> void: play_sfx("ui_open", 0.0, -4.0)
func ui_close() -> void: play_sfx("ui_close", 0.0, -4.0)
func reward() -> void: play_sfx("reward_medium")
func bad() -> void: play_sfx("bad")
func step() -> void: play_sfx("footsteps", randf_range(-2.0, 2.0), -14.0)
