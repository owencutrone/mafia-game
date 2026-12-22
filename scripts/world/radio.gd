class_name Radio
extends RefCounted
## Car radio (R key while driving): a line from the station you are on every so often. The news station reads the real
## morning headlines (Game.facts.press) before its canned lines. State: Game.facts.radio = station index (-1 = off).
## In a Santo Perro game the five stations come from content/perro/radio.json (lines may be {text, if}), and each plays its loop
## (Audio.radio_station) while the radio is on.

static func stations() -> Array:
	if Game.is_perro():
		return Perro.load_json("radio").get("stations", [])
	return Game.content.get("radio", {}).get("stations", [])

static func current(game: Node) -> int:
	return int(game.facts.get("radio", -1))

## What the station calls itself right now (the static is nameless until the story reveals it).
static func name_of(st: Dictionary) -> String:
	var r: Dictionary = st.get("reveal", {})
	if not r.is_empty() and Missions.passes(r.get("if", {})):
		return str(r.get("name", st.name))
	return str(st.name)

## Cycle off -> station 0 -> 1 -> ... -> off. Returns the text to show.
static func tune(game: Node) -> String:
	var s := stations()
	if s.is_empty():
		return ""
	var n := current(game) + 1
	if n >= s.size():
		n = -1
	game.facts["radio"] = n
	Audio.radio_station("" if n < 0 else str(s[n].id))
	return "Radio off." if n < 0 else "Radio: %s" % name_of(s[n])

## A line from the station you are on, "" if the radio is off. rng makes it testable.
static func line(game: Node, rng: RandomNumberGenerator) -> String:
	var i := current(game)
	var s := stations()
	if i < 0 or i >= s.size():
		return ""
	var st: Dictionary = s[i]
	var nm := name_of(st)
	if (st.id == "news" or st.get("press", false)) and not game.facts.get("press", []).is_empty() and rng.randf() < 0.6:
		var press: Array = game.facts.get("press", [])
		return "%s: \"%s\"" % [nm, press[rng.randi() % press.size()]]
	if game.is_perro():
		if st.get("remembers", false) and rng.randf() < 0.3:
			var mem := PerroBarks.remembered()
			if not mem.is_empty():
				return "%s: \"A caller says: %s\"" % [nm, mem[rng.randi() % mem.size()]]
		if st.get("reputation", false) and rng.randf() < 0.2:
			var rep := Missions.reputation()
			return "%s: \"%s. %s\"" % [nm, rep.title, rep.text]
	var lines: Array = []
	for l in st.lines:
		if l is String:
			lines.append(l)
		elif not game.is_perro() or Missions.passes(l.get("if", {})):
			lines.append(l.text)
	return "%s: \"%s\"" % [nm, lines[rng.randi() % lines.size()]] if not lines.is_empty() else ""
