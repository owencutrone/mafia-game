class_name HideoutBuilder
extends Control
## Side-on cutaway of the hideout (Basement-style). Presents Production lines as rooms; rules in
## scripts/world/hideout.gd. Click rubble to dig, pick a room in the tray then click an empty slot.
## Workers walk between rooms by the stair shaft on the right. signal message(text) reports results.

signal message(text: String)

const SW := 150.0   # slot width
const SH := 80.0    # slot height
const GROUND := 64.0
const STAIR := 44.0
const ACCENT := {"weed": "5aa05a", "guns": "9aa0aa", "cutting": "e8e8e0", "pills": "8ab0f0", "smuggling": "c8955a", "bunk": "b07a9a", "gym": "d65a3a"}
const ROLE_SUIT := {"muscle": "2a2a30", "chemist": "e8e8e0", "driver": "7a5a3a", "default": "5a4a6a"}

var b: Dictionary
var pick := ""
var hover := Vector2i(-1, -1)
var _walkers: Array = []   # {id, pos, path, wait, home}
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _tray: HFlowContainer
var _crew: Dictionary = {}


func _init(biz: Dictionary) -> void:
	b = biz
	_rng.seed = 11
	Hideout.sync(b)
	custom_minimum_size = Vector2(SW * Hideout.SLOTS + STAIR, GROUND + SH * Hideout.FLOORS + 4)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_make_walkers()


func tray_buttons(row: HFlowContainer, rebuild: Callable) -> void:
	for t in Hideout.tray():
		var k: String = t.kind
		var btn := Retro.button("%s $%s" % [t.name, Retro.fmt(int(t.price))], 0)
		btn.tooltip_text = t.tip
		btn.pressed.connect(func():
			pick = "" if pick == k else k
			rebuild.call())
		row.add_child(btn)


func _slot_rect(f: int, s: int) -> Rect2:
	return Rect2(s * SW, GROUND + f * SH, SW, SH)


func _stair_x() -> float:
	return SW * Hideout.SLOTS + STAIR * 0.5


func _floor_y(f: int) -> float:  # feet line of floor f (-1 = street)
	return GROUND - 4.0 if f < 0 else GROUND + f * SH + SH - 8.0


func _make_walkers() -> void:
	_walkers.clear()
	var by := Hideout.crew_by_slot(b)
	for k in by:
		for id in by[k]:
			var fs: PackedStringArray = k.split(":")
			var r := _slot_rect(int(fs[0]), int(fs[1]))
			_walkers.append({"id": id, "pos": Vector2(r.position.x + 30 + _rng.randf() * 90, _floor_y(int(fs[0]))), "floor": int(fs[0]), "path": [], "wait": _rng.randf() * 3.0, "home": k})


func _process(dt: float) -> void:
	_t += dt
	for w in _walkers:
		if not w.path.is_empty():
			var tgt: Vector2 = w.path[0]
			w.pos = w.pos.move_toward(tgt, 46.0 * dt)
			if w.pos.distance_to(tgt) < 0.5:
				w.path.pop_front()
		else:
			w.wait -= dt
			if w.wait <= 0.0:
				_wander(w)
	queue_redraw()


func _wander(w: Dictionary) -> void:
	w.wait = 2.0 + _rng.randf() * 5.0
	var rooms: Array = Hideout.st(b).rooms.keys()
	var dest: String = w.home if _rng.randf() < 0.55 or rooms.is_empty() else rooms[_rng.randi() % rooms.size()]
	var fs: PackedStringArray = dest.split(":")
	var f := int(fs[0])
	var tx := _slot_rect(f, int(fs[1])).position.x + 24.0 + _rng.randf() * (SW - 48.0)
	var cur: int = w.floor
	if cur != f:
		w.path.append(Vector2(_stair_x(), _floor_y(cur)))
		w.path.append(Vector2(_stair_x(), _floor_y(f)))
	w.path.append(Vector2(tx, _floor_y(f)))
	w.floor = f


func _slot_at(p: Vector2) -> Vector2i:
	for f in Hideout.FLOORS:
		for s in Hideout.SLOTS:
			if _slot_rect(f, s).has_point(p):
				return Vector2i(f, s)
	return Vector2i(-1, -1)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		hover = _slot_at(e.position)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var c := _slot_at(e.position)
		if c.x < 0:
			return
		if not Hideout.is_dug(b, c.x, c.y):
			message.emit(Hideout.dig(b, Game, c.x, c.y))
		elif pick != "" and Hideout.room_at(b, c.x, c.y).is_empty():
			message.emit(Hideout.place(b, Game, c.x, c.y, pick))
			pick = ""
		else:
			return
		Hideout.sync(b)
		_make_walkers()


