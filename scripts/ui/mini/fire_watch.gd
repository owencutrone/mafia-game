class_name FireWatch
extends Control
## Santo Perro, mission 13. Three wordless moments of the fire, with nothing for the player to do. That is the point.
##   begin    the HUD and the music go away and a black sheet covers the city, so nothing cheerful shows between scenes
##   wall     the photo wall upstairs going black: D-Bo's jersey, Shawn's trophy, the rosary
##   silence  no sound at all, `secs` seconds (12) on Shawn's face while the fire burns behind him and the rain starts
## The HUD, music and sheet come back when the mission loads the city again. Esc ends a moment after 3 seconds, for replays.

const GROUP := "fire_sheet"
const SKIP_AFTER := 3.0
const WALL_SECS := 8.0

signal over

var part := "wall"
var secs := WALL_SECS
var t := 0.0
var _done := false
var _was_muted := false
var _face: Texture2D


static func play_mission(parent: Node, cfg: Dictionary) -> Dictionary:
	_sheet(parent)
	var p := str(cfg.get("part", "wall"))
	if p == "begin":
		return {"ok": true}
	var layer := CanvasLayer.new()
	layer.layer = 46
	parent.add_child(layer)
	var w := FireWatch.new()
	w.part = p
	w.secs = float(cfg.get("secs", WALL_SECS))
	layer.add_child(w)
	await w.over
	layer.queue_free()
	return {"ok": true}


## Quiet the screen. Safe to call again: a save loaded in the middle of the fire lands on any part.
static func _sheet(parent: Node) -> void:
	Hud.hide_all(parent.get_tree(), "fire")
	Audio.stop_music(0.4)
	if parent.get_tree().get_first_node_in_group(GROUP) != null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 44 # over the city, under the scenes
	layer.add_to_group(GROUP)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	parent.add_child(layer)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_was_muted = AudioServer.is_bus_mute(0)
	if part == "silence":
		AudioServer.set_bus_mute(0, true)
		_face = Portraits.get_portrait("shawn")


func _exit_tree() -> void:
	if part == "silence":
		AudioServer.set_bus_mute(0, _was_muted)


func _process(d: float) -> void:
	size = get_viewport_rect().size
	t += d
	queue_redraw()
	if t >= secs:
		_end()


func _end() -> void:
	if not _done:
		_done = true
		over.emit()


func _input(e: InputEvent) -> void:
	if not (e is InputEventKey or e is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and t >= SKIP_AFTER:
		_end()


func _flicker(k: float) -> float:
	return 0.5 + 0.25 * sin(t * 7.3 + k) + 0.25 * sin(t * 11.9 + k * 2.7)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("050304"))
	if part == "silence":
		_silence()
	else:
		_wall()
	var fade := maxf(1.0 - t / 0.8, 1.0 - (secs - t) / (2.0 if part == "silence" else 0.8))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, clampf(fade, 0.0, 1.0)))


