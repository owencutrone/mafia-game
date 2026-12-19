class_name Pal
extends RefCounted
## Retro 70s palette picked by Owen (see /mnt/project-files/visuals/mafia/STYLE-PICK.md).
## Flat shapes, no outlines; raised things get a darker side (x0.55) and a soft drop shadow.

const GROUND := Color("7a6a3a")
const ROAD := Color("4a3f36")
const LINE := Color("e9c46a")
const WALK := Color("a8946a")
const GRASS := Color("6f8a3a")
const TREE := Color("3f6b2a")
const WATER := Color("2f5d6b")
const PIER := Color("8b6a45")
const BUILDINGS := [Color("e76f51"), Color("f4a261"), Color("2a9d8f"), Color("e9c46a"), Color("c9b79c"), Color("a8775a")]
const WALL := Color("3b2417")
const FLOOR := Color("a0522d")
const FURNITURE := Color("d4a24c")
const RED := Color("e76f51")
const PLAYER := Color("264653")
const SHADOW := Color(0, 0, 0, 0.17)
const INK := Color("f4ead5")


static func side(c: Color) -> Color:
	return Color(c.r * 0.55, c.g * 0.55, c.b * 0.55, c.a)


## A raised flat box: shadow, darker side below, then the top. h = how tall it looks.
static func box(ci: CanvasItem, r: Rect2, c: Color, h: float, shadow := true) -> void:
	if shadow:
		ci.draw_rect(Rect2(r.position + Vector2(8, 8 + h), r.size), SHADOW)
	ci.draw_rect(Rect2(r.position + Vector2(0, h), r.size), side(c))
	ci.draw_rect(r, c)


## A person seen from above: shadow, body, head, maybe a hat brim.
static func person(ci: CanvasItem, p: Vector2, suit: Color, skin: Color, hat: bool, s := 1.0, ring := Color(0, 0, 0, 0)) -> void:
	ci.draw_circle(p + Vector2(3, 5) * s, 11 * s, SHADOW)
	if ring.a > 0:
		ci.draw_arc(p, 15 * s, 0, TAU, 24, ring, 3 * s)
	ci.draw_circle(p + Vector2(0, 2) * s, 11 * s, side(suit))
	ci.draw_circle(p, 11 * s, suit)
	if hat:
		ci.draw_circle(p + Vector2(0, -2) * s, 8 * s, side(suit).darkened(0.3))
		ci.draw_circle(p + Vector2(0, -2) * s, 5.5 * s, side(suit).darkened(0.1))
	else:
		ci.draw_circle(p + Vector2(0, -2) * s, 6 * s, skin)
