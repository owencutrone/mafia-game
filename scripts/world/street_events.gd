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
		"choices": (e.choices as Array).duplicate(true)}
	return true


static func hour_line(hour: float, rng: RandomNumberGenerator) -> String:
	var k := "morning" if hour >= 5 and hour < 11 else "day" if hour >= 11 and hour < 17 else "evening" if hour >= 17 and hour < 21 else "night"
	var lines: Array = data().get("by_hour", {}).get(k, [])
	return "" if lines.is_empty() else str(lines[rng.randi() % lines.size()])
