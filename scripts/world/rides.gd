class_name Rides
extends RefCounted
## Picks which cutscene plays for a trip or a key moment (content/cutscenes.json, played by Cutscene).
## Rides: a friend sometimes gives you the lift and you talk (conversations told in order, per person,
## with choices that change how they feel about you); otherwise a cab driver or the train supplies filler.
## State: Game.facts.rides = {person_id: conversations finished}, Game.facts.ride_day = {person_id: last day}.


static func data() -> Dictionary:
	return Game.content.get("cutscenes", {})


## A friend of your gang who is alive, has met you, still has a conversation to tell, and hasn't driven you today.
static func lift_candidates(game: Node) -> Array:
	var out: Array = []
	var done: Dictionary = game.facts.get("rides", {})
	var days: Dictionary = game.facts.get("ride_day", {})
	var talks: Dictionary = data().get("rides", {})
	for id: String in talks:
		if not game.people.has(id) or not game.people[id].alive or not game.people[id].met:
			continue
		if game.PEOPLE[id].faction != game.gang or int(game.people[id].rel) < -20:
			continue
		if int(done.get(id, 0)) >= talks[id].size() or int(days.get(id, -1)) == game.day:
			continue
		out.append(id)
	return out


## {"shots": Array, "who": person id or "", "kind": "lift"|"cab"|"transit"}
static func pick(game: Node, kind: String, rng: RandomNumberGenerator) -> Dictionary:
	var d := data()
	if kind == "transit":
		var t: Array = d.get("transit", [])
		return {"shots": t[rng.randi() % t.size()] if not t.is_empty() else [], "who": "", "kind": "transit"}
	var c := lift_candidates(game)
	if not c.is_empty() and rng.randf() < 0.6:
		var id: String = c[rng.randi() % c.size()]
		var n: int = int(game.facts.get("rides", {}).get(id, 0))
		var shots: Array = (d.rides[id][n] as Array).duplicate(true)
		var first: String = str(game.PEOPLE[id].name).split(" ")[0]
		shots.insert(1, {"say": "", "text": "A car slows beside you. It's %s. \"Going to {to}? Get in.\"" % first})
		return {"shots": shots, "who": id, "kind": "lift"}
	var cab: Array = d.get("cab", [])
	return {"shots": cab[rng.randi() % cab.size()] if not cab.is_empty() else [], "who": "", "kind": "cab"}


## Play a ride cutscene. Returns hours the scene says passed (0 if none); the caller moves the clock for the trip itself.
static func play_ride(game: Node, parent: Node, kind: String, to_name: String) -> Dictionary:
	var r := pick(game, kind, RandomNumberGenerator.new())
	if (r.shots as Array).is_empty():
		return {"skipped": true, "who": ""}
	var res: Dictionary = await Cutscene.play(parent, r.shots, {"to": to_name})
	if r.who != "" and not res.skipped:
		var done: Dictionary = game.facts.get_or_add("rides", {})
		done[r.who] = int(done.get(r.who, 0)) + 1
		game.facts.get_or_add("ride_day", {})[r.who] = game.day
	res["who"] = r.who
	return res


## A one-off scene from content moments[group][key], e.g. ("heist_start", "romano"). Plays at most once per `once` key.
static func play_moment(game: Node, parent: Node, group: String, key: String, once := "") -> bool:
	var shots: Array = data().get("moments", {}).get(group, {}).get(key, [])
	if shots.is_empty():
		return false
	if once != "":
		var seen: Dictionary = game.facts.get_or_add("scenes_seen", {})
		if seen.has(once):
			return false
		seen[once] = true
	await Cutscene.play(parent, shots)
	return true
