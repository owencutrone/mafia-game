class_name HeistHud
extends Control
## Heist HUD drawn in Retro 70s: objective line, health pips, alarm meter, crew pips and prompts.
## Call set_state() each frame with: {title, goal, hp (0..3), down, bleed, alarm (0..100), alarm_on, crew: [{name, hp, down, bleed, state}], crack (0..1), hint}.

var s := {}
var _t := 0.0
var _font: Font = load("res://assets/fonts/Inter.ttf")
var _serif: Font = load("res://assets/fonts/BebasNeue.ttf")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func set_state(d: Dictionary) -> void:
	s = d
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta


func _draw() -> void:
	if s.is_empty():
		return
	var hurt := float(s.get("hurt", 0.0))
	if hurt > 0.0: # red edge when you take a hit
		var vs := get_viewport_rect().size
		var rc := Color(0.75, 0.1, 0.05, hurt * 0.12)
		for k in 4:
			var w := 18.0 * (k + 1)
			draw_rect(Rect2(0, 0, vs.x, w), rc)
			draw_rect(Rect2(0, vs.y - w, vs.x, w), rc)
			draw_rect(Rect2(0, 0, w, vs.y), rc)
			draw_rect(Rect2(vs.x - w, 0, w, vs.y), rc)
	var x := 20.0
	var y := 14.0
	var crew: Array = s.get("crew", [])
	var h := 96.0 + crew.size() * 24.0
	_slab(Rect2(x, y, 440, h), Color("14100d"), Color("f2e8d0"))
	draw_string(_serif, Vector2(x + 28, y + 30), str(s.get("title", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("e0a526"))
	draw_string(_font, Vector2(x + 28, y + 52), "> " + str(s.get("goal", "")), HORIZONTAL_ALIGNMENT_LEFT, 390, 16, Color("f2e8d0"))
	# health pips
	var hp := int(s.get("hp", 3))
	draw_string(_serif, Vector2(x + 24, y + 76), "HEALTH", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("b8aa90"))
	if s.get("down", false):
		draw_string(_font, Vector2(x + 90, y + 76), "DOWN - bleeding out %ds" % ceili(float(s.get("bleed", 0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e76f51"))
	else:
		for i in 3:
			_pip(Vector2(x + 92 + i * 22, y + 63), i < hp, hp < 3)
	# alarm meter
	var ax := x + 196.0
	draw_string(_serif, Vector2(ax, y + 76), "ALARM", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("b8aa90"))
	var a := float(s.get("alarm", 0.0)) / 100.0
	var bar := Rect2(ax + 56, y + 62, 160, 14)
	draw_rect(bar, Color(0, 0, 0, 0.6))
	var col := Color("5adf6a").lerp(Color("e9c46a"), clampf(a * 2.0, 0.0, 1.0)).lerp(Color("c1432a"), clampf(a * 2.0 - 1.0, 0.0, 1.0))
	draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4) * a, bar.size.y - 4)), col)
	for i in range(1, 4):
		draw_line(bar.position + Vector2(bar.size.x * i / 4.0, 0), bar.position + Vector2(bar.size.x * i / 4.0, bar.size.y), Color(0, 0, 0, 0.5), 1)
	if s.get("alarm_on", false) and int(_t * 4.0) % 2 == 0:
		draw_rect(bar.grow(2), Color("c1432a"), false, 2.0)
		draw_string(_serif, Vector2(ax + 56, y + 98), "ALARM!", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ff3b30"))
	var ex := int(s.get("exposed", -1))
	if ex >= 0:
		draw_string(_serif, Vector2(ax, y + 24), "EXPOSED" if ex == 1 else "IN COVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("e76f51") if ex == 1 else Color("5adf6a"))
	# crew
	var cy := y + 108.0
	for c in crew:
		draw_string(_font, Vector2(x + 24, cy), str(c.name), HORIZONTAL_ALIGNMENT_LEFT, 90, 14, Color("f2e8d0"))
		var st: String = c.get("state", "fine")
		if c.get("down", false) and st == "fine":
			draw_string(_font, Vector2(x + 110, cy), "DOWN %ds" % ceili(float(c.get("bleed", 0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e76f51"))
		elif st == "fine":
			for i in 3:
				_pip(Vector2(x + 110 + i * 18, cy - 11), i < int(c.get("hp", 3)), int(c.get("hp", 3)) < 3, 0.8)
		else:
			draw_string(_font, Vector2(x + 110, cy), st.capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("c9b79c"))
		cy += 24.0
	# cracking progress and prompts
	var crack := float(s.get("crack", 0.0))
	if crack > 0.0:
		var cb := Rect2(x, y + h + 10, 440, 16)
		draw_rect(cb, Color("14100d"))
		draw_rect(Rect2(cb.position + Vector2(2, 2), Vector2((cb.size.x - 4) * crack, cb.size.y - 4)), Color("e0a526"))
		draw_rect(cb, Color("f2e8d0"), false, 2.0)
		draw_string(_serif, cb.position + Vector2(10, 14), "CRACKING", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("14100d"))
	var hint := str(s.get("hint", ""))
	if hint != "":
		var vs := get_viewport_rect().size
		var w := _font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 24
		_slab(Rect2(vs.x / 2 - w / 2 - 14, vs.y - 70, w + 28, 38), Color("14100d"), Color("e0a526"))
		draw_string(_font, Vector2(vs.x / 2 - w / 2, vs.y - 45), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f2e8d0"))


## Slanted slab like the rest of the UI: hard shadow, fill, outline.
func _slab(r: Rect2, fill: Color, edge: Color) -> void:
	var k := 12.0
	var pts := PackedVector2Array([r.position + Vector2(k, 0), r.position + Vector2(r.size.x, 0), r.position + Vector2(r.size.x - k, r.size.y), r.position + Vector2(0, r.size.y)])
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(5, 5))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.55))
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, edge, 2.0, true)


## A health pip: filled square with a darker lip; empty ones are outlines. Wounded pips pulse red.
func _pip(p: Vector2, full: bool, wounded: bool, k := 1.0) -> void:
	var sz := Vector2(16, 16) * k
	if full:
		var c := Color("c1432a") if wounded and int(_t * 3.0) % 2 == 0 else Color("e76f51")
		draw_rect(Rect2(p + Vector2(0, 2), sz), c.darkened(0.45))
		draw_rect(Rect2(p, sz), c)
		draw_rect(Rect2(p + Vector2(2, 2), Vector2(5, 3) * k), c.lightened(0.3))
	else:
		draw_rect(Rect2(p, sz), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(p, sz), Color("6a4a3a"), false, 2.0)
