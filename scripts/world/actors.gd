class_name Actors
extends RefCounted
## Purposeful life inside a room. Every person and extra walks to a station (stove, bar, table,
## desk...) and does that job for a while, then heads to a different one. Nobody paces aimlessly:
## a move always has a destination and a reason. Logic only; interior_view.gd draws it.

const SPEED := 64.0
const TS := 48.0
const FACE_DOWN := 0
const FACE_UP := 1
const FACE_LEFT := 2
const FACE_RIGHT := 3

## furniture kind -> what someone does standing next to it
const USE := {"sink": "wash", "stove": "cook", "counter": "prep", "table": "eat", "long_table": "eat",
	"bar": "drink", "stage": "sing", "booth": "talk", "couch": "talk", "desk": "paperwork",
	"workbench": "work", "conveyor": "work", "machine": "work", "crates": "check", "shelf": "stock",
	"slots": "play", "pokertable": "play", "jukebox": "music", "dumpster": "smoke", "barrels": "smoke",
	"fence": "smoke", "safe": "count", "register": "count"}

var room: Dictionary
var astar: AStarGrid2D
var stations: Array = []        # {tile, act, face}
var actors: Dictionary = {}     # key ("p:id" or "e:3") -> state dict
var reserved: Dictionary = {}   # station tile -> key
var rng := RandomNumberGenerator.new()


func _init(room_data: Dictionary, grid: AStarGrid2D) -> void:
	room = room_data
	astar = grid
	rng.randomize()
	_find_stations()
	for id in room.people:
		_add("p:" + id, room.people[id])
	for i in room.extras.size():
		_add("e:%d" % i, room.extras[i][0])


func _add(key: String, tile: Vector2i) -> void:
	actors[key] = {"tile": tile, "pos": _center(tile), "face": FACE_DOWN, "path": [], "act": "stand",
		"t": rng.randf_range(1.0, 6.0), "station": null, "stepping": false, "wait": 0.0,
		"moving": false, "phase": rng.randf() * 6.0}
	astar.set_point_solid(tile, true)
	if not _is_floor(tile) and tile != room.spawn: # authored on furniture (a singer on the stage): stays and performs
		actors[key].fixed = true
		actors[key].t = INF
		for f in room.furniture:
			if (f[0] as Rect2i).has_point(tile) and USE.has(f[1]):
				actors[key].act = USE[f[1]]
				actors[key].face = FACE_DOWN


static func _center(t: Vector2i) -> Vector2:
	return Vector2(t) * TS + Vector2(TS, TS) / 2.0


func get_actor(key: String) -> Dictionary:
	return actors.get(key, {})


func _is_floor(t: Vector2i) -> bool:
	if t.x < 1 or t.y < 1 or t.x > room.size.x - 2 or t.y > room.size.y - 2:
		return false
	if t == room.exit or t == room.spawn:
		return false
	for f in room.furniture:
		if (f[0] as Rect2i).has_point(t):
			return false
	return true


func _find_stations() -> void:
	var seen := {}
	for f in room.furniture:
		if not USE.has(f[1]):
			continue
		var r: Rect2i = f[0]
		for y in range(r.position.y - 1, r.end.y + 1):
			for x in range(r.position.x - 1, r.end.x + 1):
				var t := Vector2i(x, y)
				var inside_x := x >= r.position.x and x < r.end.x
				var inside_y := y >= r.position.y and y < r.end.y
				if (inside_x == inside_y) or seen.has(t) or not _is_floor(t):
					continue # corners and the rect itself are not stations
				var face := FACE_DOWN
				if y < r.position.y: face = FACE_DOWN
				elif y >= r.end.y: face = FACE_UP
				elif x < r.position.x: face = FACE_RIGHT
				else: face = FACE_LEFT
				seen[t] = true
				stations.append({"tile": t, "act": USE[f[1]], "face": face})


## Advance everyone. `player` is the player's pixel position (people don't walk into you).
func update(delta: float, player: Vector2) -> void:
	for key in actors:
		var a: Dictionary = actors[key]
		if not a.path.is_empty():
			_walk(key, a, delta, player)
		else:
			a.moving = false
			a.t -= delta
			if a.t <= 0.0:
				_choose(key, a)


func _walk(key: String, a: Dictionary, delta: float, player: Vector2) -> void:
	var nxt: Vector2i = a.path[0]
	if not a.stepping:
		if astar.is_point_solid(nxt) or _center(nxt).distance_to(player) < 30.0:
			a.moving = false
			a.wait += delta
			if a.wait > 1.5: # blocked: work out a new route
				a.wait = 0.0
				a.path = _route(a, a.station.tile) if a.station != null else []
				if a.path.is_empty() and a.station != null:
					_release(key)
					a.station = null
					a.t = 2.0
			return
		astar.set_point_solid(nxt, true) # claim the tile we are stepping onto
		a.stepping = true
		a.wait = 0.0
	var to := _center(nxt)
	var d: Vector2 = to - a.pos
	if absf(d.x) > absf(d.y): a.face = FACE_RIGHT if d.x > 0 else FACE_LEFT
	elif d.y != 0.0: a.face = FACE_DOWN if d.y > 0 else FACE_UP
	a.pos = a.pos.move_toward(to, SPEED * delta)
	a.moving = true
	a.phase += delta * 9.0
	if a.pos.distance_to(to) < 0.5:
		astar.set_point_solid(a.tile, false)
		a.tile = nxt
		a.path.pop_front()
		a.stepping = false
		_sync(key, a)
		if a.path.is_empty():
			a.moving = false
			if a.station != null:
				a.act = a.station.act
				a.face = a.station.face
				a.t = rng.randf_range(9.0, 20.0)


func _sync(key: String, a: Dictionary) -> void:
	if key.begins_with("p:"):
		room.people[key.substr(2)] = a.tile
	else:
		room.extras[int(key.substr(2))][0] = a.tile


func _release(key: String) -> void:
	for t in reserved.keys():
		if reserved[t] == key:
			reserved.erase(t)


func _route(a: Dictionary, goal: Vector2i) -> Array:
	astar.set_point_solid(a.tile, false)
	var was_solid := astar.is_point_solid(goal)
	if was_solid and goal != a.tile:
		astar.set_point_solid(a.tile, true)
		return []
	var ids := astar.get_id_path(a.tile, goal)
	astar.set_point_solid(a.tile, true)
	var out: Array = []
	for i in range(1, ids.size()):
		out.append(ids[i])
	return out


## Pick the next job: a different station than the one just done (or, now and then, stand
## around chatting at the spot where they started). Always a real place with a real task.
func _choose(key: String, a: Dictionary) -> void:
	_release(key)
	var options: Array = []
	for s in stations:
		if s.tile == a.tile or reserved.has(s.tile) or s == a.station:
			continue
		if astar.is_point_solid(s.tile):
			continue
		options.append(s)
	if options.is_empty():
		a.t = rng.randf_range(4.0, 8.0)
		return
	var pick: Dictionary = options[rng.randi() % options.size()]
	var path := _route(a, pick.tile)
	if path.is_empty():
		a.t = rng.randf_range(3.0, 6.0)
		return
	reserved[pick.tile] = key
	a.station = pick
	a.path = path
	a.act = "walk"
