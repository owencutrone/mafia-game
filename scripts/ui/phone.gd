class_name Phone
extends CanvasLayer
## The player's phone and the screen's fixed notification spots, so nothing covers anything else:
##   NEWS  top centre   (Hud toast, queued)
##   CALL  top right    (ringer with the caller's face; Accept or Decline)
##   TEXT  bottom right (phone-shaped pop-up; reply by picking an option)
## Story code only calls Game.send_text(...) / Game.send_call(...) / Game.news.emit(...).
## Texts and calls queue, one at a time per spot. Declined calls ring again later.

signal call_accepted(id: String)

const REDIAL := 25.0 # seconds before a declined call rings again

var allow_calls := true
var blocked: Callable = func(): return false # true while a menu/dialogue is open: calls wait
var ringing := false
var texting := false
var _call: PanelContainer
var _face: Portrait
var _who: Label
var _text: PanelContainer
var _col: VBoxContainer
var _redial_at := 0.0
var _ring_tw: Tween
var _ring_snd: Tween
var _text_gen := 0


func _ready() -> void:
	layer = 11
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.name = "Root"
	add_child(root)
	_build_call(root)
	_build_text(root)
	get_viewport().size_changed.connect(_place)
	Game.text_received.connect(_next_text)
	_next_text()


func _build_call(root: Control) -> void:
	_call = Retro.panel()
	_call.visible = false
	root.add_child(_call)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_call.add_child(row)
	_face = Portrait.new()
	_face.round_frame = true
	_face.custom_minimum_size = Vector2(96, 96)
	_face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_face)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(260, 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	var tag := Retro.label("INCOMING CALL", 13, Retro.DIM)
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(tag)
	_who = Retro.label("", 22, Retro.EDGE, true)
	_who.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(_who)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	col.add_child(btns)
	var acc := Retro.button("Accept", 120)
	acc.pressed.connect(accept_call)
	btns.add_child(acc)
	var dec := Retro.button("Decline", 120)
	dec.pressed.connect(decline_call)
	btns.add_child(dec)


func _build_text(root: Control) -> void:
	_text = PanelContainer.new()
	var sb := Retro.box(Color(0.1, 0.07, 0.05, 0.97), Retro.EDGE, 18, 12)
	_text.add_theme_stylebox_override("panel", sb)
	_text.visible = false
	root.add_child(_text)
	_col = VBoxContainer.new()
	_col.custom_minimum_size = Vector2(320, 0)
	_col.add_theme_constant_override("separation", 6)
	_text.add_child(_col)


func _place() -> void:
	var vp := get_viewport().get_visible_rect().size
	_call.position = Vector2(vp.x - _call.size.x - 24, 70)
	_text.position = Vector2(vp.x - _text.size.x - 24, vp.y - _text.size.y - 48)


func _process(_d: float) -> void:
	if not allow_calls or ringing or Game.pending_call.is_empty() or blocked.call():
		return
	if Time.get_ticks_msec() / 1000.0 >= _redial_at:
		_ring()


# ---------- calls ----------
func _ring() -> void:
	var id: String = Game.pending_call.id
	_face.person = id
	_who.text = Game.PEOPLE[id].name
	ringing = true
	_call.visible = true
	_call.size = Vector2.ZERO
	await get_tree().process_frame
	_place()
	Audio.popup()
	_ring_loop()
	if _ring_tw:
		_ring_tw.kill()
	_ring_tw = create_tween().set_loops()
	_ring_tw.tween_property(_call, "rotation", 0.03, 0.06)
	_ring_tw.tween_property(_call, "rotation", -0.03, 0.12)
	_ring_tw.tween_property(_call, "rotation", 0.0, 0.06)
	_ring_tw.tween_interval(0.9)


## Ring tone every 3.2 s while the call is up (stops with _stop_ring).
func _ring_loop() -> void:
	if _ring_snd:
		_ring_snd.kill()
	_ring_snd = create_tween().set_loops()
	_ring_snd.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_ring_snd.tween_callback(Audio.phone_ring)
	_ring_snd.tween_interval(3.2)


func _stop_ring() -> void:
	if _ring_snd:
		_ring_snd.kill()
	ringing = false
	_call.visible = false
	_call.rotation = 0.0
	if _ring_tw:
		_ring_tw.kill()
	_next_text.call_deferred()


func accept_call() -> void:
	var id: String = Game.pending_call.get("id", "")
	_stop_ring()
	if id != "":
		call_accepted.emit(id)


## Declining never locks the mission: the call stays queued and rings again after REDIAL seconds.
func decline_call() -> void:
	_stop_ring()
	Game.ignore_call()
	_redial_at = Time.get_ticks_msec() / 1000.0 + REDIAL


# ---------- texts ----------
func _next_text() -> void:
	if texting or ringing or Game.pending_texts.is_empty():
		return # a text never pops up over a ringing call; it waits for the call to end
	var m: Dictionary = Game.pending_texts.pop_front()
	texting = true
	_text_gen += 1
	var gen := _text_gen
	for c in _col.get_children():
		c.queue_free()
	var head := Retro.label("TEXT  ·  %s" % Game.person_name(m.id), 14, Retro.DIM)
	head.autowrap_mode = TextServer.AUTOWRAP_OFF
	_col.add_child(head)
	_col.add_child(_bubble(m.text, false))
	var opts: Array = m.get("options", [])
	if opts.is_empty():
		_dismiss_button(gen)
		_show_text()
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_col.add_child(box)
	for o in opts:
		var b := Retro.button(o.label, 300)
		b.pressed.connect(func(): _pick(m.id, o, box, gen))
		box.add_child(b)
	var later := Retro.button("Not now", 300)
	later.pressed.connect(func():
		box.queue_free()
		_finish_text(gen))
	box.add_child(later)
	_show_text() # a text stays until the player answers or dismisses it


func _bubble(t: String, mine: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Retro.box(Color("8a4a30") if mine else Color("3a2a1e"), Color(0, 0, 0, 0), 12, 8))
	var l := Retro.label(t, 16)
	l.custom_minimum_size = Vector2(290, 0)
	if mine:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.add_child(l)
	return p


func _pick(id: String, o: Dictionary, box: Node, gen: int) -> void:
	box.queue_free()
	_col.add_child(_bubble(o.label, true))
	Game.text_replied.emit(id, o.get("key", ""))
	if o.get("reply", "") != "":
		_col.add_child(_bubble(o.reply, false))
	_dismiss_button(gen)
	_show_text()


func _show_text() -> void:
	_text.visible = true
	_text.size = Vector2.ZERO
	Audio.popup()
	await get_tree().process_frame
	_text.size = _text.get_combined_minimum_size()
	_place()


func _dismiss_button(gen: int) -> void:
	var ok := Retro.button("OK", 120)
	ok.pressed.connect(func(): _finish_text(gen))
	_col.add_child(ok)


func _finish_text(gen: int) -> void:
	if gen != _text_gen:
		return
	_text.visible = false
	texting = false
	_next_text()
