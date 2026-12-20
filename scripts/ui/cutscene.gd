class_name Cutscene
extends CanvasLayer
## Lightweight data-driven cutscenes. A scene is an Array of shot Dictionaries (see content/cutscenes.json):
##   {"bg": "car"|"city"|"black", "cast": ["tony", "cab"]}   set the backdrop / who is on screen (max 2)
##   {"say": "tony", "text": "..."}                           one spoken line ("" = narrator, "you" = the player)
##   {"ask": [{"text", "rel": {id: n}, "money": n, "fact": "x", "remember": "...", "reply": [{say, text}]}]}
##   {"title": "BIG", "sub": "small"}  {"fade": "out"|"in"}  {"wait": 1.0}  {"time": hours}  {"sfx": "name"}
## Placeholders in text: {to} (destination), {fare}, plus anything in the `vars` passed to play().
## Usage: var res: Dictionary = await Cutscene.play(self, shots, {"to": "Pier 9"})
## Result: {"skipped": bool, "hours": float (sum of "time" shots, even when skipped), "picks": [indexes]}.
## Always skippable: Esc or Tab skips the rest (choices left unpicked change nothing). Space / Enter / E / click advance.

signal _go
const BAR := 70.0

var _shots: Array = []
var _vars := {}
var _skipped := false
var _hours := 0.0
var _picks: Array = []
var _bg := "black"
var _scroll := 0.0
var _speed := 0.0
var _cast: Array = []
var _canvas := Control.new()
var _stage := Control.new()
var _bars: Array[ColorRect] = []
var _fade := ColorRect.new()
var _slab: Slab
var _ribbon: Slab
var _name := Retro.label("", 22, Color("14100d"), true)
var _text := Retro.label("", 22, Retro.TEXT)
var _choices := VBoxContainer.new()
var _hint := Retro.label("Space: next  ·  Esc: skip", 14, Retro.DIM)
var _title_box := VBoxContainer.new()
var _babble := Babble.new()
var _typing := false
var _asking := false
var _portraits := {}


static func play(parent: Node, shots: Array, vars := {}) -> Dictionary:
	var c := Cutscene.new()
	c._shots = shots
	c._vars = vars
	parent.add_child(c)
	var res: Dictionary = await c._run()
	c.queue_free()
	return res


func _ready() -> void:
	layer = 45
	add_to_group("cutscene") # the city treats the map as busy while one plays
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP # nothing underneath is clickable during a scene
	_canvas.draw.connect(_draw_bg)
	add_child(_canvas)
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_stage)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_canvas.add_child(b)
		_bars.append(b)
	_slab = Slab.new(Color("14100d"), Color("f2e8d0"), 16, 14)
	_slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_slab)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_slab.add_child(col)
	_text.custom_minimum_size = Vector2(700, 64)
	col.add_child(_text)
	col.add_child(_choices)
	_choices.add_theme_constant_override("separation", 6)
	_ribbon = Slab.new(Retro.HOT, Color("f2e8d0"), 14, 2)
	_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon.add_child(_name)
	_canvas.add_child(_ribbon)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_hint)
	_title_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_title_box)
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	add_child(_babble)
	_slab.visible = false
	_ribbon.visible = false
	_hint.visible = false
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	_bars[0].position = Vector2.ZERO
	_bars[0].size = Vector2(vp.x, BAR)
	_bars[1].position = Vector2(0, vp.y - BAR)
	_bars[1].size = Vector2(vp.x, BAR)
	_text.custom_minimum_size.x = maxf(vp.x - 260, 300.0)
	_hint.position = Vector2(vp.x - 260, vp.y - 30)
	_place_cast()


# ---------- public so tests and the skip key can drive it ----------
func advance() -> void:
	if _typing:
		_typing = false
		_text.visible_ratio = 1.0
		_babble.stop()
		return
	_go.emit()


func skip() -> void:
	_skipped = true
	_go.emit()


func pick(i: int) -> void:
	if _asking:
		_picks.append(i)
		_asking = false
		_go.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k == KEY_ESCAPE or k == KEY_TAB:
			skip()
		elif _asking and k >= KEY_1 and k <= KEY_4:
			pick(k - KEY_1)
		elif not _asking and (k == KEY_SPACE or k == KEY_ENTER or k == KEY_E):
			advance()
		else:
			return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _asking:
		advance()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_scroll += delta * _speed
	var vp := get_viewport().get_visible_rect().size # the slab sits on the bottom bar and grows upward
	_slab.position = Vector2(60, vp.y - BAR - 24 - _slab.size.y)
	_ribbon.position = Vector2(84, _slab.position.y - 26)
	_canvas.queue_redraw()


