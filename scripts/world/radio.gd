class_name Radio
extends RefCounted
## Car radio (R key while driving): four stations, a line every so often. The news station reads
## the real morning headlines (Game.facts.press) before its canned lines. State: Game.facts.radio = station index (-1 = off).

static func stations() -> Array:
	return Game.content.get("radio", {}).get("stations", [])

static func current(game: Node) -> int:
	return int(game.facts.get("radio", -1))

## Cycle off -> station 0 -> 1 -> ... -> off. Returns the text to show.
static func tune(game: Node) -> String:
	var s := stations()
	if s.is_empty():
		return ""
	var n := current(game) + 1
	if n >= s.size():
		n = -1
	game.facts["radio"] = n
	return "Radio off." if n < 0 else "Radio: %s" % s[n].name

## A line from the station you are on, "" if the radio is off. rng makes it testable.
static func line(game: Node, rng: RandomNumberGenerator) -> String:
	var i := current(game)
	var s := stations()
	if i < 0 or i >= s.size():
		return ""
	var st: Dictionary = s[i]
	var lines: Array = st.lines
	if st.id == "news":
		var press: Array = game.facts.get("press", [])
		if not press.is_empty() and rng.randf() < 0.6:
			return "%s: \"%s\"" % [st.name, press[rng.randi() % press.size()]]
	return "%s: \"%s\"" % [st.name, lines[rng.randi() % lines.size()]] if not lines.is_empty() else ""
