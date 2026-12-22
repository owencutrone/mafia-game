class_name PerroBarks
extends RefCounted
## Santo Perro street talk, the city remembers (data: content/perro/barks.json). Rules only.
## street(faction, rng): a district line, or what people have heard about how you play (Force/Finesse/Heart), a line tied
## to one choice or finished side mission, or the reputation sentence. gossip_for_talk(): one line for NPC small talk.

const FILE := "res://content/perro/barks.json"
const MIN_PICKS := 3 # styled answers before the street has a story about you
static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(FILE, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text()) if f else {}
		_data = d if d is Dictionary else {}
	return _data


static func picks() -> int:
	var n := 0
	for x in Missions.STYLES:
		n += int(Missions.st().style[x])
	return n


## What the city has heard about you: [] until you have a reputation worth repeating.
static func remembered() -> Array:
	var out: Array = []
	if picks() < MIN_PICKS:
		return out
	var best := str(Missions.flag("style"))
	out.append_array(data().get("remembers", {}).get(best, []))
	for f: Dictionary in data().get("flags", []):
		if Missions.passes(f.get("if", {})):
			out.append(f.text)
	return out


static func street(faction: String, district: String, rng: RandomNumberGenerator) -> String:
	var lines: Array = data().get("street", {}).get(faction if faction != "" else "neutral", data().get("street", {}).get("neutral", []))
	var roll := rng.randf()
	var mem := remembered()
	if roll < 0.35 and not mem.is_empty():
		return "%s: \"%s\"" % [district, mem[rng.randi() % mem.size()]]
	if roll < 0.5:
		var r := Missions.reputation()
		return "%s. %s" % [r.title, r.text]
	if lines.is_empty():
		return ""
	return "Overheard in %s: \"%s\"" % [district, lines[rng.randi() % lines.size()]]


## One remembered line for NPC small talk, [] when there is none yet.
static func gossip_for_talk() -> Array:
	var mem := remembered()
	return [] if mem.is_empty() else [mem.pick_random()]