# ---------- running ----------
func _run() -> Dictionary:
	var open := create_tween()
	open.set_parallel(true)
	open.tween_property(_fade, "color:a", 0.0, 0.5)
	for b in _bars:
		b.modulate.a = 0.0
		open.tween_property(b, "modulate:a", 1.0, 0.5)
	await open.finished
	for shot: Dictionary in _shots:
		if _skipped:
			if shot.has("time"):
				_hours += float(shot.time)
			continue # time still passes on skip; nothing else does
		await _shot(shot)
	_babble.stop()
	var out := create_tween()
	out.tween_property(_fade, "color:a", 1.0, 0.35)
	await out.finished
	var res := {"skipped": _skipped, "hours": _hours, "picks": _picks}
	return res


func _fmt(s: String) -> String:
	for k: String in _vars:
		s = s.replace("{" + k + "}", str(_vars[k]))
	return s


func _shot(s: Dictionary) -> void:
	if s.has("time"):
		_hours += float(s.time)
	if s.has("bg"):
		_bg = str(s.bg)
		_speed = 260.0 if _bg == "car" else (30.0 if _bg == "city" else 0.0)
	if s.has("cast"):
		_set_cast(s.cast)
	if s.has("sfx"):
		var sfx := str(s.sfx)
		if Audio.has_method(sfx):
			Audio.call(sfx)
	if s.has("fade"):
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 1.0 if s.fade == "out" else 0.0, 0.6)
		await tw.finished
	if s.has("title"):
		await _show_title(_fmt(str(s.title)), _fmt(str(s.get("sub", ""))))
	if s.has("say"):
		await _say(str(s.say), _fmt(str(s.text)), str(s.get("name", "")))
	if s.has("ask"):
		await _ask(s.ask)
	if s.has("wait"):
		await _wait(float(s.wait))


func _wait(t: float) -> void:
	var left := t
	while left > 0.0 and not _skipped:
		await get_tree().process_frame
		left -= get_process_delta_time()


func _show_title(big: String, small: String) -> void:
	_slab.visible = false
	_ribbon.visible = false
	for c in _title_box.get_children():
		c.queue_free()
	var a := Retro.label(big, 54, Retro.EDGE, true)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_box.add_child(a)
	if small != "":
		var b := Retro.label(small, 22, Retro.DIM)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_title_box.add_child(b)
	_title_box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_title_box, "modulate:a", 1.0, 0.5)
	await tw.finished
	if not _skipped:
		var hint := Retro.label("Click to continue", 16, Retro.DIM)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_title_box.add_child(hint)
		await _go # never cut away on a timer: the player decides when to move on
	var out := create_tween()
	out.tween_property(_title_box, "modulate:a", 0.0, 0.4)
	await out.finished


func _speaker_name(id: String) -> String:
	if id == "you":
		return "You"
	if id == "cab":
		return "Driver"
	if Game.PEOPLE.has(id):
		return str(Game.PEOPLE[id].name).split(" ")[0].replace("\"", "").to_upper()
	return ""


func _say(who: String, text: String, label := "") -> void:
	_title_box.modulate.a = 0.0
	_slab.visible = true
	_hint.visible = true
	_ribbon.visible = who != "" or label != ""
	_name.text = label if label != "" else _speaker_name(who)
	_text.text = text
	_text.modulate = Retro.DIM if (who == "" and label == "") else Color.WHITE
	for p: String in _portraits:
		_portraits[p].modulate = Color.WHITE if (p == who or who == "" or who == "you") else Color(0.5, 0.5, 0.55)
	if who != "":
		Game.meet(who)
	var cps: float = Settings.TEXT_SPEEDS[Settings.text_speed][1]
	_typing = cps > 0.0 and text.length() > 0
	_babble.speak(who, text, cps)
	if _typing:
		_text.visible_ratio = 0.0
		var tw := create_tween()
		tw.tween_property(_text, "visible_ratio", 1.0, text.length() / cps)
		tw.finished.connect(func(): _typing = false)
	else:
		_text.visible_ratio = 1.0
	await _go
	_babble.stop()


