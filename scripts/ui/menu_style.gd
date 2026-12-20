class_name MenuStyle
extends RefCounted
## One look for the title screen, pause menu and settings: dark glass panels, thin light
## borders, brass text and a blood-red accent on hover.

const TEXT := Color("f4efe6")
const DIM := Color("b9b4aa")
const GOLD := Color("e9c46a") # brass
const ACCENT := Color("c4473a") # blood red
const GLASS := Color(0.07, 0.09, 0.12, 0.72)
const SERIF := "res://assets/fonts/BebasNeue.ttf"
const SANS := "res://assets/fonts/Inter.ttf"


static func font(path: String, weight := 0) -> Font:
	var f: Font = load(path)
	if weight == 0:
		return f
	var fv := FontVariation.new()
	fv.base_font = f
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): weight}
	return fv


static func label(text: String, size: int, color := TEXT, serif := false, weight := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(SERIF if serif else SANS, weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func _box(bg: Color, border: Color, left_accent := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_border_width_all(1)
	s.border_color = border
	s.border_width_left = maxi(1, left_accent)
	if left_accent > 0:
		s.border_color = border
	s.set_corner_radius_all(10)
	s.set_content_margin_all(0)
	s.content_margin_left = 24
	s.content_margin_right = 24
	return s


## A wide, quiet menu button: glass at rest, an accent edge and glow on hover.
static func button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(340, 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_override("font", font(SANS, 500))
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.45))
	b.add_theme_stylebox_override("normal", _box(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.16)))
	b.add_theme_stylebox_override("hover", _box(Color(ACCENT, 0.16), ACCENT, 4))
	b.add_theme_stylebox_override("focus", _box(Color(ACCENT, 0.12), Color(ACCENT, 0.7), 4))
	b.add_theme_stylebox_override("pressed", _box(Color(ACCENT, 0.28), ACCENT, 4))
	b.add_theme_stylebox_override("disabled", _box(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.08)))
	return b


static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	var s := _box(GLASS, Color(1, 1, 1, 0.18))
	s.set_corner_radius_all(18)
	s.set_content_margin_all(30)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 24
	p.add_theme_stylebox_override("panel", s)
	return p


static func slider() -> HSlider:
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.01
	sl.custom_minimum_size = Vector2(260, 28)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.14)
	track.set_corner_radius_all(4)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = ACCENT
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	for y in 24:
		for x in 24:
			var d := Vector2(x - 11.5, y - 11.5).length()
			if d <= 9.5:
				img.set_pixel(x, y, Color.WHITE if d < 7.5 else ACCENT)
	var tex := ImageTexture.create_from_image(img)
	sl.add_theme_icon_override("grabber", tex)
	sl.add_theme_icon_override("grabber_highlight", tex)
	sl.add_theme_icon_override("grabber_disabled", tex)
	return sl
