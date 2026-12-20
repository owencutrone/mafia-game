class_name TerritoryOverlay
extends Node2D
## Map overlay (toggle with T): districts tinted by controlling gang, control meters, heat, disputed turf hatched in
## both gangs' colors with a stage badge, and fog of war (unknown = dark "?", rumored = name only).
## Add as a child of the city view. Data comes from Territory.snapshot(); call refresh() when it may have changed.

const TS := 48.0
var city: City
var info := {}
var hover := ""
var _centers := {}
var _t := 0.0
var _font: Font = load("res://assets/fonts/Inter.ttf")
var _ui: CanvasLayer
var _tip: PanelContainer
var _tip_box: VBoxContainer
var _legend: PanelContainer


func setup(c: City) -> void:
	city = c
	_centers = c.district_centers()
	_build_ui()
	visible = false
	refresh()


func refresh() -> void:
	if city != null:
		info = Territory.snapshot(city)
	queue_redraw()


func toggle() -> void:
	visible = not visible
	_ui.visible = visible
	if visible:
		refresh()


func _lab(text: String, size := 14, col := Retro.TEXT, serif := false) -> Label:
	var l := Retro.label(text, size, col, serif)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 4
	_ui.visible = false
	add_child(_ui)
	_legend = Retro.panel()
	_legend.position = Vector2(12, 150)
	_legend.custom_minimum_size = Vector2(250, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_legend.add_child(v)
	v.add_child(_lab("TERRITORY   (T to close)", 15, Retro.EDGE, true))
	for g in Game.FACTIONS:
		var row := HBoxContainer.new()
		var sw := ColorRect.new()
		sw.color = Territory.gang_color(g)
		sw.custom_minimum_size = Vector2(14, 14)
		row.add_child(sw)
		row.add_child(_lab(" " + Game.FACTIONS[g].name, 13, Retro.TEXT))
		v.add_child(row)
	v.add_child(_lab("Hatched = disputed turf", 13, Retro.DIM))
	v.add_child(_lab("! tension   !! skirmish   X war", 13, Retro.DIM))
	v.add_child(_lab("? unknown   grey = rumored", 13, Retro.DIM))
	_ui.add_child(_legend)
	_tip = Retro.panel()
	_tip.custom_minimum_size = Vector2(230, 0)
	_tip.visible = false
	_tip_box = VBoxContainer.new()
	_tip.add_child(_tip_box)
	_ui.add_child(_tip)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var t := Vector2i(floori(get_global_mouse_position().x / TS), floori(get_global_mouse_position().y / TS))
	var k := ""
	if t.x >= 0 and t.y >= 0 and t.x < City.W and t.y < City.BH * City.BLOCK + 1:
		k = city.district_key(Vector2i(t.x / City.BLOCK, t.y / City.BLOCK))
	if k != hover:
		hover = k
		_update_tip()
	if _tip.visible:
		_tip.position = get_viewport().get_mouse_position() + Vector2(18, 18)
	queue_redraw()


func _update_tip() -> void:
	for c in _tip_box.get_children():
		c.queue_free()
	if hover == "" or not info.has(hover):
		_tip.visible = false
		return
	var d: Dictionary = info[hover]
	_tip.visible = true
	if d.knowledge == 0:
		_tip_box.add_child(_lab("Unknown part of town", 16, Retro.DIM))
		_tip_box.add_child(_lab("Scout it, buy a map, or ask a contact.", 13, Retro.DIM))
		return
	_tip_box.add_child(_lab(d.name, 17, Retro.EDGE, true))
	if d.knowledge == 1:
		_tip_box.add_child(_lab("Rumored. No details yet.", 13, Retro.DIM))
		return
	_tip_box.add_child(_lab("Owner: " + (Territory.gang_name(d.owner) if d.owner != "" else "nobody"), 14, Territory.gang_color(d.owner).lightened(0.3) if d.owner != "" else Retro.DIM))
	for g in d.control:
		_tip_box.add_child(_lab("  %s: %d%%" % [Territory.gang_name(g), d.control[g]], 13, Retro.TEXT))
	_tip_box.add_child(_lab("Heat: %d" % d.heat, 13, Retro.HOT if d.heat >= 40 else Retro.DIM))
	for dsp in d.disputes:
		_tip_box.add_child(_lab("%s: %s vs %s" % [Territory.STAGE_NAMES[dsp.stage], Territory.gang_name(dsp.a), Territory.gang_name(dsp.b)], 13, Retro.HOT))
		_tip_box.add_child(_lab("  " + str(dsp.get("cause", "")), 12, Retro.DIM))


func _draw() -> void:
	if city == null or not visible:
		return
	for by in City.BH:
		for bx in City.BW:
			var k := city.district_key(Vector2i(bx, by))
			var d: Dictionary = info.get(k, {})
			if d.is_empty():
				continue
			var r := Rect2(Vector2(bx, by) * City.BLOCK * TS, Vector2.ONE * City.BLOCK * TS)
			match int(d.knowledge):
				0:
					draw_rect(r, Color(0.04, 0.04, 0.07, 0.84))
				1:
					draw_rect(r, Color(0.1, 0.1, 0.15, 0.55))
				_:
					if d.owner != "":
						draw_rect(r, Color(Territory.gang_color(d.owner), 0.30))
					if d.disputes.size() > 0:
						_hatch(r, Territory.gang_color(d.disputes[0].a), Territory.gang_color(d.disputes[0].b))
			if k == hover:
				draw_rect(r, Color(1, 1, 1, 0.12))
				draw_rect(r.grow(-2), Color("e9c46a"), false, 3.0)
	var zoom: float = get_canvas_transform().get_scale().x
	var kk := clampf(1.0 / zoom, 1.0, 2.4)   # keep labels readable when zoomed out
	for k in _centers:
		var d: Dictionary = info.get(k, {})
		if d.is_empty():
			continue
		draw_set_transform(_centers[k] * TS, 0.0, Vector2(kk, kk))
		match int(d.knowledge):
			0:
				_text(Vector2(-8, 14), "?", 46, Color(1, 1, 1, 0.35))
			1:
				_text(Vector2(-60, 0), d.name, 22, Color(1, 1, 1, 0.5))
				_text(Vector2(-34, 24), "rumored", 15, Color(1, 1, 1, 0.35))
			_:
				_text(Vector2(-60, -22), d.name, 22, Color("f4ead5"))
				_meter(Vector2(-60, -8), d)
				_heat(Vector2(-60, 14), int(d.heat))
				if d.disputes.size() > 0:
					_badge(Vector2(76, -8), int(d.disputes[0].stage))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _hatch(r: Rect2, a: Color, b: Color) -> void:
	var w := r.size.x
	var h := r.size.y
	var i := 0
	var d := -h
	while d < w:
		var p0 := Vector2(maxf(d, 0.0), maxf(-d, 0.0))
		var p1 := Vector2(minf(d + h, w), minf(h, w - d))
		draw_line(r.position + p0, r.position + p1, Color(a if i % 2 == 0 else b, 0.55), 5.0)
		d += 16.0
		i += 1


func _meter(p: Vector2, d: Dictionary) -> void:
	draw_rect(Rect2(p, Vector2(120, 10)), Color(0, 0, 0, 0.6))
	var x := 0.0
	var total := 0.0
	for g in d.control:
		total += d.control[g]
	for g in d.control:
		var wseg := 118.0 * float(d.control[g]) / maxf(total, 100.0)
		draw_rect(Rect2(p + Vector2(1 + x, 1), Vector2(wseg, 8)), Territory.gang_color(g))
		x += wseg


func _heat(p: Vector2, heat: int) -> void:
	for i in clampi(heat / 20, 0, 5):
		var f := p + Vector2(i * 14.0, 0)
		draw_colored_polygon(PackedVector2Array([f + Vector2(5, -12), f + Vector2(10, 0), f + Vector2(5, 3), f + Vector2(0, 0)]), Color("e76f51"))
		draw_colored_polygon(PackedVector2Array([f + Vector2(5, -6), f + Vector2(8, 0), f + Vector2(5, 2), f + Vector2(2, 0)]), Color("e9c46a"))


func _badge(p: Vector2, stage: int) -> void:
	var cols := [Color("e9c46a"), Color("f4a261"), Color("c1432a")]
	var pulse := 1.0 + 0.1 * sin(_t * 5.0) * (stage + 1)
	draw_circle(p, 16 * pulse, Color(0, 0, 0, 0.5))
	draw_circle(p, 13 * pulse, cols[stage])
	_text(p + Vector2(-8 if stage == 1 else -4, 8), ["!", "!!", "X"][stage], 22, Color("2a1a10"))


func _text(p: Vector2, s: String, size: int, col: Color) -> void:
	draw_string(_font, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.6))
	draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
