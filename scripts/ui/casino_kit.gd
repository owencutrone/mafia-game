class_name CasinoKit
extends RefCounted
## Building blocks for the casino screens: felt stage, playing cards, dice, round chips, big bet buttons.
## One rule for every casino screen: a felt stage in the middle, a bet bar along the bottom, nothing else.

const FELT := Color("0e3a28")
const FELT_EDGE := Color("1f6a48")
const CHIP_COLORS := {1: Color("d8d2c0"), 2: Color("5fa8d8"), 5: Color("c8382e"), 10: Color("3d86c8"), 20: Color("8a52b8"), 25: Color("2f9a5a"), 100: Color("25211d"),
	200: Color("8a52b8"), 250: Color("c8382e"), 500: Color("2f9a5a"), 1000: Color("25211d"), 2000: Color("8a52b8")}


## A die face drawn with dots.
class DieFace extends Control:
	var n := 1
	func _draw() -> void:
		var s := minf(size.x, size.y)
		var r := Rect2(Vector2.ZERO, Vector2(s, s))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("f6f1e4")
		sb.set_corner_radius_all(int(s * 0.18))
		sb.anti_aliasing = true
		sb.shadow_color = Color(0, 0, 0, 0.4)
		sb.shadow_size = 5
		draw_style_box(sb, r)
		var spots := {1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8]}
		for k in spots.get(clampi(n, 1, 6), []):
			var c := Vector2(s * (0.24 + 0.26 * (k % 3)), s * (0.24 + 0.26 * (k / 3)))
			draw_circle(c, s * 0.075, Color("14100d") if n != 1 else Color("c8281f"))


static func die(n: int, size := 64.0) -> Control:
	var d := DieFace.new()
	d.n = n
	d.custom_minimum_size = Vector2(size, size)
	return d


## The felt table the game sits on.
static func felt() -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = FELT
	s.border_color = FELT_EDGE
	s.set_border_width_all(2)
	s.set_corner_radius_all(18)
	s.anti_aliasing = true
	s.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", s)
	return p


static func cap(text: String, color := Retro.DIM, size := 13) -> Label:
	var l := MenuStyle.label(text.to_upper(), size, color, false, 800)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func big(text: String, size := 28, color := Retro.CREAM) -> Label:
	var l := MenuStyle.label(text, size, color, true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## A playing card. face is "A", "10", "K"...; hidden shows the back. sc scales it (1.0 is 78x110).
static func card(face: String, suit := "♠", hidden := false, sc := 1.0) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(78, 110) * sc
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(int(9 * sc))
	sb.anti_aliasing = true
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	if hidden:
		sb.bg_color = Color("7a1f1a")
		sb.set_border_width_all(3)
		sb.border_color = Color("f6f1e4")
		p.add_theme_stylebox_override("panel", sb)
		var q := MenuStyle.label("?", int(40 * sc), Color(1, 1, 1, 0.35), true)
		q.autowrap_mode = TextServer.AUTOWRAP_OFF
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p.add_child(q)
		return p
	sb.bg_color = Color("f6f1e4")
	p.add_theme_stylebox_override("panel", sb)
	var red := suit in ["♥", "♦"]
	var col := Color("c8281f") if red else Color("14100d")
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -4)
	p.add_child(v)
	for t in [[face, 40], [suit, 34]]:
		var l := MenuStyle.label(str(t[0]), int(int(t[1]) * sc), col, true)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	return p


## A round chip button for choosing a bet.
static func chip(value: int, selected: bool, f: Callable) -> Button:
	var b := Button.new()
	var d := 60
	b.custom_minimum_size = Vector2(d, d)
	b.text = "$" + (str(value) if value < 1000 else "%dK" % (value / 1000))
	b.add_theme_font_override("font", MenuStyle.font(MenuStyle.SANS, 800))
	b.add_theme_font_size_override("font_size", 16)
	var col: Color = CHIP_COLORS.get(value, Color("2f9a5a"))
	for k in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = col.lightened(0.12) if k == "hover" else col
		s.set_corner_radius_all(d / 2)
		s.anti_aliasing = true
		s.set_border_width_all(5 if selected else 3)
		s.border_color = Retro.EDGE if selected else Color(1, 1, 1, 0.75)
		s.shadow_color = Color(0, 0, 0, 0.5)
		s.shadow_size = 6 if selected else 3
		s.shadow_offset = Vector2(0, 3)
		b.add_theme_stylebox_override(k, s)
	var fg := Color.BLACK if value in [1, 2] else Color.WHITE
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)
	b.pressed.connect(f)
	return b


## A big square bet button on the table (red / black / plain).
static func spot(text: String, sub: String, color: Color, f: Callable, w := 150, h := 64) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(w, h)
	b.text = text
	b.tooltip_text = sub
	b.add_theme_font_override("font", MenuStyle.font(MenuStyle.SERIF, 600))
	b.add_theme_font_size_override("font_size", 24)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	for k in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = color.lightened(0.15) if k == "hover" else color
		s.set_corner_radius_all(12)
		s.anti_aliasing = true
		s.set_border_width_all(2)
		s.border_color = Color(1, 1, 1, 0.55)
		s.shadow_color = Color(0, 0, 0, 0.4)
		s.shadow_size = 3
		s.shadow_offset = Vector2(0, 2)
		b.add_theme_stylebox_override(k, s)
	b.pressed.connect(f)
	return b


## Lobby tile: big title, one line under it. Click anywhere.
static func tile(title: String, sub: String, accent: Color, f: Callable, locked := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 104)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(accent, 0.34 if k == "hover" else 0.18)
		s.set_corner_radius_all(16)
		s.anti_aliasing = true
		s.set_border_width_all(2)
		s.border_color = Color(accent, 0.9 if k == "hover" else 0.55)
		b.add_theme_stylebox_override(k, s)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 10)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var t := MenuStyle.label(title.to_upper(), 30, Retro.DIM if locked else Retro.CREAM, true)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var l := Retro.label(sub, 14, Retro.DIM)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	b.add_child(m)
	b.pressed.connect(f)
	return b


static func pill(text: String, color: Color) -> Control:
	return Retro.chip(text, color, 15)
