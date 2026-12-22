class_name Portrait
extends Control
## A simple drawn bust of a person (head, hair or hat, suit, tie) in their colors.
## Placeholder art in the Retro 70s style; swap for painted portraits later.

var person := "":
	set(v):
		person = v
		_update_art()
		queue_redraw()
var round_frame := false # true: draw inside a circle, for phone call cards
var mood := "neutral": # neutral, happy or angry; falls back to neutral if the file is missing
	set(v):
		mood = v
		_update_art()
var frame := Frame.NONE: # SPOTLIGHT: warm glow and rim-lit drop shadow (dialogue); POLAROID: taped photo (People board)
	set(v):
		frame = v
		_apply_frame()
		queue_redraw()

enum Frame { NONE, SPOTLIGHT, POLAROID }


var _art := TextureRect.new() # painted pixel art, when assets/portraits/<id>.png exists


func _init() -> void:
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # pixel-art portraits stay crisp
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	resized.connect(_fit_polaroid)


func _update_art() -> void:
	var path := "res://assets/portraits/%s_%s.png" % [person, mood]
	if not ResourceLoader.exists(path):
		path = "res://assets/portraits/%s.png" % person
	_art.texture = load(path) if person != "" and ResourceLoader.exists(path) else null
	_art.visible = _art.texture != null
	queue_redraw()


func _apply_frame() -> void:
	clip_contents = frame == Frame.POLAROID
	if frame == Frame.POLAROID:
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_art.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_fit_polaroid()
	else:
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_art.set_anchors_preset(Control.PRESET_FULL_RECT)


func _fit_polaroid() -> void:
	if frame != Frame.POLAROID:
		return
	var inner := Rect2(5, 5, size.x - 10, size.y - 20) # the photo area; the whole bust fits inside it
	var ah := inner.size.y
	var aw := ah * 96.0 / 128.0
	_art.position = Vector2(inner.position.x + (inner.size.x - aw) / 2.0, inner.position.y)
	_art.size = Vector2(aw, ah)


## Where the 96x128 bust sits inside this control (centered, integer-ish scale kept by the filter).
func _bust_rect() -> Rect2:
	var k := minf(size.x / 96.0, size.y / 128.0)
	var sz := Vector2(96, 128) * k
	return Rect2((size - sz) / 2.0, sz)


func _draw() -> void:
	if person == "" or (not Game.PEOPLE.has(person) and not _art.visible):
		return
	if _art.visible:
		if frame == Frame.SPOTLIGHT:
			var c := Vector2(size.x * 0.55, size.y * 0.42)
			for i in range(7): # soft warm spotlight behind the bust
				draw_circle(c, size.x * (0.62 - i * 0.07), Color(1.0, 0.7, 0.35, 0.05 + i * 0.012))
			var br := _bust_rect()
			draw_texture_rect(_art.texture, Rect2(br.position + Vector2(10, 8), br.size), false, Color(0, 0, 0, 0.45)) # drop shadow
		elif frame == Frame.POLAROID:
			draw_rect(Rect2(Vector2.ZERO, size), Color("f1e6c8"))
			draw_rect(Rect2(Vector2(5, 5), Vector2(size.x - 10, size.y - 20)), Color("8a6a4a"))
			draw_rect(Rect2(Vector2(5, 5), Vector2(size.x - 10, (size.y - 20) * 0.55)), Color("a8845a"))
			draw_rect(Rect2(Vector2(size.x / 2 - 18, -3), Vector2(36, 12)), Color(0.92, 0.85, 0.55, 0.75)) # tape
		if round_frame:
			draw_circle(size / 2, minf(size.x, size.y) / 2, Color("e9c46a"))
			draw_circle(size / 2, minf(size.x, size.y) / 2 - 3, Color("3b2417"))
		return
	var d: Dictionary = Game.PEOPLE[person]
	var suit := Color(d.suit)
	var skin := Color(d.skin)
	var w := size.x
	var h := size.y
	if round_frame:
		draw_circle(size / 2, minf(w, h) / 2, Color("e9c46a"))
		draw_circle(size / 2, minf(w, h) / 2 - 3, Color("3b2417"))
	var s := minf(w / 300.0, h / 420.0)
	var cx := w / 2
	var base := h
	if round_frame:
		base = h * 0.98
	# shoulders and suit
	var top := base - 190 * s
	var torso := PackedVector2Array([Vector2(cx - 140 * s, base), Vector2(cx - 120 * s, top + 30 * s),
		Vector2(cx - 50 * s, top), Vector2(cx + 50 * s, top), Vector2(cx + 120 * s, top + 30 * s), Vector2(cx + 140 * s, base)])
	draw_colored_polygon(torso, suit)
	# shirt, tie and lapels
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 34 * s, top), Vector2(cx + 34 * s, top), Vector2(cx, top + 110 * s)]), Color("f1ede4"))
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 9 * s, top + 6 * s), Vector2(cx + 9 * s, top + 6 * s), Vector2(cx + 7 * s, top + 100 * s), Vector2(cx, top + 112 * s), Vector2(cx - 7 * s, top + 100 * s)]), Color("e76f51").darkened(0.15))
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 50 * s, top), Vector2(cx - 30 * s, top), Vector2(cx - 4 * s, top + 120 * s), Vector2(cx - 30 * s, top + 70 * s)]), Pal.side(suit))
	draw_colored_polygon(PackedVector2Array([Vector2(cx + 50 * s, top), Vector2(cx + 30 * s, top), Vector2(cx + 4 * s, top + 120 * s), Vector2(cx + 30 * s, top + 70 * s)]), Pal.side(suit))
	# neck and head
	draw_rect(Rect2(cx - 22 * s, top - 30 * s, 44 * s, 36 * s), skin.darkened(0.12))
	var head := Vector2(cx, top - 85 * s)
	draw_circle(head + Vector2(0, 6 * s), 62 * s, skin.darkened(0.1))
	draw_circle(head, 62 * s, skin)
	var hair := Color("2a1d16") if person != "lucia" else Color("cfcac0")
	if d.hat:
		draw_rect(Rect2(head.x - 92 * s, head.y - 46 * s, 184 * s, 18 * s), Pal.side(suit).darkened(0.3))
		draw_rect(Rect2(head.x - 58 * s, head.y - 100 * s, 116 * s, 60 * s), Pal.side(suit).darkened(0.2))
		draw_rect(Rect2(head.x - 58 * s, head.y - 56 * s, 116 * s, 10 * s), Color("e76f51").darkened(0.2))
	else:
		if person in ["lucia", "rosa"]:
			draw_circle(head + Vector2(0, -60 * s), 24 * s, hair) # a bun
		draw_circle(head + Vector2(0, -8 * s), 64 * s, hair)
		draw_circle(head + Vector2(0, 14 * s), 56 * s, skin) # face below the hairline
	# face: eyes, brows, mouth
	for side_x in [-22, 22]:
		draw_circle(head + Vector2(side_x * s, 4 * s), 6 * s, Color("2a1d16"))
		draw_line(head + Vector2((side_x - 12) * s, -12 * s), head + Vector2((side_x + 12) * s, -14 * s), hair.darkened(0.2), 5 * s)
	draw_line(head + Vector2(-16 * s, 34 * s), head + Vector2(16 * s, 32 * s), skin.darkened(0.4), 4 * s)
	if person in ["sal", "paulie", "gabriel", "tal"]:
		draw_rect(Rect2(head.x - 24 * s, head.y + 20 * s, 48 * s, 8 * s), hair) # a moustache
