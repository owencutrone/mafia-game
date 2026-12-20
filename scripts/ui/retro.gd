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
static func box(bg := BG, edge := CREAM, radius := 0, margin := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	s.shadow_color = Color(0, 0, 0, 0.6)
	s.shadow_size = 1
	s.shadow_offset = Vector2(5, 5)
	return s


## A slanted slab panel (see Slab). Use this for anything that floats over the game.
static func panel() -> PanelContainer:
	return Slab.new()


static func button(text: String, wide := 0) -> Button:
	var b := Button.new()
	b.text = text.to_upper() if wide > 0 and text.length() <= 20 else text
	b.custom_minimum_size = Vector2(wide, 42)
	b.add_theme_font_override("font", MenuStyle.font(MenuStyle.SERIF if wide > 0 else MenuStyle.SANS, 600))
	b.add_theme_font_size_override("font_size", 21 if wide > 0 else 17)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.5))
	b.add_theme_stylebox_override("normal", _btn(INK, CREAM, 0))
	b.add_theme_stylebox_override("hover", _btn(HOT, CREAM, 6))
	b.add_theme_stylebox_override("pressed", _btn(HOT.darkened(0.25), CREAM, 6))
	b.add_theme_stylebox_override("focus", _btn(INK, EDGE, 6))
	b.add_theme_stylebox_override("disabled", _btn(Color(INK, 0.6), Color(CREAM, 0.25), 0))
	return b


static func _btn(bg: Color, edge: Color, accent: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(2)
	s.border_width_left = maxi(2, accent)
	s.set_corner_radius_all(0)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 1
	s.shadow_offset = Vector2(3, 3)
	return s


## A label for use inside a row of buttons: never wraps into a tall sliver.
static func row_label(text: String, size := 15, min_w := 140, color := TEXT) -> Label:
	var l := MenuStyle.label(text, size, color, false)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size = Vector2(min_w, 40)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l
