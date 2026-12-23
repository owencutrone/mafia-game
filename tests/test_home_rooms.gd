extends Node
## Home and story rooms ("art": "home"): door, kinds, spawn reachable, and every one actually draws
## (cached shell, lights, HomeArt, HomeWall) for a few frames in the real interior scene. Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("santoro", "")
	Game.facts["intro_seen"] = true
	var ids: Array = []
	for id in Interiors.ROOMS:
		if Interiors.ROOMS[id].get("art", "") in ["home", "biz"]:
			ids.append(id)
	check(ids.size() >= 70, "the shell is on at least 70 rooms")
	check("mansion" in ids and "beach_house" in ids, "mansion and beach house exist")
	for id in ids:
		var r: Dictionary = Interiors.ROOMS[id]
		var sz: Vector2i = r.size
		check(r.exit.y == sz.y - 1, "%s door in bottom wall" % id)
		var blocked := {}
		for f in r.furniture:
			var rc: Rect2i = f[0]
			check(Interiors.KINDS.has(f[1]), "%s kind %s has a look" % [id, f[1]])
			for y in range(rc.position.y, rc.end.y):
				for x in range(rc.position.x, rc.end.x):
					blocked[Vector2i(x, y)] = true
		check(not blocked.has(r.spawn), "%s spawn is free" % id)
		check(not blocked.has(r.exit - Vector2i(0, 1)), "%s tile in front of the door is free" % id)
		for hr in [9.0, 23.0]: # day and night
			Game.facts["hour"] = hr
			Game.location = id
			var s = load("res://scenes/interior.tscn").instantiate()
			add_child(s)
			for i in 4:
				await get_tree().process_frame
			check(s.view != null and s.view.home and s.view.shell != null, "%s uses the shell" % id)
			s.queue_free()
			await get_tree().process_frame
	print("OK" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
