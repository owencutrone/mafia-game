class_name MenuStyle
extends RefCounted
## One look for the title screen, pause menu and settings: dark glass panels, thin light
## borders, brass text and a blood-red accent on hover.

const TEXT := Color("f4efe6")
const DIM := Color("b9b4aa")
const GOLD := Color("e9c46a") # brass
const ACCENT := Color("d63a2f") # mob red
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
	s.border_color = Color(border, border.a * 0.4)
	if left_accent > 0:
		s.border_width_left = 5
		s.border_color = ACCENT if bg != ACCENT else TEXT
	s.set_corner_radius_all(12)
	s.anti_aliasing = true
	s.set_content_margin_all(0)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	return s


## A wide menu button: ink slab with cream edge; goes mob red with a thick edge on hover.
static func button(text: String) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(340, 50)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_override("font", font(SERIF))
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.45))
	b.add_theme_stylebox_override("normal", _box(Retro.INK, TEXT))
	b.add_theme_stylebox_override("hover", _box(ACCENT, TEXT, 8))
	b.add_theme_stylebox_override("focus", _box(Retro.INK, GOLD, 8))
	b.add_theme_stylebox_override("pressed", _box(ACCENT.darkened(0.25), TEXT, 8))
	b.add_theme_stylebox_override("disabled", _box(Color(Retro.INK, 0.6), Color(TEXT, 0.25)))
	_hover_pop(b)
	return b


## Hover motion: the button grows a hair from its left edge and settles back on leave (quick, eased).
static func _hover_pop(b: Button) -> void:
	b.resized.connect(func(): b.pivot_offset = Vector2(0.0, b.size.y * 0.5))
	var go := func(to: float):
		if not b.is_inside_tree() or b.disabled:
			return
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(to, to), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	b.mouse_entered.connect(go.bind(1.035))
	b.mouse_exited.connect(go.bind(1.0))


static func panel() -> PanelContainer:
	var p := Slab.new(Color(0.07, 0.06, 0.06, 0.94), TEXT, 20, 26)
	p.radius = 24.0
	p.shadow = Vector2(12, 12)
	p.modulate.a = 0.0
	p.tree_entered.connect(func(): # panels ease in instead of popping
		var tw := p.create_tween()
		tw.tween_property(p, "modulate:a", 1.0, 0.14))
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
