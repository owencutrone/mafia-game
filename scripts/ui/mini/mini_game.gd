class_name MiniGame
extends Control
## Base for the one-verb arcade bits (side activities, scripts/world/side_games.gd). 60 seconds at most.
## Subclass: set title/hint in setup(), override begin(), step(d), paint(r), key(k), and call finish(score, line).
## score is 0..1. done is emitted with the score after the player dismisses the result, or -1.0 if they walk away (Esc).

signal done(score: float)

const ACT := [KEY_SPACE, KEY_E, KEY_ENTER, KEY_KP_ENTER]

var title := ""
var hint := ""
var stake := "" # shown on the intro card: "Entry $20 · win up to $120"
var state := "intro" # intro, play, over
var t := 0.0 # seconds since the game began
var score := 0.0
var result := ""
var held := false # action key or mouse button is down right now
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ThemeDB.fallback_font
	setup()


func setup() -> void:
	pass


func begin() -> void:
	pass


func step(_d: float) -> void:
	pass


func paint(_r: Rect2) -> void:
	pass


func key(_k: int) -> void: # a key went down (or the mouse button, as KEY_SPACE)
	pass


func finish(s: float, line: String) -> void:
	if state == "over":
		return
	score = clampf(s, 0.0, 1.0)
	result = line
	state = "over"


func box() -> Rect2:
	var sz := Vector2(860, 540)
	return Rect2((size - sz) / 2.0, sz)


func _process(d: float) -> void:
	size = get_viewport_rect().size # a CanvasLayer parent gives no anchors to resolve
	if state == "play":
		t += d
		step(d)
	queue_redraw()


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var k := -1
	if e is InputEventKey:
		var ke := e as InputEventKey
		if ke.keycode in ACT:
			held = ke.pressed
		if ke.pressed and not ke.echo:
			k = ke.keycode
	elif e is InputEventMouseButton:
		var me := e as InputEventMouseButton
		if me.button_index == MOUSE_BUTTON_LEFT:
			held = me.pressed
			if me.pressed:
				k = KEY_SPACE
	if k == -1:
		if e is InputEventKey or e is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if k == KEY_ESCAPE:
		done.emit(-1.0)
		return
	if k in ACT:
		match state:
			"intro":
				state = "play"
				t = 0.0
				begin()
				return
			"over":
				done.emit(score)
				return
	if state == "play":
		key(k)


func txt(s: String, at: Vector2, size_px := 20, col := Retro.CREAM, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(_font, at, s, align, w, size_px, col)


func mid(s: String, y: float, size_px := 20, col := Retro.CREAM) -> void:
	var r := box()
	draw_string(_font, Vector2(r.position.x, y), s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size_px, col)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.72))
	var r := box()
	draw_rect(r, Color(0.07, 0.055, 0.045, 0.97))
	draw_rect(r, Color(Retro.EDGE, 0.6), false, 2.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 54)), Color(Retro.INK, 0.9))
	txt(title.to_upper(), r.position + Vector2(22, 38), 32, Retro.EDGE)
	if stake != "":
		txt(stake, r.position + Vector2(r.size.x - 22 - 380, 36), 16, Retro.DIM, 380.0, HORIZONTAL_ALIGNMENT_RIGHT)
	match state:
		"intro":
			mid(hint, r.position.y + 230, 22)
			mid("Press SPACE to start   ·   Esc to walk away", r.position.y + 330, 18, Retro.EDGE)
		"play":
			paint(r)
			txt(hint, r.position + Vector2(22, r.size.y - 16), 15, Retro.DIM)
		"over":
			paint(r)
			draw_rect(Rect2(r.position + Vector2(0, 190), Vector2(r.size.x, 130)), Color(0, 0, 0, 0.82))
			mid(result, r.position.y + 250, 30, Retro.GREEN if score >= 0.5 else Retro.HOT)
			mid("SPACE to continue", r.position.y + 295, 16, Retro.DIM)


## Success grade: clearing the task scores 0.6 to 1.0 by how cleanly, failing scores under 0.35.
static func grade(ok: bool, clean: float, partial := 0.0) -> float:
	return 0.6 + 0.4 * clampf(clean, 0.0, 1.0) if ok else 0.33 * clampf(partial, 0.0, 1.0)
