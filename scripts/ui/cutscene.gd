class_name Cutscene
extends CanvasLayer
## Lightweight data-driven cutscenes. A scene is an Array of shot Dictionaries (see content/cutscenes.json):
##   {"bg": "car"|"city"|"black", "cast": ["tony", "cab"]}   set the backdrop / who is on screen (max 2)
##   {"say": "tony", "text": "..."}                           one spoken line ("" = narrator, "you" = the player)
##   {"ask": [{"text", "rel": {id: n}, "money": n, "fact": "x", "remember": "...", "reply": [{say, text}]}]}
##   {"place": "lucia", "tod": "night", "caption": "Nonna Lucia's kitchen, Little Harbor", "stage": ["you","lucia","gino"]}
##        staged scene: painted room (see CutStage), full-body sprites that walk in, camera push, letterbox. "who" on a line names who is
##        speaking when "say" is empty (relatives without a Person entry); "tod" is day|dusk|night.
##   {"title": "BIG", "sub": "small"}  {"fade": "out"|"in"}  {"time": hours}  {"sfx": "name"}
## Placeholders in text: {to} (destination), {fare}, plus anything in the `vars` passed to play().
## Usage: var res: Dictionary = await Cutscene.play(self, shots, {"to": "Pier 9"})
## Result: {"skipped": bool, "hours": float (sum of "time" shots, even when skipped), "picks": [indexes]}.
## Always skippable: Esc or Tab skips the rest (choices left unpicked change nothing). Space / Enter / E / click advance.

signal _go
const BAR := 70.0
const OUTDOORS := ["street", "harbor", "terrace_street", "rec_steps", "county_gate", "fifty_yard", "bus_stop", "rooftop", "walkup_fire", "edie_shell", "stadium_field", "garage_roof", "glades"] # no door to open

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
var _text := Retro.label("", 25, Retro.TEXT)
var _choices := VBoxContainer.new()
var _hint := Retro.label("Space: next  ·  Esc: skip", 17, Retro.TEXT)
var _title_box := VBoxContainer.new()
var _babble := Babble.new()
var _typing := false
var _asking := false
var _portraits := {}
# staged scenes (a "place" shot): sprites standing in a painted room
var _place := ""
var _tod := ""
var _t := 0.0
var _actors := {} # id -> {x, tx, y, phase, walking, face, look, dim}
var _who := ""
var _zoom := 1.0
var _zoom_goal := 1.0
var _cam_x := 0.0
var _looks := {}
var _step_t := 0.0
var _caption := Retro.label("", 26, Retro.EDGE, true)
var _caption_sub := Retro.label("", 16, Retro.DIM)


static func play(parent: Node, shots: Array, vars := {}) -> Dictionary:
	var c := Cutscene.new()
	c._shots = shots
	c._vars = vars
	parent.add_child(c)
	var res: Dictionary = await c._run()
	Audio.scene_end()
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
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	_ribbon.add_child(_name)
	_canvas.add_child(_ribbon)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_hint)
	var cap := VBoxContainer.new()
	cap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	cap.custom_minimum_size.y = BAR
	cap.alignment = BoxContainer.ALIGNMENT_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l: Label in [_caption, _caption_sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.add_child(l)
	cap.modulate.a = 0.0
	cap.name = "Caption"
	_canvas.add_child(cap)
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
	_hint.position = Vector2(vp.x - 310, vp.y - 56)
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
	_t += delta
	if _place != "":
		_update_stage(delta)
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
	if s.has("place"):
		await _enter_place(s)
	if s.has("looks"): # {"suit1": ["f4f4f4", "e0b48c"]}: suit and skin for people with no cast row
		_looks.merge(s.looks, true)
	if s.has("stage"):
		_set_stage(s.stage)
	if s.has("bg"):
		_bg = str(s.bg)
		_speed = 260.0 if _bg == "car" else (30.0 if _bg == "city" else 0.0)
	if s.has("cast") and _place == "":
		_set_cast(s.cast)
	if s.has("sfx"):
		var sfx := str(s.sfx)
		if Audio.has_method(sfx):
			Audio.call(sfx)
	if s.has("fade"):
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 1.0 if s.fade == "out" else 0.0, 0.6)
		await tw.finished
	if s.has("hud"): # Santo Perro: "hide" for a no-HUD moment, "show" to bring it back (it also returns when the scene ends)
		if s.hud == "hide":
			Hud.hide_all(get_tree(), "scene")
		else:
			Hud.show_all(get_tree(), "scene")
	if s.has("page"): # Kee's page: lines of text, "" = a blank line to write on
		await PerroCards.page(self, s.page)
	if s.has("title"):
		await _show_title(_fmt(str(s.title)), _fmt(str(s.get("sub", ""))))
	if s.has("say"):
		_who = str(s.get("who", s.say))
		await _say(str(s.say), _fmt(str(s.text)), str(s.get("name", "")))
	if s.has("ask"):
		await _ask(s.ask)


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
		return "ROCCO" if _place != "" else "You"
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
	Retro.set_plate_text(_name, label if label != "" else _speaker_name(who))
	_text.text = PerroCards.redacted(text) if text.contains("[[") else text # the Bookkeeper's voice: [[words]] become black bars
	_text.modulate = Retro.DIM if (who == "" and label == "") else Color.WHITE
	for p: String in _portraits:
		_portraits[p].modulate = Color.WHITE if (p == who or who == "" or who == "you") else Color(0.5, 0.5, 0.55)
	if who != "":
		Game.meet(who)
	Game.mention(text)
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
		_who = str(line.get("who", line.get("say", "")))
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
		Game.meet(id, 1) # on screen: you at least know who they are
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
	if _place != "":
		_draw_stage(vp)
		return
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


