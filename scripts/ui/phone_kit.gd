class_name PK
extends RefCounted
## Modern glass UI kit for the phone (rounded cards, gradient tiles, pill buttons, chat bubbles).
## Used by PhoneScreen and the incoming call / text pop-ups so they all match.

const GLASS := Color(1, 1, 1, 0.08)
const LINE := Color(1, 1, 1, 0.10)
const WHITE := Color(1, 1, 1, 0.96)
const MUTE := Color(1, 1, 1, 0.58)
const RED := Color("ff4b3e")
const GREEN := Color("4cd37b")
const GOLD := Color("ffc24b")


static func sb(fill: Color, radius := 16, border := Color(0, 0, 0, 0), pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	if border.a > 0.0:
		s.set_border_width_all(1)
		s.border_color = border
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s


static func text(t: String, size := 15, color := WHITE, weight := 500) -> Label:
	var l := MenuStyle.label(t, size, color, false, weight)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func display(t: String, size := 30, color := WHITE) -> Label:
	var l := MenuStyle.label(t, size, color, true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


static func gradient(top: Color, bottom: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([top, bottom])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0.3, 0)
	t.fill_to = Vector2(0.7, 1)
	t.width = 64
	t.height = 128
	return t


## Frosted card. accent > 0 adds a coloured bar down the left edge.
static func card(accent := Color(0, 0, 0, 0), pad := 12) -> PanelContainer:
	var p := PanelContainer.new()
	var s := sb(GLASS, 18, LINE, pad)
	if accent.a > 0.0:
		s.border_width_left = 4
		s.border_color = accent
	p.add_theme_stylebox_override("panel", s)
	return p


## Title + body card: PK.note("CURRENT JOB", "text", RED)
static func note(title: String, body: String, accent := Color(0, 0, 0, 0)) -> PanelContainer:
	var p := card(accent)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 3)
	p.add_child(c)
	var h := text(title, 11, MUTE if accent.a == 0.0 else accent, 700)
	h.autowrap_mode = TextServer.AUTOWRAP_OFF
	c.add_child(h)
	c.add_child(text(body, 15))
	return p


## Pill button. kind: "" glass, "go" red, "ok" green.
static func button(label: String, kind := "") -> Button:
	var b := Button.new()
	b.text = label
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = false
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART # long labels wrap instead of running off the phone
	b.add_theme_font_override("font", MenuStyle.font(MenuStyle.SANS, 600))
	b.add_theme_font_size_override("font_size", 15)
	var base := GLASS
	var hover := Color(1, 1, 1, 0.18)
	var fg := WHITE
	if kind == "go":
		base = RED
		hover = RED.lightened(0.2)
	elif kind == "ok":
		base = GREEN
		hover = GREEN.lightened(0.2)
		fg = Color("08210f")
	var rc := Retro.risk_color(label)
	for k in ["normal", "hover", "pressed", "focus"]:
		var s := sb(hover if k == "hover" else base, 14, LINE if kind == "" else Color(0, 0, 0, 0), 14)
		if k == "pressed":
			s.bg_color = base.darkened(0.25)
		if k == "focus":
			s.set_border_width_all(2)
			s.border_color = WHITE
		b.add_theme_stylebox_override(k, s)
	b.add_theme_stylebox_override("disabled", sb(Color(1, 1, 1, 0.04), 14, LINE, 14))
	b.add_theme_color_override("font_color", rc.lightened(0.2) if rc.a > 0.0 else fg)
	b.add_theme_color_override("font_hover_color", Color.WHITE if kind == "" else fg)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))
	return b


## Small rounded tag, e.g. chip("Friendly", GREEN).
static func chip(t: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(Color(color, 0.22), 20, Color(color, 0.5), 3))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var st: StyleBoxFlat = p.get_theme_stylebox("panel")
	st.content_margin_left = 9
	st.content_margin_right = 9
	var l := text(t.to_upper(), 11, color.lightened(0.35), 800)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_constant_override("outline_size", 0)
	p.add_child(l)
	return p


## Chat bubble. mine = right side, red.
static func bubble(t: String, mine := false, width := 250) -> PanelContainer:
	var p := PanelContainer.new()
	var s := sb(RED if mine else Color(1, 1, 1, 0.14), 18, Color(0, 0, 0, 0), 11)
	if mine:
		s.corner_radius_bottom_right = 4
	else:
		s.corner_radius_bottom_left = 4
	p.add_theme_stylebox_override("panel", s)
	var l := text(t, 15)
	l.custom_minimum_size = Vector2(minf(width, 40.0 + t.length() * 8.0), 0)
	p.add_child(l)
	return p
