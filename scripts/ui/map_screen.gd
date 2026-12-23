class_name MapScreen
extends CanvasLayer
## Business city map (key M): a stylised map of the whole city. Your properties glow gold, clubs for sale are
## green, rival-held ones red, every other place you know is a small dot. Click a pin for a card with the trip
## time, then "Drive there": a car animates along the route, the clock moves on, a street event may happen,
## and you arrive at the door. With two clubs you can also "Send manager" instead of going (MapTravel).

signal arrived(pid: String, hours: float, news: String, ref: Array)

const TRIP_SECONDS := 1.8

var city: City
var _c: Control
var _card: PanelContainer
var _pins: Array = []
var _sel := -1
var _hover := -1
var _scale := 5.0
var _origin := Vector2.ZERO
var _was_paused := false
var _trip: Dictionary = {} # {route: PackedVector2Array(map px), t, pid, hours, news}
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _msg := ""


static func open(parent: Node, c: City) -> MapScreen:
	var m := MapScreen.new()
	m.city = c
	parent.add_child(m)
	return m


func _ready() -> void:
	layer = 24
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	_rng.randomize()
	_pins = MapTravel.pins(Game, city)
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_STOP
	_c.draw.connect(_draw_all)
	_c.gui_input.connect(_on_input)
	add_child(_c)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", Retro.box(Retro.BG, Retro.EDGE, 10, 12))
	_card.visible = false
	add_child(_card)


func _close() -> void:
	get_tree().paused = _was_paused
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M):
		get_viewport().set_input_as_handled()
		if _trip.is_empty():
			_close()


func _layout() -> void:
	var vs := _c.size
	_scale = maxf(2.0, minf((vs.x - 40.0) / City.W, (vs.y - 120.0) / City.H))
	_origin = Vector2((vs.x - City.W * _scale) / 2.0, 56.0)


func _mp(tile: Vector2) -> Vector2:
	return _origin + tile * _scale


func _pin_pos(p: Dictionary) -> Vector2:
	return _mp(Vector2(p.tile) + Vector2(0.5, 0.5) + p.off)


func _pin_at(pos: Vector2) -> int:
	var best := -1
	var bd := 14.0
	for i in _pins.size():
		var d: float = pos.distance_to(_pin_pos(_pins[i]))
		var reach := bd if _pins[i].kind == "place" else 16.0
		if d < reach and (best < 0 or d < bd):
			best = i
			bd = d
	return best


func _on_input(e: InputEvent) -> void:
	if not _trip.is_empty():
		return
	if e is InputEventMouseMotion:
		var h := _pin_at(e.position)
		if h != _hover:
			_hover = h
			_c.queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i := _pin_at(e.position)
		if i >= 0:
			_select(i)
		else:
			_sel = -1
			_card.visible = false
			_c.queue_redraw()


func _here() -> Vector2i:
	return Game.player_tile


func _select(i: int) -> void:
	_sel = i
	_msg = ""
	_build_card()
	_c.queue_redraw()


func _build_card() -> void:
	for ch in _card.get_children():
		ch.queue_free()
	var p: Dictionary = _pins[_sel]
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.custom_minimum_size = Vector2(330, 0)
	_card.add_child(col)
	col.add_child(Retro.label(p.name, 22, Retro.EDGE, true))
	var tag: String = {"home": "Your place", "owned": "You own this" if p.ref.is_empty() else "You own this (%s)" % p.ref[0], "buy": "For sale: $%s" % Retro.fmt(int(p.price)), "rival": "Rival-held. Buy-out: $%s" % Retro.fmt(int(p.price)), "place": "Known place"}[p.kind]
	col.add_child(Retro.label(tag, 15, Retro.GREEN if p.kind == "buy" else Retro.DIM))
	var est: Dictionary = MapTravel.estimate(city, _here(), p.id)
	if not est.ok:
		col.add_child(Retro.label("No road leads there from here.", 15, Retro.HOT))
	elif est.tiles == 0:
		col.add_child(Retro.label("You are already here.", 15, Retro.DIM))
	else:
		col.add_child(Retro.label("About %d min by car." % maxi(1, roundi(float(est.hours) * 60.0)), 15, Retro.TEXT))
	var go := Retro.button("Drive there", 310)
	go.disabled = not est.ok
	go.pressed.connect(_start_trip.bind(_sel))
	col.add_child(go)
	if MapTravel.can_buy(Game, p):
		var bb := Retro.button("Buy for $%s" % Retro.fmt(int(p.price)), 310)
		bb.disabled = Game.money < int(p.price)
		bb.pressed.connect(func():
			_msg = MapTravel.buy(Game, p, _rng)
			_refresh_pins()
			_build_card())
		col.add_child(bb)
	elif (p.kind == "buy" or p.kind == "rival") and not p.ref.is_empty():
		col.add_child(Retro.label("Not on offer to you yet.", 13, Retro.DIM))
	if p.kind == "owned" and not p.ref.is_empty():
		if MapTravel.dispatch_unlocked(Game):
			var d := Retro.button("Send manager ($%d, %s h)" % [MapTravel.fee(Game), str(MapTravel.dispatch_hours(Game))], 310)
			d.disabled = Game.money < MapTravel.fee(Game)
			d.pressed.connect(func():
				_msg = MapTravel.dispatch(Game, p.ref)
				_build_card()
				_c.queue_redraw())
			col.add_child(d)
			if MapTravel.tier(Game) >= 3:
				var da := Retro.button("Visit everything ($%d each)" % MapTravel.fee(Game), 310)
				da.pressed.connect(func():
					_msg = MapTravel.dispatch_all(Game, _pins)
					_build_card()
					_c.queue_redraw())
				col.add_child(da)
		else:
			col.add_child(Retro.label("Own two properties to hire a manager.", 13, Retro.DIM))
	if _msg != "":
		var l := Retro.label(_msg, 14, Retro.GREEN)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
	_card.visible = true
	_card.size = Vector2.ZERO
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_card.size = _card.get_combined_minimum_size()
	var vs := _c.size
	_card.position = Vector2(vs.x - _card.size.x - 24, vs.y - _card.size.y - 24)


