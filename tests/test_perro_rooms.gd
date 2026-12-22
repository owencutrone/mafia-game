extends Node
## Santo Perro rooms: shape, door, furniture kinds, people, and that no one is walled in.
## Run as a Driver autoload like test_building_bounds.gd.
const IDS := ["edie_kitchen", "lisa_flat", "pudge_garage", "rec_center", "bait_shop", "rooftop_terrace", "casa_calderon", "cistern_lobby", "cistern_floor", "cistern_vault", "locker_room", "butcher_shop", "burning_walkup", "sugar_mill", "bus_stop", "stadium_tunnel"]
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var cast: Array = Perro.cast_ids()
	for id in IDS:
		check(Interiors.ROOMS.has(id), "%s exists" % id)
		if not Interiors.ROOMS.has(id):
			continue
		var r: Dictionary = Interiors.ROOMS[id]
		var sz: Vector2i = r.size
		check(r.exit.y == sz.y - 1 and r.exit.x > 0 and r.exit.x < sz.x - 1, "%s door in bottom wall" % id)
		var blocked := {}
		for f in r.furniture:
			var rc: Rect2i = f[0]
			check(Interiors.KINDS.has(f[1]), "%s kind %s has a look" % [id, f[1]])
			check(Rect2i(1, 1, sz.x - 2, sz.y - 2).encloses(rc) or rc.position.y == 0, "%s %s inside the walls" % [id, f[1]])
			for y in range(rc.position.y, rc.end.y):
				for x in range(rc.position.x, rc.end.x):
					blocked[Vector2i(x, y)] = true
		check(not blocked.has(r.spawn), "%s spawn is free" % id)
		check(not blocked.has(r.exit - Vector2i(0, 1)), "%s tile in front of the door is free" % id)
		for pid in r.people:
			check(cast.has(pid), "%s person %s is in the perro cast" % [id, pid])
			check(not blocked.has(r.people[pid]), "%s %s not inside furniture" % [id, pid])
		# every free tile reachable from the spawn
		var seen := {r.spawn: true}
		var q: Array = [r.spawn]
		while not q.is_empty():
			var p: Vector2i = q.pop_back()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = p + d
				if n.x < 1 or n.y < 1 or n.x > sz.x - 2 or n.y > sz.y - 2 or blocked.has(n) or seen.has(n):
					continue
				seen[n] = true
				q.append(n)
		for pid in r.people:
			var pp: Vector2i = r.people[pid]
			check(seen.has(pp + Vector2i(0, 1)) or seen.has(pp + Vector2i(1, 0)) or seen.has(pp + Vector2i(-1, 0)) or seen.has(pp + Vector2i(0, -1)), "%s %s can be reached" % [id, pid])
		if r.has("heist"):
			for p in r.heist.player:
				check(seen.has(p), "%s heist start reachable" % id)
			check(seen.has(r.heist.loot) or seen.has(r.heist.loot + Vector2i(0, 1)), "%s loot reachable" % id)
	print("PERRO ROOMS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
