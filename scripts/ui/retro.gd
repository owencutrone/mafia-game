class_name Retro
extends RefCounted
## In-game UI look for the Retro 70s style: dark brown panels, a mustard edge, cream text,
## Bebas Neue (bold display caps, GTA-style) for headings and Inter for body text. Sleek dark glass panels,
## thin edges, soft shadows, accent bar on hover.

const INK := Color("14100d")
const CREAM := Color("f2e8d0")
const BG := Color(0.078, 0.063, 0.05, 0.94)
const EDGE := Color("e0a526") # gold: headings and accents
const TEXT := CREAM
const DIM := Color("b8aa90")
const HOT := Color("d63a2f") # mob red: actions, danger, hover
const GREEN := Color("7bd88f")


static func label(text: String, size := 18, color := TEXT, serif := false) -> Label:
	var l := MenuStyle.label(text, size, color, serif)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Flat rectangular panel: ink fill, cream outline, hard black offset shadow (no blur).
static func box(bg := BG, edge := CREAM, radius := 12, margin := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(1)
	s.border_color = Color(edge, edge.a * 0.5)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	s.set_content_margin_all(margin)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 4)
	return s


## A slanted slab panel (see Slab). Use this for anything that floats over the game.
static func panel() -> PanelContainer:
	return Slab.new()


static func button(text: String, wide := 0) -> Button:
	var b := Button.new()
	var active := text.begins_with("> ")
	if active:
		text = text.substr(2)
	b.text = text.to_upper() if wide > 0 and text.length() <= 20 else text
	b.custom_minimum_size = Vector2(wide, 42)
	b.add_theme_font_override("font", MenuStyle.font(MenuStyle.SERIF if wide > 0 else MenuStyle.SANS, 600))
	b.add_theme_font_size_override("font_size", 21 if wide > 0 else 17)
	var fg := CREAM
	var accent := 0
	var edge := CREAM
	var base := INK
	var rc := risk_color(text)
	if rc.a > 0.0:
		fg = rc.lightened(0.25)
		accent = 8
		edge = rc
	if active: # the chosen tab / option: red slab
		base = HOT
		fg = Color.WHITE
		accent = 8
		edge = EDGE
	elif text.begins_with("$") and text.length() < 10: # price button: money green
		base = GREEN.darkened(0.15)
		fg = INK
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.5))
	b.add_theme_stylebox_override("normal", _btn(base, edge, accent))
	b.add_theme_stylebox_override("hover", _btn(HOT, CREAM, 6))
	b.add_theme_stylebox_override("pressed", _btn(HOT.darkened(0.25), CREAM, 6))
	b.add_theme_stylebox_override("focus", _btn(base, EDGE, 6))
	b.add_theme_stylebox_override("disabled", _btn(Color(INK, 0.6), Color(CREAM, 0.25), 0))
	if wide > 0:
		MenuStyle._hover_pop(b) # same hover motion as the main menu (action buttons only, not tiny chips)
	return b


## Colour for a risk word found in text ("risk Low", "[Risk: Very high]"), else transparent.
static func risk_color(text: String) -> Color:
	var t := text.to_lower()
	var i := t.find("risk")
	if i < 0:
		return Color(0, 0, 0, 0)
	var w := t.substr(i + 4).strip_edges().trim_prefix(":").strip_edges()
	if w.begins_with("very"):
		return Color("ff3b30")
	if w.begins_with("high"):
		return Color("f2762e")
	if w.begins_with("med"):
		return Color("e0a526")
	if w.begins_with("low"):
		return GREEN
	return Color(0, 0, 0, 0)


static func fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## A small slanted plate with bold text: the building block for money, chips and badges.
static func plate(text: String, fill: Color, fg: Color, size := 18, pad := 3) -> Slab:
	var s := Slab.new(fill, INK, 7, pad, 3.0)
	s.edge_width = 2.0
	var l := MenuStyle.label(text, size, fg, true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	s.add_child(l)
	return s


## Put text in a label that lives in a Slab/ribbon: never wraps, and its minimum width is the text's
## real width, so the slab can never collapse into a thin strip with one letter per line.
static func set_plate_text(l: Label, text: String) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text = text
	var f: Font = l.get_theme_font("font")
	var fs: int = l.get_theme_font_size("font_size")
	l.custom_minimum_size.x = ceilf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) + 4.0


## Cash in the green plate.
static func money(n: int, size := 24) -> Slab:
	return plate("$" + fmt(n), GREEN, INK, size)


## A coloured word chip, e.g. chip("HEAT 12", HOT) or chip("Low", GREEN).
static func chip(text: String, color: Color, size := 17) -> Slab:
	var dark := color.get_luminance() < 0.45
	return plate(text.to_upper(), color, CREAM if dark else INK, size, 2)