func _ask(opts: Array) -> void:
	for c in _choices.get_children():
		c.queue_free()
	var chosen := -1
	for i in opts.size():
		var o: Dictionary = opts[i]
		var b := Retro.button("  %d. %s" % [i + 1, _fmt(str(o.text))], 0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size = Vector2(520, 38)
		b.pressed.connect(pick.bind(i))
		_choices.add_child(b)
	_asking = true
	await _go
	for c in _choices.get_children():
		c.queue_free()
	if _skipped or _picks.is_empty():
		_asking = false
		return
	chosen = clampi(int(_picks[-1]), 0, opts.size() - 1)
	var o: Dictionary = opts[chosen]
	_apply(o)
	for line: Dictionary in o.get("reply", []):
		if _skipped:
			break
		await _say(str(line.get("say", "")), _fmt(str(line.text)), str(line.get("name", "")))


func _apply(o: Dictionary) -> void:
	for id: String in o.get("rel", {}):
		if Game.people.has(id):
			Game._rel(id, int(o.rel[id]))
	if o.has("money"):
		Game._cash(int(o.money), str(o.get("label", "Cutscene")))
	if o.has("fact"):
		Game.facts[str(o.fact)] = true
	if o.has("remember"):
		Game.remember(str(o.remember))
	Game.changed.emit()


# ---------- cast ----------
func _set_cast(ids: Array) -> void:
	for p: Node in _portraits.values():
		p.queue_free()
	_portraits.clear()
	_cast = ids.slice(0, 2)
	for id: String in _cast:
		if Game.PEOPLE.has(id):
			var p := Portrait.new()
			p.person = id
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_stage.add_child(p)
			_portraits[id] = p
		elif id == "cab":
			var d := Control.new()
			d.mouse_filter = Control.MOUSE_FILTER_IGNORE
			d.draw.connect(_draw_cabbie.bind(d))
			_stage.add_child(d)
			_portraits[id] = d
	_place_cast()


func _place_cast() -> void:
	var vp := get_viewport().get_visible_rect().size
	var n := 0
	for id: String in _cast:
		if not _portraits.has(id):
			continue
		var p: Control = _portraits[id]
		p.size = Vector2(330, 460)
		var x := vp.x * (0.62 if n == 0 else 0.30) - 165.0 # first person right of centre, second on the left
		if _cast.size() == 1:
			x = vp.x * 0.62 - 165.0
		p.position = Vector2(x, vp.y - BAR - 24 - 190 - 400)
		p.queue_redraw()
		n += 1


func _draw_cabbie(c: Control) -> void:
	c.size = Vector2(330, 460)
	c.draw_circle(Vector2(165, 150), 62, Color("22180f"))
	c.draw_rect(Rect2(90, 190, 150, 270), Color("22180f"))
	c.draw_rect(Rect2(95, 70, 140, 30), Color("1a120b"))
	c.draw_rect(Rect2(120, 52, 90, 30), Color("1a120b"))


# ---------- backdrop ----------
func _draw_bg() -> void:
	var vp := get_viewport().get_visible_rect().size
	if _bg == "black":
		_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color("0b0807"))
		return
	var night: bool = Clock.is_dark(Game.hour())
	var top := Color("0d1424") if night else Color("e9a35f")
	var bot := Color("2a2438") if night else Color("f6d9a0")
	var hz := vp.y * 0.58
	for i in 12:
		var f := i / 11.0
		_canvas.draw_rect(Rect2(0, f * hz, vp.x, hz / 11.0 + 1), top.lerp(bot, f))
	# two layers of rooftops sliding past
	for layer in 2:
		var sp := _scroll * (0.4 if layer == 0 else 1.0)
		var base := Color("1b1722") if layer == 0 else Color("0f0c12")
		if not night:
			base = Color("7a5a52") if layer == 0 else Color("4a3430")
		var w := 120.0
		var off := fmod(sp, w * 8.0)
		for i in int(vp.x / w) + 10:
			var seed := float((i + int(sp / (w * 8.0)) * 8) % 8)
			var bh := 90.0 + fposmod(seed * 53.0 + layer * 31.0, 140.0) + layer * 30.0
			var x := i * w - off
			_canvas.draw_rect(Rect2(x, hz - bh, w - 6, bh + vp.y), base)
			if night:
				for wy in range(int(bh / 40.0)):
					if fposmod(seed * 7.0 + wy * 3.0 + layer, 3.0) < 1.0:
						_canvas.draw_rect(Rect2(x + 20, hz - bh + 14 + wy * 40, 14, 18), Color("e9c46a", 0.7))
	_canvas.draw_rect(Rect2(0, hz, vp.x, vp.y - hz), Color("1c1a1f") if night else Color("5a4f4a")) # road
	var dash := fmod(_scroll * 1.6, 160.0)
	for i in int(vp.x / 160.0) + 2:
		_canvas.draw_rect(Rect2(i * 160.0 - dash, hz + (vp.y - hz) * 0.5, 80, 8), Color("e9c46a", 0.8))
	if _bg == "car":
		var lamp := fmod(_scroll * 2.4, 700.0)
		for i in int(vp.x / 700.0) + 2:
			var lx := i * 700.0 - lamp
			_canvas.draw_rect(Rect2(lx, hz - 190, 6, 190), Color("0a0808"))
			_canvas.draw_circle(Vector2(lx + 3, hz - 194), 10, Color("ffe9a8") if night else Color("cfc3a0"))
		# dashboard and window frame: we are inside the car
		_canvas.draw_rect(Rect2(0, vp.y * 0.74, vp.x, vp.y * 0.3), Color("0a0808"))
		_canvas.draw_rect(Rect2(0, 0, 46, vp.y), Color("0a0808"))
		_canvas.draw_rect(Rect2(vp.x - 46, 0, 46, vp.y), Color("0a0808"))
		_canvas.draw_rect(Rect2(0, vp.y * 0.74, vp.x, 4), Color("e9c46a", 0.5))
	if night:
		_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.0, 0.02, 0.08, 0.18))