func _refresh_pins() -> void:
	var key: Array = _pins[_sel].ref if _sel >= 0 else []
	var nm: String = _pins[_sel].name if _sel >= 0 else ""
	_pins = MapTravel.pins(Game, city)
	for i in _pins.size():
		if (not key.is_empty() and _pins[i].ref == key) or (key.is_empty() and _pins[i].name == nm):
			_sel = i


func _start_trip(i: int) -> void:
	var p: Dictionary = _pins[i]
	var est: Dictionary = MapTravel.estimate(city, _here(), p.id)
	if not est.ok:
		return
	var ev := MapTravel.street_event(Game, _rng)
	var route := PackedVector2Array()
	var start: Vector2i = _here()
	var r: Array = city.road_path(start, p.tile)
	route.append(_mp(Vector2(start) + Vector2(0.5, 0.5)))
	for t in r:
		route.append(_mp(Vector2(t) + Vector2(0.5, 0.5)))
	_card.visible = false
	_msg = ""
	_trip = {"route": route, "t": 0.0, "pid": p.id, "ref": p.ref, "hours": MapTravel.total_hours(est, ev), "event": ev.get("text", ""), "shown": false}
	Audio.play_sfx("taxi_fare")


func _process(delta: float) -> void:
	_t += delta
	if _trip.is_empty():
		_c.queue_redraw()
		return
	_trip.t += delta
	if _trip.event != "" and _trip.t > TRIP_SECONDS * 0.5:
		_trip.shown = true
	if _trip.t >= TRIP_SECONDS + (0.9 if _trip.event != "" else 0.0):
		var news := "You made it to %s." % city.places[_trip.pid].name
		if _trip.event != "":
			news = "%s %s" % [_trip.event, news]
		var pid: String = _trip.pid
		var tref: Array = _trip.ref
		var hrs: float = _trip.hours
		_trip = {}
		get_tree().paused = _was_paused
		arrived.emit(pid, hrs, news, tref)
		queue_free()
		return
	_c.queue_redraw()


func trip_point() -> Vector2:
	var route: PackedVector2Array = _trip.route
	if route.size() < 2:
		return route[0] if route.size() == 1 else Vector2.ZERO
	var f := clampf(_trip.t / TRIP_SECONDS, 0.0, 1.0)
	var idx := f * (route.size() - 1)
	var a := int(idx)
	if a >= route.size() - 1:
		return route[-1]
	return route[a].lerp(route[a + 1], idx - a)


