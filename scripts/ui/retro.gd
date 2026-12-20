class_name Retro
extends RefCounted
## In-game UI look for the Retro 70s style: dark brown panels, a mustard edge, cream text,
## Bebas Neue (bold display caps, GTA-style) for headings and Inter for body text. Sleek dark glass panels,
## thin edges, soft shadows, accent bar on hover.

const BG := Color(0.09, 0.07, 0.06, 0.88)
const EDGE := Color("e9c46a")
const TEXT := Color("f4ead5")
const DIM := Color("c9b79c")
const HOT := Color("e76f51")


static func label(text: String, size := 18, color := TEXT, serif := false) -> Label:
	var l := MenuStyle.label(text, size, color, serif)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func box(bg := BG, edge := EDGE, radius := 6, margin := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = Color(edge, 0.55)
	s.set_border_width_all(1)
	s.border_width_top = 3 # thin accent strip along the top, like modern game panels
	s.border_color = edge
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 14
	s.shadow_offset = Vector2(0, 5)
	s.anti_aliasing = true
	return s


static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box())
	return p


static func button(text: String, wide := 0) -> Button:
	var b := Button.new()
	b.text = text.to_upper() if wide > 0 and text.length() <= 20 else text
	b.custom_minimum_size = Vector2(wide, 42)
	b.add_theme_font_override("font", MenuStyle.font(MenuStyle.SERIF if wide > 0 else MenuStyle.SANS, 500))
	b.add_theme_font_size_override("font_size", 18 if wide > 0 else 17)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.5))
	b.add_theme_stylebox_override("normal", _btn(Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.18), 0))
	b.add_theme_stylebox_override("hover", _btn(Color(EDGE, 0.2), EDGE, 4))
	b.add_theme_stylebox_override("pressed", _btn(Color(HOT, 0.4), HOT, 4))
	b.add_theme_stylebox_override("focus", _btn(Color(1, 1, 1, 0.1), Color(EDGE, 0.7), 4))
	b.add_theme_stylebox_override("disabled", _btn(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.08), 0))
	return b


static func _btn(bg: Color, edge: Color, accent: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(1)
	s.border_width_left = maxi(1, accent)
	s.set_corner_radius_all(4)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s
