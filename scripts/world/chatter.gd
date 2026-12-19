class_name Chatter
extends RefCounted
## Varied, reactive small talk from the writer's content/npcs.json.
## react(): a line about something recent they care about (a death, a big job).
## idle(): greeting by how they feel about you, or gossip about someone else,
## never the same line twice in a row. State lives in game.facts.chatter (saved).

const RECENT_DAYS := 5
const LATER_CHANCE := 0.3          # after the first time, an old event comes back 30% of visits
const EVENTS := ["death", "betrayal", "favor_repaid", "job_botched", "big_win"]

static var _npcs: Dictionary = {}


static func npcs() -> Dictionary:
	if _npcs.is_empty():
		var f := FileAccess.open("res://content/npcs.json", FileAccess.READ)
		if f:
			_npcs = JSON.parse_string(f.get_as_text())
	return _npcs

static func _state(game) -> Dictionary:
	if not game.facts.has("chatter"):
		game.facts["chatter"] = {"last": {}, "events": [], "told": {}}
	return game.facts["chatter"]

## Record something people will talk about. type: one of EVENTS. who: person id.
static func note(game, type: String, who: String) -> void:
	_state(game)["events"].append({"type": type, "who": who, "day": game.day})

## Picks up deaths the story or crew caused since we last looked.
static func _scan_deaths(game) -> void:
	var st := _state(game)
	var known := {}
	for e in st["events"]:
		if e["type"] == "death":
			known[e["who"]] = true
	for id in game.people:
		if not game.people[id].alive and not known.has(id):
			note(game, "death", id)

## Does this person care about what happened to `who`?
static func _cares(game, id: String, who: String) -> bool:
	if id == who or not game.PEOPLE.has(who):
		return false
	var f: String = game.PEOPLE[id].get("faction", "")
	var fw: String = game.PEOPLE[who].get("faction", "")
	return (f != "" and f == fw) or fw == "" or who == "nicky"   # street folk know everyone

static func _tone(rel: int) -> String:
	if rel >= 30: return "warm"
	if rel <= -10: return "tense"
	return "grim"

static func _callback(id: String, type: String, rel: int) -> String:
	var lines: Dictionary = npcs().get(id, {}).get("callbacks", {}).get(type, {})
	if lines.is_empty():
		lines = npcs().get("_default", {}).get("callbacks", {}).get(type, {})
	if lines.is_empty():
		return ""
	var want := _tone(rel)
	if lines.has(want): return lines[want]
	if type != "death" and lines.has("funny"): return lines["funny"]   # never joke about a death
	return lines.values()[0]

## A line about a recent event this person cares about, or "".
## First mention of each event is guaranteed; later ones come back 30% of the time.
static func react(id: String, game, rng: RandomNumberGenerator = null) -> String:
	_scan_deaths(game)
	var st := _state(game)
	var told: Array = st["told"].get(id, [])
	var rel: int = game.people[id].rel
	var best := {}
	for i in range(st["events"].size() - 1, -1, -1):   # newest first
		var e: Dictionary = st["events"][i]
		if not _cares(game, id, e["who"]):
			continue
		var key := "%s:%s:%d" % [e["type"], e["who"], e["day"]]
		if not key in told and game.day - e["day"] <= RECENT_DAYS:
			best = e
			told.append(key)
			break
		if best.is_empty() and e["type"] == "death":   # deaths are remembered for good
			var roll := rng.randf() if rng else randf()
			if roll < LATER_CHANCE:
				best = e
	st["told"][id] = told
	if best.is_empty():
		return ""
	return _callback(id, best["type"], rel).replace("{name}", game.person_name(best["who"]))

## Everyday line: a greeting matching how they feel about you, or a rumor about
## someone else they know. Never repeats the last line said by this person.
static func idle(id: String, game, rng: RandomNumberGenerator = null) -> String:
	var data: Dictionary = npcs()
	var rel: int = game.people[id].rel
	var band := "low" if rel < 10 else ("mid" if rel < 40 else "high")
	var pool: Array = data.get(id, {}).get("greeting", {}).get(band, []).duplicate()
	pool.append_array(pool)   # greetings twice as likely as gossip
	for other in data:
		if other != id and not other.begins_with("_") and game.people.has(other) and _cares(game, id, other):
			pool.append_array(data[other].get("rumors", []))
	if pool.is_empty():
		return ""
	var st := _state(game)
	var last: String = st["last"].get(id, "")
	var pick := last
	for _i in 8:
		pick = pool[(rng.randi() if rng else randi()) % pool.size()]
		if pick != last:
			break
	st["last"][id] = pick
	return pick
