class_name Fares
extends RefCounted
## Taxi fares and car tails on the real map. A fare flags you down (a street card), you drive them to a real place
## before the deadline for the fee and a tip. A tail marks a car on the map (your waypoint follows it): keep within
## range through its stops. Rules only; city.gd drives them (taxi_tick / tail_tick). State: facts.fare, facts.tail.
## Time is Game.day * 24 + Game.hour() ("now"). Cards come from StreetEvents (kind "fare"/"tail" choices, key "job").

const PAX := ["A bride in a hurry", "A priest with a heavy bag", "A chef with a soup pot", "A tourist with three maps", "A nurse, end of shift", "A kid late for school", "A man with a cake box"]
const RATE := 4.0 # $ per tile
const TIP := 0.5 # on-time bonus share
const PER_TILE_H := 0.03 # game hours per tile driven (city.gd pass_time)
const RANGE := 9.0 # tiles you may fall behind a tailed car
const GRACE := 25.0 # seconds out of range before you lose it
const STOP_SECS := 12.0 # the tailed car waits this long at each stop
const SPEED := 6.0 # tiles per second of the tailed car


static func now(game: Node) -> float:
	return float(game.day) * 24.0 + game.hour()


## Pick a destination 14..45 tiles away. Returns {} when the map offers none.
static func pick_place(city: City, from: Vector2i, rng: RandomNumberGenerator, exclude := "") -> Dictionary:
	var ids: Array = []
	for span in [[14.0, 45.0], [8.0, 80.0], [3.0, 200.0]]: # widen the search so a job always finds somewhere to go
		for id in city.places:
			var d := Vector2(city.places[id].door).distance_to(Vector2(from))
			if d >= span[0] and d <= span[1] and str(id) != exclude:
				ids.append(id)
		if not ids.is_empty():
			break
	if ids.is_empty():
		return {}
	ids.sort()
	var id: String = ids[rng.randi() % ids.size()]
	return {"id": id, "name": city.places[id].name, "tile": city.places[id].door}


## Start a fare. Returns the offer text, or "" when there is nowhere to go or a job is already running.
static func start_fare(game: Node, city: City, from: Vector2i, rng: RandomNumberGenerator) -> String:
	if game.facts.has("fare") or game.facts.has("tail"):
		return ""
	var dest := pick_place(city, from, rng)
	if dest.is_empty():
		return ""
	var dist := Vector2(dest.tile).distance_to(Vector2(from))
	var f := {"pax": PAX[rng.randi() % PAX.size()], "to": dest.id, "name": dest.name, "tile": [dest.tile.x, dest.tile.y],
		"fee": roundi(dist * RATE), "deadline": now(game) + dist * PER_TILE_H * 1.5 + 0.35}
	game.facts["fare"] = f
	return "%s needs to get to %s. $%d, and there is a tip if you are quick." % [f.pax, f.name, f.fee]


static func fare_done(game: Node, at_tile: Vector2) -> String:
	## Call when you reach the fare's place. Pays and clears. "" if no fare or not there yet.
	var f: Dictionary = game.facts.get("fare", {})
	if f.is_empty() or at_tile.distance_to(Vector2(f.tile[0], f.tile[1])) > 2.0:
		return ""
	game.facts.erase("fare")
	var late: bool = now(game) > float(f.deadline)
	var pay: int = int(f.fee) / 2 if late else roundi(float(f.fee) * (1.0 + TIP))
	game._gain(pay, 0 if late else 1, "Fare")
	return "%s gets out at %s. %s $%d." % [f.pax, f.name, "Late, and they say so. Half fare:" if late else "On time, and a tip:", pay]


## A fare whose deadline is an hour gone leaves without paying. Returns the line or "".
static func fare_expire(game: Node) -> String:
	var f: Dictionary = game.facts.get("fare", {})
	if f.is_empty() or now(game) < float(f.deadline) + 1.0:
		return ""
	game.facts.erase("fare")
	return "%s gave up and took the bus. No fare." % f.pax


## Start a tail: a car with 2 stops. Returns the line or "".
static func start_tail(game: Node, city: City, from: Vector2i, rng: RandomNumberGenerator) -> String:
	if game.facts.has("fare") or game.facts.has("tail"):
		return ""
	var a := pick_place(city, from, rng)
	if a.is_empty():
		return ""
	var b := pick_place(city, a.tile, rng, a.id)
	if b.is_empty():
		return ""
	var near := Vector2(a.tile)
	game.facts["tail"] = {"stops": [[a.tile.x, a.tile.y, a.name], [b.tile.x, b.tile.y, b.name]], "i": 0, "pos": [near.x - 10.0, near.y], "wait": 0.0, "lost": 0.0, "pay": 260}
	return "A grey sedan pulls out near %s. Your waypoint now follows it. Stay within %d tiles." % [a.name, int(RANGE)]


## Advance the tailed car. Returns {} while running, or {"done": bool, "line": String} when it ends. Updates "pos".
static func tail_tick(game: Node, player: Vector2, delta: float) -> Dictionary:
	var t: Dictionary = game.facts.get("tail", {})
	if t.is_empty():
		return {}
	var pos := Vector2(t.pos[0], t.pos[1])
	var stop: Array = t.stops[int(t.i)]
	var goal := Vector2(stop[0], stop[1])
	if float(t.wait) > 0.0:
		t.wait = float(t.wait) - delta
		if float(t.wait) <= 0.0:
			t.i = int(t.i) + 1
			if int(t.i) >= t.stops.size():
				game.facts.erase("tail")
				game._gain(int(t.pay), 2, "Tail")
				return {"done": true, "line": "It parks at %s. The man gets out and meets someone you recognize. You have your answer, and $%d." % [stop[2], int(t.pay)]}
	else:
		pos = pos.move_toward(goal, SPEED * delta)
		if pos.distance_to(goal) < 0.5:
			t.wait = STOP_SECS
	t.pos = [pos.x, pos.y]
	if player.distance_to(pos) > RANGE:
		t.lost = float(t.lost) + delta
		if float(t.lost) > GRACE:
			game.facts.erase("tail")
			return {"done": false, "line": "You lost the grey sedan. Somebody honks. It is not him."}
	else:
		t.lost = maxf(0.0, float(t.lost) - delta)
	return {}