# ---------- staged scenes ----------
func _enter_place(s: Dictionary) -> void:
	if _place != "": # a cut to a new location: dip through black
		var dip := create_tween()
		dip.tween_property(_fade, "color:a", 1.0, 0.35)
		await dip.finished
		_slab.visible = false
		_ribbon.visible = false
	_place = str(s.place)
	_tod = str(s.get("tod", ""))
	if Game.is_perro():
		Audio.scene_place(_place, str(s.get("mood", "")))
	if Game.is_perro() and "edie" in s.get("stage", []): # her piano, once in a while
		Audio.edie_motif()
	_bg = "stage"
	_speed = 0.0
	_zoom = 1.18
	_zoom_goal = 1.0
	_cam_x = 0.0
	_actors.clear()
	_who = ""
	if not _place in OUTDOORS:
		Audio.door_open()
	var cap: Control = _canvas.get_node("Caption")
	if s.get("caption", "") != "":
		var parts := _fmt(str(s.caption)).split("\n", false, 1)
		_caption.text = parts[0]
		_caption_sub.text = parts[1] if parts.size() > 1 else ""
		cap.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(cap, "modulate:a", 1.0, 0.8)
		tw.tween_interval(5.5)
		tw.tween_property(cap, "modulate:a", 0.0, 1.2) # fades itself; never gates the text
	var fin := create_tween()
	fin.tween_property(_fade, "color:a", 0.0, 0.8)


