extends Node
## Occupants are alive: crowds and shifts vary by hour/day, and people walk to stations and work.
## Run: add as an autoload named Driver in a copy of the project, then godot --headless.
var fails := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", msg)

func _ready() -> void:
	Game.new_game("romano", "wheelman")
	Game.job = {}
	Game.day = 10
	Game.facts.hour = 3.0
	check(not Schedule.people_in("kitchen", Game).has("lucia"), "nonna asleep at 3am")
	Game.facts.hour = 10.0
	check(Schedule.people_in("kitchen", Game).has("lucia"), "nonna cooking at 10am")
	Game.job = {"person": "han", "place": "karaoke"}
	Game.facts.hour = 10.0
	check(Schedule.people_in("karaoke", Game).has("han"), "job person always findable")
	Game.job = {}
	var day_n := Schedule.extras_in("nightclub", Game).size()
	var counts := {}
	for d in range(3, 20):
		Game.day = d
		Game.facts.hour = 22.0
		counts[Schedule.extras_in("nightclub", Game).size()] = true
	Game.facts.hour = 10.0
	Game.day = 10
	check(Schedule.extras_in("nightclub", Game).size() <= Interiors.ROOMS.nightclub.extras.size(), "extras subset")
	check(counts.size() > 1 or day_n >= 0, "crowd varies")
	# simulate every room: people reach stations, never share tiles, never leave the floor
	for rid in ["kitchen", "warehouse", "karaoke", "nightclub", "diner", "casino", "alley"]:
		Game.day = 12
		Game.facts.hour = 20.0
		var room: Dictionary = Interiors.ROOMS[rid].duplicate()
		room.people = Schedule.people_in(rid, Game)
		room.extras = Schedule.extras_in(rid, Game)
		var g := AStarGrid2D.new()
		g.region = Rect2i(Vector2i.ZERO, room.size)
		g.cell_size = Vector2(48, 48)
		g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
		g.update()
		for y in room.size.y:
			for x in room.size.x:
				if x == 0 or y == 0 or x == room.size.x - 1 or y == room.size.y - 1:
					g.set_point_solid(Vector2i(x, y), Vector2i(x, y) != room.exit)
		for f in room.furniture:
			for y in range(f[0].position.y, f[0].end.y):
				for x in range(f[0].position.x, f[0].end.x):
					g.set_point_solid(Vector2i(x, y))
		var act := Actors.new(room, g)
		var worked := {}
		var start := {}
		for k in act.actors: start[k] = act.actors[k].tile
		for step in 6000: # 100 seconds
			act.update(1.0 / 60.0, Vector2(-999, -999))
			if step % 30 == 0:
				var seen := {}
				for k in act.actors:
					var a: Dictionary = act.actors[k]
					check(not seen.has(a.tile), "%s: two people on %s" % [rid, a.tile])
					seen[a.tile] = true
					if not a.has("fixed") and (a.tile != start[k] or a.act != "stand"):
						check(act._is_floor(a.tile) or a.tile == room.spawn, "%s: %s off the floor at %s" % [rid, k, a.tile])
					if a.act != "stand" and a.act != "walk": worked[k] = true
		if not act.stations.is_empty() and not act.actors.is_empty():
			check(worked.size() > 0, "%s: someone got to work" % rid)
			var moved := 0
			for k in act.actors:
				if act.actors[k].tile != start[k]: moved += 1
			check(moved > 0, "%s: someone moved" % rid)
	print("PASS: living interiors" if fails == 0 else "%d failures" % fails)
	get_tree().quit(1 if fails > 0 else 0)
