class_name Retro
extends RefCounted
## In-game UI look for the Retro 70s style: dark brown panels, a mustard edge, cream text,
## Cinzel serif for headings and Exo 2 for body text so it stays easy to read.

const BG := Color(0.17, 0.11, 0.07, 0.94)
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
	s.border_color = edge
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 8
	s.shadow_offset = Vector2(4, 4)
	return s


static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box())
	return p


static func button(text: String, wide := 0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(wide, 40)
	b.add_theme_font_override("font", MenuStyle.font(MenuStyle.SANS, 600))
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.5))
	b.add_theme_stylebox_override("normal", box(Color("5a3a24"), Color("7a5236"), 5, 8))
	b.add_theme_stylebox_override("hover", box(Color("8a4a30"), EDGE, 5, 8))
	b.add_theme_stylebox_override("pressed", box(HOT.darkened(0.2), EDGE, 5, 8))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 5, 8))
	b.add_theme_stylebox_override("disabled", box(Color("3a2a1e"), Color("4a3a2a"), 5, 8))
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		(b.get_theme_stylebox(k) as StyleBoxFlat).shadow_size = 0
	return b


## A label for use inside a row of buttons: never wraps into a tall sliver.
static func row_label(text: String, size := 15, min_w := 140, color := TEXT) -> Label:
	var l := MenuStyle.label(text, size, color, false)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size = Vector2(min_w, 40)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l