func _slots(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(0.62 if n == 1 else 0.14 + 0.72 * float(i) / float(n - 1))
	return out


func _set_stage(ids: Array) -> void:
	var vp := get_viewport().get_visible_rect().size
	var slots := _slots(ids.size())
	var keep := {}
	for i in ids.size():
		var id: String = str(ids[i])
		keep[id] = true
		var tx: float = slots[i] * vp.x
		if _actors.has(id):
			_actors[id].tx = tx
			continue
		var look: Dictionary
		if id == "you":
			look = PixelPerson.look_for("player")
		elif Looks.CAST.has(id) or Game.PEOPLE.has(id):
			look = PixelPerson.look_for(id)
		elif _looks.has(id):
			look = PixelPerson.look_extra(Color(str(_looks[id][0])), Color(str(_looks[id][1])))
		else:
			look = PixelPerson.look_extra(Color.from_hsv(fmod(id.hash() * 0.001, 1.0), 0.5, 0.6), Color("d9a273"))
		var from_left: bool = tx < vp.x * 0.5
		_actors[id] = {"x": -90.0 if from_left else vp.x + 90.0, "tx": tx, "row": i % 2, "phase": randf() * 6.0, "walking": true,
			"face": 3 if from_left else 2, "look": look, "dim": _dim(look), "delay": 1.4 + 0.25 * i} # the room is empty for the first beat: an establishing shot, no timer on the text
	for id: String in _actors.keys():
		if not keep.has(id):
			_actors[id].tx = -120.0 if _actors[id].x < vp.x * 0.5 else vp.x + 120.0
			_actors[id].leaving = true


func _dim(look: Dictionary) -> Dictionary:
	var d := look.duplicate()
	for k: String in ["suit", "skin", "hair", "tie", "hatc", "facec"]:
		if d.has(k) and d[k] is Color:
			d[k] = (d[k] as Color).lerp(Color(0.05, 0.04, 0.08), 0.42)
	return d


func _update_stage(delta: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	var spd := 250.0 * vp.y / 720.0
	var any_walk := false
	for id: String in _actors.keys():
		var a: Dictionary = _actors[id]
		if a.get("delay", 0.0) > 0.0:
			a.delay -= delta
			continue
		var dx: float = a.tx - a.x
		if absf(dx) > 2.0:
			a.x += signf(dx) * minf(absf(dx), spd * delta)
			a.walking = true
			a.phase += delta * 11.0
			a.face = 3 if dx > 0.0 else 2
			any_walk = true
		else:
			a.walking = false
			if a.get("leaving", false):
				_actors.erase(id)
				continue
			var sx: float = _actors[_who].x if _actors.has(_who) and _who != id else vp.x * 0.5
			a.face = 3 if sx > a.x + 8.0 else (2 if sx < a.x - 8.0 else 0)
	_step_t -= delta
	if any_walk and _step_t <= 0.0:
		Audio.step()
		_step_t = 0.32
	if _zoom > _zoom_goal:
		_zoom = maxf(_zoom_goal, _zoom - delta * (0.1 if _zoom_goal == 1.0 else 0.006))
		if _zoom <= 1.0 and _zoom_goal == 1.0:
			_zoom_goal = 0.96 # then a slow push-in for the rest of the scene
	var want := 0.0
	if _actors.has(_who):
		want = (_actors[_who].x - vp.x * 0.5) * 0.14
	_cam_x = lerpf(_cam_x, want, minf(1.0, delta * 1.5))


func _draw_stage(vp: Vector2) -> void:
	var z := _zoom if _zoom >= 1.0 else 1.0 + (1.0 - _zoom) # push-in as _zoom falls below 1
	var lim := vp.x * (z - 1.0) / (2.0 * z) # never pan past the painted edge (the city showed through)
	var off := vp * 0.5 * (1.0 - z) - Vector2(clampf(_cam_x, -lim, lim) * z, 0)
	_canvas.draw_set_transform(off, 0.0, Vector2(z, z))
	CutStage.backdrop(_canvas, _place, vp, _t, _tod)
	var u := vp.y / 720.0
	var feet_y := vp.y * 0.655
	var order: Array = _actors.keys()
	order.sort_custom(func(a, b): return _row_y(_actors[a], feet_y, u) < _row_y(_actors[b], feet_y, u))
	for id: String in order:
		var a: Dictionary = _actors[id]
		var speaking: bool = id == _who and _who != ""
		var fy := _row_y(a, feet_y, u)
		var bob := 0.0
		if speaking and (_typing or a.walking):
			bob = -absf(sin(_t * 10.0)) * 5.0 * u
		if speaking:
			_canvas.draw_set_transform(off + Vector2(a.x, fy) * z, 0.0, Vector2(z, z) * 1.0)
			var r := 84.0 * u
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(-r, 0), Vector2(0, -r * 0.2), Vector2(r, 0), Vector2(0, r * 0.2)]), Color(1.0, 0.9, 0.5, 0.2))
		var sc := 3.0 * u * z
		_canvas.draw_set_transform(off + Vector2(a.x, fy + bob) * z, 0.0, Vector2(sc, sc))
		var look: Dictionary = a.look if (speaking or _who == "") else a.dim
		PixelPerson.draw(_canvas, Vector2(0, -PixelPerson.FEET), look, a.face, a.phase, a.walking)
		if speaking:
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(-5, -92), Vector2(5, -92), Vector2(0, -84)]), Color("e9c46a"))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	CutStage.vignette(_canvas, vp)


func _row_y(a: Dictionary, base: float, u: float) -> float:
	return base + float(a.get("row", 0)) * 22.0 * u


func _exit_tree() -> void:
	if is_inside_tree():
		Hud.show_all(get_tree(), "scene")
