class_name Clock
extends RefCounted
## Time of day for mood. The hour lives in Game.facts.hour (saved with the game).
## night(h): 0 by day, 1 at night, with dusk and dawn ramps. tint(h): the colour of the dark.
## light(h): a multiply colour for interiors (CanvasModulate).

const DUSK := Color(0.55, 0.22, 0.05) # orange evening
const NIGHT := Color(0.06, 0.08, 0.25) # deep blue
const DAWN := Color(0.45, 0.2, 0.35) # pink morning


static func night(h: float) -> float:
	h = fposmod(h, 24.0)
	if h >= 6.5 and h < 17.0:
		return 0.0
	if h >= 17.0 and h < 20.5:
		return (h - 17.0) / 3.5
	if h >= 4.0 and h < 6.5:
		return 1.0 - (h - 4.0) / 2.5
	return 1.0


static func tint(h: float) -> Color:
	h = fposmod(h, 24.0)
	if h >= 12.0 and h < 20.5:
		return DUSK.lerp(NIGHT, clampf((h - 18.5) / 2.0, 0.0, 1.0))
	if h >= 3.0 and h < 12.0:
		return NIGHT.lerp(DAWN, clampf((h - 4.0) / 1.5, 0.0, 1.0))
	return NIGHT


static func light(h: float) -> Color:
	var n := night(h)
	var t := tint(h)
	return Color.WHITE.lerp(Color(0.35 + t.r, 0.4 + t.g * 0.8, 0.55 + t.b), n * 0.85)


static func label(h: float) -> String:
	h = fposmod(h, 24.0)
	var hh := int(h)
	var mm := int((h - hh) * 60.0) / 15 * 15
	return "%d:%02d %s" % [12 if hh % 12 == 0 else hh % 12, mm, "AM" if hh < 12 else "PM"]


static func is_dark(h: float) -> bool:
	return night(h) >= 0.8
