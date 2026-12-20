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
	var x := 20.0
	var y := 14.0
	var crew: Array = s.get("crew", [])
	var h := 96.0 + crew.size() * 24.0
	draw_rect(Rect2(x, y, 440, h), Color(0.17, 0.11, 0.07, 0.9))
	draw_rect(Rect2(x, y, 440, h), Color("e9c46a"), false, 2.0)
	draw_string(_serif, Vector2(x + 14, y + 26), str(s.get("title", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("e9c46a"))
	draw_string(_font, Vector2(x + 14, y + 48), "> " + str(s.get("goal", "")), HORIZONTAL_ALIGNMENT_LEFT, 410, 16, Color("f4ead5"))
	# health pips
	var hp := int(s.get("hp", 3))
	draw_string(_font, Vector2(x + 14, y + 74), "HEALTH", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("c9b79c"))
	if s.get("down", false):
		draw_string(_font, Vector2(x + 76, y + 74), "DOWN - bleeding out %ds" % ceili(float(s.get("bleed", 0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e76f51"))
	else:
		for i in 3:
			_pip(Vector2(x + 82 + i * 22, y + 62), i < hp, hp < 3)
	# alarm meter
	var ax := x + 190.0
	draw_string(_font, Vector2(ax, y + 74), "ALARM", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("c9b79c"))
	var a := float(s.get("alarm", 0.0)) / 100.0
	var bar := Rect2(ax + 56, y + 62, 160, 14)
	draw_rect(bar, Color(0, 0, 0, 0.6))
	var col := Color("5adf6a").lerp(Color("e9c46a"), clampf(a * 2.0, 0.0, 1.0)).lerp(Color("c1432a"), clampf(a * 2.0 - 1.0, 0.0, 1.0))
	draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4) * a, bar.size.y - 4)), col)
	for i in range(1, 4):
		draw_line(bar.position + Vector2(bar.size.x * i / 4.0, 0), bar.position + Vector2(bar.size.x * i / 4.0, bar.size.y), Color(0, 0, 0, 0.5), 1)
	if s.get("alarm_on", false) and int(_t * 4.0) % 2 == 0:
		draw_rect(bar.grow(2), Color("c1432a"), false, 2.0)
		draw_string(_serif, Vector2(ax + 56, y + 96), "ALARM!", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("e76f51"))
	# crew
	var cy := y + 108.0
	for c in crew:
		draw_string(_font, Vector2(x + 14, cy), str(c.name), HORIZONTAL_ALIGNMENT_LEFT, 90, 14, Color("f4ead5"))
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
		draw_rect(cb, Color(0.17, 0.11, 0.07, 0.9))
		draw_rect(Rect2(cb.position + Vector2(2, 2), Vector2((cb.size.x - 4) * crack, cb.size.y - 4)), Color("e9c46a"))
		draw_string(_font, cb.position + Vector2(8, 13), "CRACKING", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("2a1a10"))
	var hint := str(s.get("hint", ""))
	if hint != "":
		var vs := get_viewport_rect().size
		var w := _font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 24
		draw_rect(Rect2(vs.x / 2 - w / 2, vs.y - 64, w, 32), Color(0.17, 0.11, 0.07, 0.9))
		draw_string(_font, Vector2(vs.x / 2 - w / 2 + 12, vs.y - 42), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("e9c46a"))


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