func _draw() -> void:
	var w := SW * Hideout.SLOTS + STAIR
	_crew = Hideout.crew_by_slot(b)
	# sky and storefront
	draw_rect(Rect2(0, 0, w, GROUND), Color("2a2438"))
	draw_rect(Rect2(20, 14, 150, GROUND - 14), Color("7a3a2e"))
	draw_rect(Rect2(30, 24, 40, 24), Color("f0d890", 0.8))
	draw_string(ThemeDB.fallback_font, Vector2(78, 40), ("PRICE'S" if Game.is_perro() else "SANTORO'S"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Retro.CREAM)
	# street-side tally: staff on lines and boxes in the stash, with a crate stack out front
	var staff_n := 0
	for k in _crew:
		staff_n += (_crew[k] as Array).size()
	var st := Business.storage(b)
	var stock := Business.stock(b)
	draw_string(ThemeDB.fallback_font, Vector2(w - 330, 22), "STAFF %d    STASH %d / %d boxes" % [staff_n, stock, int(st.cap)], HORIZONTAL_ALIGNMENT_RIGHT, 320, 15, Retro.EDGE)
	var cap_f := clampf(float(stock) / maxf(1.0, float(st.cap)), 0.0, 1.0)
	draw_rect(Rect2(w - 330, 30, 320, 8), Color("14100d"))
	draw_rect(Rect2(w - 330, 30, 320 * cap_f, 8), Retro.HOT if cap_f > 0.9 else Retro.GREEN)
	for i in mini(8, ceili(stock / 6.0)):
		_crate(Vector2(w - 60 - (i % 4) * 22, GROUND - 8 - (i / 4) * 14), Color("a8705a"))
	draw_rect(Rect2(0, GROUND - 6, w, 6), Color("3a342c"))
	for f in Hideout.FLOORS:
		for s in Hideout.SLOTS:
			_draw_slot(f, s)
	# stair shaft
	var sx := SW * Hideout.SLOTS
	draw_rect(Rect2(sx, GROUND, STAIR, SH * Hideout.FLOORS), Color("1c1814"))
	for i in 7:
		draw_line(Vector2(sx + 8, GROUND + 10 + i * 36), Vector2(sx + STAIR - 8, GROUND + 10 + i * 36), Color("4a4034"), 2)
	# workers
	for wk in _walkers:
		_draw_worker(wk)
	# hover caption
	if hover.x >= 0 and Hideout.is_dug(b, hover.x, hover.y):
		var r := Hideout.room_at(b, hover.x, hover.y)
		if not r.is_empty():
			var nm: String = Production.PRODUCTS[r.kind].name if Production.PRODUCTS.has(r.kind) else Hideout.UTILITY[r.kind].name
			draw_string(ThemeDB.fallback_font, _slot_rect(hover.x, hover.y).position + Vector2(8, 14), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Retro.CREAM)


func _draw_slot(f: int, s: int) -> void:
	var r := _slot_rect(f, s)
	var inner := r.grow(-2)
	if not Hideout.is_dug(b, f, s):
		draw_rect(inner, Color("2a221c"))
		for i in 9:
			var px := r.position.x + 10 + fmod(i * 47.0 + f * 13.0, SW - 24)
			var py := r.position.y + 10 + fmod(i * 29.0 + s * 17.0, SH - 22)
			draw_rect(Rect2(px, py, 8, 5), Color("3a2e24"))
		if Hideout.can_dig(b, f, s):
			var hot := hover == Vector2i(f, s)
			draw_string(ThemeDB.fallback_font, r.position + Vector2(12, SH * 0.5 + 5), "Dig out  $%s" % Retro.fmt(int(Hideout.dig_cost(f))), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Retro.EDGE if hot else Retro.DIM)
		return
	var room := Hideout.room_at(b, f, s)
	var accent := Color(ACCENT.get(room.get("kind", ""), "6a6258"))
	draw_rect(inner, Color("3a3028"))
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, 6)), accent.darkened(0.2) if not room.is_empty() else Color("4a4034"))
	draw_rect(Rect2(inner.position.x, inner.end.y - 8, inner.size.x, 8), Color("241e18"))
	if room.is_empty():
		var hot := hover == Vector2i(f, s) and pick != ""
		draw_rect(inner.grow(-6), Color(Retro.EDGE, 0.25 if hot else 0.07))
		draw_string(ThemeDB.fallback_font, r.position + Vector2(14, SH * 0.5 + 5), "Pick a room below" if pick == "" else "Build here", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Retro.DIM)
		return
	# lamp pool
	draw_circle(r.position + Vector2(SW * 0.5, 14), 34.0, Color("ffd890", 0.10))
	draw_rect(Rect2(r.position.x + SW * 0.5 - 2, r.position.y + 6, 4, 8), Color("f0d890"))
	_draw_props(room.kind, r, accent)
	if Production.PRODUCTS.has(room.kind):
		var gd: String = Production.PRODUCTS[room.kind].good
		var n := Business.stock_of(b, gd)
		for i in mini(8, ceili(n / 3.0)): # crates of finished stock, stacked at the right
			_crate(r.position + Vector2(SW - 24 - (i % 3) * 18, SH - 12 - (i / 3) * 14), accent.darkened(0.25))
		var who: Array = _crew.get("%d:%d" % [f, s], [])
		var nm := "no staff" if who.is_empty() else "%d staff" % who.size()
		draw_string(ThemeDB.fallback_font, r.position + Vector2(8, 18), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("e76f51") if who.is_empty() else Retro.CREAM)
	# status icon top right
	var stt := Hideout.status(b, f, s)
	var ic := Vector2(r.end.x - 14, r.position.y + 16)
	match stt:
		"ok": draw_circle(ic, 5, Color("5ab05a"))
		"idle": draw_circle(ic, 5, Color("d6a02f"))
		"ready": draw_circle(ic, 5, Color("5ab0e8"))
	if stt == "ok":  # activity pulse
		draw_circle(ic, 5 + 2.0 * absf(sin(_t * 3.0)), Color("5ab05a", 0.3))


