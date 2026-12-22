class_name HideoutCutaway
extends CanvasLayer
## Basement-style side-on cutaway of the Santoro building (key V while you run a business).
## Street-level front on top, dug-out floors below. Each production line is a room with workers,
## a progress bar and a status icon; empty slots are dark rubble ("dig out" prompt shows the storage upgrade).

const FLOORS := 3
const SLOTS := 4
var RW := 210.0
var RH := 96.0
const ACCENT := {"weed": "5aa05a", "guns": "8a8a96", "cutting": "e8e8e0", "pills": "8aa0e8", "smuggling": "c8935a"}
const ICON := {"weed": "leaf", "guns": "gun", "cutting": "bag", "pills": "pill", "smuggling": "boat"}
var _was_paused := false
var _c: Control
var _t := 0.0


static func open(parent: Node) -> HideoutCutaway:
	var p := HideoutCutaway.new()
	parent.add_child(p)
	return p


func _ready() -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.draw.connect(_draw_all)
	add_child(_c)


func _process(delta: float) -> void:
	_t += delta
	_c.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_V):
		get_tree().paused = _was_paused
		get_viewport().set_input_as_handled()
		queue_free()


func _biz() -> Dictionary:
	return Game.facts.get("biz", {})


func _draw_all() -> void:
	var vs := _c.size
	RW = clampf(vs.x * 0.82 / SLOTS, 150.0, 300.0)
	RH = clampf((vs.y - 190.0) / FLOORS, 80.0, 150.0)
	var f: Font = ThemeDB.fallback_font
	_c.draw_rect(Rect2(Vector2.ZERO, vs), Color("0e0b09"))
	var b := _biz()
	var tier := int(b.get("storage", 0))
	var w := RW * SLOTS
	var ox := (vs.x - w) / 2.0
	var top := 70.0
	# street level: sky strip, restaurant front, sidewalk
	_c.draw_rect(Rect2(0, 0, vs.x, top), Color("23303a").lerp(Color("e9c46a"), 0.0))
	_c.draw_rect(Rect2(0, top - 14, vs.x, 14), Color("a8946a"))
	_c.draw_rect(Rect2(ox, top - 54, w, 40), Color("a8553a"))
	_c.draw_rect(Rect2(ox, top - 54, w, 6), Color("7a3a28"))
	_c.draw_rect(Rect2(ox + 10, top - 40, 120, 26), Color("e9c46a").darkened(0.1))
	_c.draw_string(f, Vector2(ox + 16, top - 21), "NONNA LUCIA'S", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("3b2417"))
	for i in 3:
		_c.draw_rect(Rect2(ox + 150 + i * 70, top - 42, 44, 22), Color("f4c76a") if (i + int(_t * 0.7)) % 3 != 0 else Color("3a2a1a"))
	_c.draw_rect(Rect2(ox + w - 56, top - 44, 22, 30), Color("5a3a22")) # the front door
	_c.draw_string(f, Vector2(ox, 22), "THE HIDEOUT", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f4ead5"))
	_c.draw_string(f, Vector2(ox + w - 250, 22), "%s   Heat %d" % [Business.storage(b).name if b.has("storage") else "No outfit", int(b.get("heat", 0.0))], HORIZONTAL_ALIGNMENT_RIGHT, 250, 14, Color("e76f51"))
	# earth block with floors
	_c.draw_rect(Rect2(ox - 14, top, w + 28, FLOORS * RH + 14), Color("3a2a1f"))
	var lines: Array = Production.lines(b) if b.has("lines") else []
	var unlocked := mini(SLOTS * FLOORS, 2 + tier * 3) # slots you've dug out, grows with storage tier
	var idx := 0
	for fl in FLOORS:
		for sl in SLOTS:
			var r := Rect2(ox + sl * RW + 3, top + 7 + fl * RH + 3, RW - 6, RH - 6)
			if idx >= unlocked:
				_rubble(r, f, idx == unlocked)
			elif idx - 0 < lines.size():
				_room(r, f, lines[idx])
			else:
				_empty(r, f)
			idx += 1
	_c.draw_string(f, Vector2(0, vs.y - 18), "V or Esc to close  -  dig out more rooms by upgrading your storage (B menu)", HORIZONTAL_ALIGNMENT_CENTER, vs.x, 13, Color("c9b79c"))


func _rubble(r: Rect2, f: Font, next: bool) -> void:
	_c.draw_rect(r, Color("2a1f17"))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(r.position.x * 31 + r.position.y)
	for i in 14:
		var p := r.position + Vector2(rng.randf(), rng.randf()) * r.size
		_c.draw_rect(Rect2(p, Vector2(rng.randf_range(6, 16), rng.randf_range(4, 9))), Color("4a382a").lightened(rng.randf() * 0.12))
	if next:
		_c.draw_string(f, r.position + Vector2(0, r.size.y / 2 + 4), "DIG OUT HERE", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color("e9c46a"))


func _empty(r: Rect2, f: Font) -> void:
	_c.draw_rect(r, Color("4a3a2c"))
	_c.draw_rect(Rect2(r.position.x, r.end.y - 8, r.size.x, 8), Color("5a4630"))
	_c.draw_rect(Rect2(r.position + Vector2(r.size.x / 2 - 2, 0), Vector2(4, 12)), Color("2a2a2a")) # bare bulb cord
	_c.draw_circle(r.position + Vector2(r.size.x / 2, 16), 4.0, Color("ffe9a0"))
	_c.draw_string(f, r.position + Vector2(0, r.size.y / 2 + 8), "EMPTY ROOM", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, Color("a8946a"))


func _room(r: Rect2, f: Font, l: Dictionary) -> void:
	var prod: String = l.product
	var acc := Color(ACCENT.get(prod, "c9b79c"))
	var lamp := 0.85 + 0.15 * sin(_t * 9.0 + r.position.x) if int(_t * 3.0 + r.position.y) % 17 != 0 else 0.55
	_c.draw_rect(r, Color("3b2417").lerp(acc, 0.12))
	_c.draw_rect(Rect2(r.position.x, r.end.y - 14, r.size.x, 14), Color("5a4630"))
	_c.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 4), acc) # colour strip: what this room makes
	_c.draw_circle(r.position + Vector2(r.size.x / 2, 12), 5.0, Color(1, 0.91, 0.63, lamp))
	_c.draw_colored_polygon(PackedVector2Array([r.position + Vector2(r.size.x / 2 - 4, 14), r.position + Vector2(r.size.x / 2 + 4, 14), r.position + Vector2(r.size.x / 2 + 40, r.size.y - 14), r.position + Vector2(r.size.x / 2 - 40, r.size.y - 14)]), Color(1, 0.91, 0.63, 0.07 * lamp))
	var pd: Dictionary = Production.PRODUCTS[prod]
	_c.draw_string(f, r.position + Vector2(6, 22), str(pd.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("f4ead5"))
	# machine props: a bench with a bobbing batch
	var by := r.end.y - 14
	_c.draw_rect(Rect2(r.position.x + 20, by - 16, 70, 16), Color("6a4a2a"))
	for k in 3:
		var bob := sin(_t * 3.0 + k * 1.7) * 2.0
		_c.draw_rect(Rect2(r.position.x + 28 + k * 20, by - 26 + bob, 14, 10), acc)
	# workers: coloured walkers, one idles if the room has nobody on it
	var wn: int = (l.workers as Array).size()
	for k in wn:
		var wx := r.position.x + 100 + k * 36 + sin(_t * 1.4 + k * 2.0) * 10.0
		_c.draw_rect(Rect2(wx, by - 22, 8, 14), Color("2a2f3a") if k % 2 == 0 else Color("e9e2cf"))
		_c.draw_rect(Rect2(wx + 1, by - 28, 6, 6), Color("f1c9a5"))
		_c.draw_rect(Rect2(wx, by - 8, 3, 8), Color("1c1410"))
		_c.draw_rect(Rect2(wx + 5, by - 8, 3, 8), Color("1c1410"))
	# progress bar and status icon
	var prog := clampf(float(l.get("progress", 0.0)), 0.0, 1.0)
	_c.draw_rect(Rect2(r.position.x + 6, r.end.y - 10, r.size.x - 12, 6), Color("1c1410"))
	_c.draw_rect(Rect2(r.position.x + 6, r.end.y - 10, (r.size.x - 12) * prog, 6), acc)
	var st := Color("5aa05a") # running
	if wn == 0 or float(l.get("supplies", 1.0)) <= 0.05:
		st = Color("e76f51") # needs workers or supplies
	_c.draw_circle(r.position + Vector2(r.size.x - 12, 16), 6.0, st)
	if st.r > 0.8:
		_c.draw_string(f, r.position + Vector2(r.size.x - 16, 21), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