func _draw_all() -> void:
	_layout()
	var vs := _c.size
	var f := ThemeDB.fallback_font
	_c.draw_rect(Rect2(Vector2.ZERO, vs), Color("0e0b09"))
	_c.draw_string(f, Vector2(24, 34), "YOUR CITY", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Retro.EDGE)
	_c.draw_string(f, Vector2(190, 34), "Click a pin, then drive there.  M or Esc closes.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Retro.DIM)
	var land_h: float = City.BH * City.BLOCK
	_c.draw_rect(Rect2(_mp(Vector2(0, land_h)), Vector2(City.W, City.H - land_h) * _scale), Pal.WATER)
	var nbrs := Territory.neighbors(city)
	for by in City.BH:
		for bx in City.BW:
			var k := city.district_key(Vector2i(bx, by))
			var col := Color(City.DISTRICTS[k].ground).lightened(0.12)
			var kn := Game.knowledge(k, nbrs)
			if kn == 0:
				col = Color(0.07, 0.06, 0.05)
			elif kn == 1:
				col = col.lerp(Color(0.12, 0.11, 0.1), 0.55)
			_c.draw_rect(Rect2(_mp(Vector2(bx, by) * City.BLOCK + Vector2(0.5, 0.5)), Vector2.ONE * (City.BLOCK - 0.4) * _scale), col)
	_c.draw_rect(Rect2(_mp(Vector2(0, City.HWY_Y)), Vector2(City.W * _scale, maxf(2.0, _scale * 0.5))), Retro.EDGE.darkened(0.25))
	_c.draw_rect(Rect2(_mp(Vector2(City.HWY_X, 0)), Vector2(maxf(2.0, _scale * 0.5), land_h * _scale)), Retro.EDGE.darkened(0.25))
	# pins: dots first, then the ones that matter on top
	for pass_i in 2:
		for i in _pins.size():
			var p: Dictionary = _pins[i]
			if (p.kind == "place") != (pass_i == 0):
				continue
			var at := _pin_pos(p)
			var show_name: bool = i == _hover or i == _sel
			if p.kind == "place":
				_c.draw_circle(at, 2.6 if i != _hover else 4.0, Color(0.85, 0.8, 0.68, 0.75))
			else:
				var c2: Color = {"home": Retro.EDGE, "owned": Retro.EDGE, "buy": Retro.GREEN, "rival": Retro.HOT}[p.kind]
				var pulse := 0.5 + 0.5 * sin(_t * 3.0)
				_c.draw_circle(at, 9.0 + (pulse * 3.0 if p.kind == "owned" or p.kind == "home" else 0.0), Color(c2.r, c2.g, c2.b, 0.25))
				_c.draw_circle(at, 6.5, Retro.INK)
				_c.draw_circle(at, 4.8, c2)
				if i == _sel:
					_c.draw_arc(at, 11.0, 0.0, TAU, 24, Retro.CREAM, 2.0)
				show_name = true
			if show_name:
				var lc: Color = Retro.CREAM if p.kind != "place" else Retro.DIM
				_c.draw_string(f, at + Vector2(10, 5), str(p.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, lc)
	# you
	var me := _mp(Vector2(_here()) + Vector2(0.5, 0.5))
	if _trip.is_empty():
		_c.draw_circle(me, 4.0, Color("4aa8ff"))
		_c.draw_arc(me, 7.0 + 2.0 * sin(_t * 4.0), 0.0, TAU, 20, Color("4aa8ff"), 1.5)
	else:
		var route: PackedVector2Array = _trip.route
		if route.size() > 1:
			_c.draw_polyline(route, Color(0, 0, 0, 0.7), 5.0)
			_c.draw_polyline(route, Retro.EDGE, 2.5)
		var cp := trip_point()
		_c.draw_circle(cp, 9.0, Color(0, 0, 0, 0.5))
		_c.draw_rect(Rect2(cp - Vector2(7, 4), Vector2(14, 8)), Retro.HOT)
		_c.draw_rect(Rect2(cp - Vector2(3, 3), Vector2(6, 6)), Retro.CREAM)
		if _trip.shown:
			var tw := vs.x * 0.6
			_c.draw_rect(Rect2(Vector2((vs.x - tw) / 2.0, vs.y - 90.0), Vector2(tw, 50.0)), Color(0, 0, 0, 0.8))
			_c.draw_string(f, Vector2((vs.x - tw) / 2.0 + 12.0, vs.y - 58.0), str(_trip.event), HORIZONTAL_ALIGNMENT_LEFT, tw - 24.0, 15, Retro.CREAM)
	# legend
	var ly := vs.y - 22.0
	var lx := 24.0
	_c.draw_string(f, Vector2(vs.x - 330.0, 34), "%s  ·  %d properties" % [MapTravel.tier_name(Game), MapTravel.empire(Game)], HORIZONTAL_ALIGNMENT_RIGHT, 306.0, 14, Retro.EDGE)
	for it in [["Yours", Retro.EDGE], ["For sale", Retro.GREEN], ["Rival", Retro.HOT], ["You", Color("4aa8ff")]]:
		_c.draw_circle(Vector2(lx, ly - 4.0), 5.0, it[1])
		_c.draw_string(f, Vector2(lx + 10.0, ly), it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Retro.DIM)
		lx += 100.0