func _crate(p: Vector2, c: Color) -> void:
	draw_rect(Rect2(p.x, p.y - 12, 16, 12), c)
	draw_rect(Rect2(p.x, p.y - 12, 16, 12), Color("14100d"), false, 1.0)
	draw_line(p + Vector2(0, -6), p + Vector2(16, -6), Color("14100d", 0.6), 1.0)


func _draw_props(kind: String, r: Rect2, accent: Color) -> void:
	var base := r.position + Vector2(0, SH - 12)
	match kind:
		"weed":
			for i in 5:
				var h := 10.0 + 4.0 * sin(_t * 1.5 + i)
				draw_rect(Rect2(base.x + 14 + i * 24, base.y - 14, 14, 14), Color("6a4a2e"))
				draw_rect(Rect2(base.x + 18 + i * 24, base.y - 14 - h, 6, h), accent)
		"guns":
			draw_rect(Rect2(base.x + 12, base.y - 22, 70, 22), Color("5a5a64"))
			draw_rect(Rect2(base.x + 90, base.y - 34, 40, 34), Color("4a3a2a"))
		"cutting":
			draw_rect(Rect2(base.x + 14, base.y - 20, 60, 20), Color("b0a898"))
			draw_rect(Rect2(base.x + 90, base.y - 12, 30, 12), accent)
		"pills":
			draw_rect(Rect2(base.x + 14, base.y - 30, 34, 30), Color("5a6a7a"))
			draw_rect(Rect2(base.x + 14, base.y - 36 + 4.0 * absf(sin(_t * 4.0)), 34, 6), Color("8a9aaa"))
			draw_rect(Rect2(base.x + 70, base.y - 14, 50, 14), Color("e0e0d8"))
		"smuggling":
			for i in 4:
				draw_rect(Rect2(base.x + 14 + (i % 2) * 34, base.y - 20 - (i / 2) * 20, 30, 20), accent.darkened(0.2 * (i / 2)))
		"bunk":
			for i in 2:
				draw_rect(Rect2(base.x + 14, base.y - 24 - i * 22, 90, 8), accent.darkened(0.3))
				draw_rect(Rect2(base.x + 14, base.y - 30 - i * 22, 24, 6), Color("e0d8c8"))
		"gym":
			draw_rect(Rect2(base.x + 20, base.y - 30, 6, 30), Color("6a6a70"))
			draw_rect(Rect2(base.x + 8, base.y - 32, 30, 5), accent)
			draw_rect(Rect2(base.x + 80, base.y - 14, 50, 14), Color("4a4a50"))


func _draw_worker(w: Dictionary) -> void:
	var suit := Color(ROLE_SUIT.default)
	var skin := Color("e4b890")
	var hc := Hiring.get_c(w.id)
	if not hc.is_empty():
		suit = Color(hc.suit)
		skin = Color(hc.skin)
	elif Looks.CAST.has(w.id) or Game.PEOPLE.has(w.id):
		var look := PixelPerson.look_for(w.id)
		suit = look.get("suit", suit)
		skin = look.get("skin", skin)
	var p: Vector2 = w.pos
	var bob := 1.0 if (not w.path.is_empty() and fmod(_t * 8.0, 2.0) < 1.0) else 0.0
	draw_rect(Rect2(p.x - 4, p.y - 14 - bob, 8, 9), suit)
	draw_rect(Rect2(p.x - 3, p.y - 21 - bob, 6, 7), skin)
	draw_rect(Rect2(p.x - 3, p.y - 22 - bob, 6, 3), suit.darkened(0.5))
	draw_rect(Rect2(p.x - 4, p.y - 5, 3, 5), Color("14100d"))
	draw_rect(Rect2(p.x + 1, p.y - 5, 3, 5), Color("14100d"))
