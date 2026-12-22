class_name StreetEvents
extends RefCounted
## Street vignettes in the city (data: content/perro/street_events.json). Picks one by district owner, hour and how that
## faction feels about you, and puts it in Game.facts.event_card (resolved by Director.resolve). city.gd only calls this
## once you have stopped, so it never interrupts driving. Ambient hour lines for the bark: hour_line().

const FILE := "res://content/perro/street_events.json"
const COOLDOWN_DAYS := 2 # the same vignette waits this many days
static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(FILE, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text()) if f else {}
		_data = d if d is Dictionary else {}
	return _data


static func _in_hours(h: float, w: Array) -> bool:
	return h >= float(w[0]) and h < float(w[1])


## Events that fit this place and time. faction "" = nobody's turf.
static func pool(game: Node, faction: String) -> Array:
	var out: Array = []
	var seen: Dictionary = game.facts.get("street_ev", {})
	for e: Dictionary in data().get("events", []):
		var fs: Array = e.get("factions", [])
		if not fs.is_empty() and not faction in fs:
			continue
		if not _in_hours(game.hour(), e.get("hours", [0, 24])):
			continue
		var rep := int(game.reps.get(faction, 0))
		if rep < int(e.get("min_rep", -100)) or rep > int(e.get("max_rep", 100)):
			continue
		if game.day - int(seen.get(e.id, -99)) < COOLDOWN_DAYS:
			continue
		out.append(e)
	return out


## Queue a vignette as the open event card. Returns false when nothing fits or a card is already open.
static func roll(game: Node, faction: String, district_key: String, rng: RandomNumberGenerator) -> bool:
	if game.facts.has("event_card"):
		return false
	var p := pool(game, faction)
	if p.is_empty():
		return false
	var e: Dictionary = p[rng.randi() % p.size()]
	var seen: Dictionary = game.facts.get("street_ev", {})
	seen[e.id] = game.day
	game.facts["street_ev"] = seen
	game.facts["gig_dist"] = district_key
	game.facts["event_card"] = {"id": "street_" + str(e.id), "title": e.title, "text": e.text, "tone": "calm", "rep": 0,
		"choices": _settle((e.choices as Array).duplicate(true), rng)}
	return true


## A choice with "odds" is a gamble: the dice are thrown now, and the win or lose result replaces it.
static func _settle(choices: Array, rng: RandomNumberGenerator) -> Array:
	for i in choices.size():
		var c: Dictionary = choices[i]
		if c.has("odds"):
			var r: Dictionary = c.win if rng.randf() < float(c.odds) else c.lose
			var out: Dictionary = {"label": c.label}
			out.merge(r)
			choices[i] = out
	return choices


## What the shop or door remembers about you: a line once you keep coming back ("" for the first visits).
static func shop_line(game: Node, place_id: String) -> String:
	var v: Dictionary = game.facts.get("place_visits", {})
	var n := int(v.get(place_id, 0)) + 1
	v[place_id] = n
	game.facts["place_visits"] = v
	var tiers: Array = data().get("regular_lines", {}).get("place", [])
	var line := ""
	for t: Dictionary in tiers:
		if n >= int(t.get("visits", 99)):
			line = str(t.text)
	return line


## A street regular who has seen you often: returns {text, cash} to append to the talk ("" when too new).
static func regular_perk(game: Node, id: String) -> Dictionary:
	var v: Dictionary = game.facts.get("street_count", {})
	var n := int(v.get(id, 0)) + 1
	v[id] = n
	game.facts["street_count"] = v
	var tiers: Array = data().get("regular_lines", {}).get("street", [])
	for t: Dictionary in tiers:
		if n == int(t.visits):
			return {"text": str(t.text), "cash": int(t.get("cash", 0))}
	return {}


## Share of the city's walkers out at this hour (0..1). Night streets are thin, lunch and the evening are full.
static func crowd(hour: float) -> float:
	if hour < 5.0: return 0.2
	if hour < 7.0: return 0.4
	if hour < 10.0: return 0.85 # the commute
	if hour < 15.0: return 1.0
	if hour < 20.0: return 0.9
	if hour < 23.0: return 0.55
	return 0.3


static func hour_line(hour: float, rng: RandomNumberGenerator) -> String:
	var k := "morning" if hour >= 5 and hour < 11 else "day" if hour >= 11 and hour < 17 else "evening" if hour >= 17 and hour < 21 else "night"
	var lines: Array = data().get("by_hour", {}).get(k, [])
	return "" if lines.is_empty() else str(lines[rng.randi() % lines.size()])