## Three things on a nail each, and the light going off them one by one.
func _wall() -> void:
	var u := size.y / 720.0
	var gone := func(i: int) -> float: return clampf((t - 1.6 - i * 1.9) / 1.4, 0.0, 1.0)
	var glow := 0.55 + 0.45 * _flicker(0.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color("8a5526").darkened(1.0 - glow * (1.0 - 0.9 * gone.call(2))))
	for x in range(0, int(size.x / (46.0 * u)) + 1): # wallpaper
		draw_rect(Rect2(x * 46.0 * u, 0, 3 * u, size.y), Color(0, 0, 0, 0.12))
	var c := size * 0.5 - Vector2(0, 40 * u)
	# D-Bo: "To Mama Edie, love, Darius"
	var a: float = gone.call(0)
	var f := Rect2(c + Vector2(-400, -150) * u, Vector2(220, 280) * u)
	draw_rect(f, Color("4a2e1a").lerp(Color("0a0706"), a))
	draw_rect(f.grow(-12 * u), Color("12939f").lerp(Color("0a0706"), a))
	draw_rect(Rect2(f.position + Vector2(50, 110) * u, Vector2(120, 158) * u), Color("e8802a").lerp(Color("0a0706"), a))
	draw_circle(f.position + Vector2(110, 78) * u, 36 * u, Color("7a4a2e").lerp(Color("0a0706"), a))
	draw_string(ThemeDB.fallback_font, f.position + Vector2(50, 210) * u, "88", HORIZONTAL_ALIGNMENT_CENTER, 120 * u, int(64 * u), Color("fdf6e3").lerp(Color("0a0706"), a))
	# Shawn at 14, holding a trophy
	a = gone.call(1)
	f = Rect2(c + Vector2(-90, -120) * u, Vector2(180, 220) * u)
	draw_rect(f, Color("c9a24a").lerp(Color("0a0706"), a))
	draw_rect(f.grow(-10 * u), Color("b8c8c0").lerp(Color("0a0706"), a))
	draw_rect(Rect2(f.position + Vector2(48, 98) * u, Vector2(64, 112) * u), Color("2a2a34").lerp(Color("0a0706"), a))
	draw_circle(f.position + Vector2(80, 72) * u, 26 * u, Color("8a5a3a").lerp(Color("0a0706"), a))
	draw_rect(Rect2(f.position + Vector2(118, 84) * u, Vector2(26, 34) * u), Color("f2c14e").lerp(Color("0a0706"), a))
	draw_rect(Rect2(f.position + Vector2(127, 118) * u, Vector2(8, 26) * u), Color("f2c14e").lerp(Color("0a0706"), a))
	# the rosary
	a = gone.call(2)
	var n := c + Vector2(290, -130) * u
	for i in 26:
		var k := i / 26.0 * TAU
		draw_circle(n + Vector2(sin(k) * 44, 74 - cos(k) * 74) * u, 5.5 * u, Color("a03a3a").lerp(Color("0a0706"), a))
	for i in 4:
		draw_circle(n + Vector2(0, 160 + i * 13) * u, 5.0 * u, Color("a03a3a").lerp(Color("0a0706"), a))
	draw_rect(Rect2(n + Vector2(-4, 212) * u, Vector2(8, 54) * u), Color("d8b45a").lerp(Color("0a0706"), a))
	draw_rect(Rect2(n + Vector2(-17, 226) * u, Vector2(34, 8) * u), Color("d8b45a").lerp(Color("0a0706"), a))
	_flames(u, 0.35 + 0.65 * clampf(t / secs, 0.0, 1.0), 0.8)


func _flames(u: float, height: float, alpha: float) -> void:
	for layer in 3:
		var col: Color = [Color("8a2410"), Color("d8581a"), Color("f2b03a")][layer]
		var w := 58.0 * u
		for i in int(size.x / w) + 2:
			var k := i * 1.7 + layer * 2.3
			var h := size.y * height * (0.62 - layer * 0.17) * (0.55 + 0.45 * _flicker(k))
			var x := i * w - w * 0.5 + layer * 17.0 * u
			draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.75, size.y), Vector2(x + sin(t * 5.0 + k) * 13 * u, size.y - h), Vector2(x + w * 0.75, size.y)]), Color(col, alpha))


## He does not cry. He can't.
func _silence() -> void:
	var u := size.y / 720.0
	draw_rect(Rect2(Vector2.ZERO, size), Color("3a1409").lerp(Color("5a1e0a"), _flicker(1.0)))
	_flames(u, 1.15, 0.55)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.03, 0.45)) # the fire is behind him, out of focus
	var push := 1.0 + 0.05 * t / secs
	var s := 600.0 * u * push
	var at := Vector2(size.x * 0.5 - s * 0.5, size.y - s)
	if _face != null:
		var lit := 0.62 + 0.12 * _flicker(3.0)
		draw_texture_rect(_face, Rect2(at, Vector2(s, s)), false, Color(lit, lit * 0.8, lit * 0.72))
	var rain := clampf((t - 3.5) / 3.0, 0.0, 1.0)
	for i in int(230 * rain):
		var sp := 900.0 + fposmod(i * 37.0, 500.0)
		var p := Vector2(fposmod(i * 197.3 - t * 90.0, size.x), fposmod(i * 91.7 + t * sp, size.y + 60.0) - 30.0)
		draw_line(p, p + Vector2(-2.5, 26) * u, Color(0.75, 0.8, 0.9, 0.3), 1.5 * u)