## A chip row from [[label, value, colour]...].
static func chips(items: Array) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 14)
	f.add_theme_constant_override("v_separation", 8)
	for it in items:
		f.add_child(chip("%s %s" % [it[0], it[1]], it[2]))
	return f


## Screen heading: big Bebas title, optional dim subtitle, cash plate at the right.
static func header(title: String, cash := -1, sub := "") -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(box)
	var t := MenuStyle.label(title.to_upper(), 36, EDGE, true)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	box.add_child(t)
	if sub != "":
		box.add_child(label(sub, 14, DIM))
	if cash >= 0:
		var m := money(cash, 28)
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(m)
	return h


## Section heading: small gold caps with a hairline after it.
static func section(text: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := MenuStyle.label(text.to_upper(), 14, EDGE, false, 800)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(l)
	var r := ColorRect.new()
	r.color = Color(EDGE, 0.25)
	r.custom_minimum_size = Vector2(0, 1)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(r)
	return h


## A rounded card to group one thing (a production line, a hire, a shop row).
static func card(color := EDGE) -> PanelContainer:
	var pc := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, 0.06)
	s.border_color = Color(color, 0.8)
	s.border_width_left = 4
	s.set_corner_radius_all(12)
	s.anti_aliasing = true
	s.content_margin_left = 14
	s.content_margin_right = 10
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	return pc


## A one-line banner: red for problems, gold for news.
static func banner(text: String, color := HOT, size := 16) -> Control:
	var pc := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(color, 0.16)
	s.border_color = color
	s.border_width_left = 5
	s.set_corner_radius_all(12)
	s.anti_aliasing = true
	s.content_margin_left = 14
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	pc.add_theme_stylebox_override("panel", s)
	pc.add_child(label(text, size, CREAM))
	return pc


static func _btn(bg: Color, edge: Color, accent: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(1)
	s.border_color = Color(edge, edge.a * 0.45)
	s.border_width_left = maxi(1, accent)
	if accent > 0:
		s.border_color = edge
	s.set_corner_radius_all(10)
	s.anti_aliasing = true
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 2)
	return s


## A label for use inside a row of buttons: never wraps into a tall sliver.
static func row_label(text: String, size := 15, min_w := 140, color := TEXT, serif := false) -> Label:
	var l := MenuStyle.label(text, size, color, serif)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size = Vector2(min_w, 40)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## A stat tile: big coloured number over a small caps label.
static func tile(title: String, value: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(color, 0.16)
	s.border_color = Color(color, 0.55)
	s.set_border_width_all(1)
	s.set_corner_radius_all(14)
	s.anti_aliasing = true
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	p.add_child(v)
	var t := MenuStyle.label(title.to_upper(), 11, Color(CREAM, 0.7), false, 800)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(t)
	var n := MenuStyle.label(value, 26, color.lightened(0.35), true)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(n)
	return p


## A nav button for a side rail: flat, left aligned, red pill when selected.
static func nav(text: String, selected: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(176, 40)
	b.add_theme_font_override("font", MenuStyle.font(MenuStyle.SANS, 700))
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Color.WHITE if selected else Color(CREAM, 0.75))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	for k in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = HOT if selected else (Color(1, 1, 1, 0.1) if k == "hover" else Color(0, 0, 0, 0))
		s.set_corner_radius_all(12)
		s.anti_aliasing = true
		s.content_margin_left = 14
		b.add_theme_stylebox_override(k, s)
	return b


## Rounded progress bar (0-1). Use for production, supplies, Buzz.
static func bar(frac: float, color: Color, height := 10) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.max_value = 1.0
	pb.value = clampf(frac, 0.0, 1.0)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.12)
	bg.set_corner_radius_all(height / 2)
	var fg := bg.duplicate() as StyleBoxFlat
	fg.bg_color = color
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb


## A labelled meter: TITLE ..... value over a bar. Hover text explains the number ("why" tooltip).
## Nightclub Buzz: Retro.meter("BUZZ", buzz / 100.0, "Hot", Color("ff7a2f"), "Up 6 from the DJ, down 4 from decay").
static func meter(title: String, frac: float, value: String, color: Color, why := "") -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var h := HBoxContainer.new()
	var t := MenuStyle.label(title.to_upper(), 12, Color(CREAM, 0.7), false, 800)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var n := MenuStyle.label(value, 18, color.lightened(0.3), true)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(n)
	v.add_child(h)
	v.add_child(bar(frac, color, 12))
	if why != "":
		v.tooltip_text = why
		v.mouse_filter = Control.MOUSE_FILTER_PASS
	return v
