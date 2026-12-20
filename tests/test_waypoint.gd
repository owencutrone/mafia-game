extends Node
## Objective and waypoint system: job target, route, ETA text, custom waypoint, fog of war, interior lines, arrows.
## Run as a Driver autoload (see README).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	var c := City.new()
	var nb := Territory.neighbors(c)
	var from: Vector2i = Game.player_tile
	# job target
	Game._set_job("See Sal", "Go.", "docks", "sal")
	var ts := Waypoint.targets(c, nb)
	check(ts.size() == 1 and ts[0].kind == "job" and ts[0].dest == c.places.docks.door, "job target is the docks door")
	var lines := Waypoint.city_lines(c, nb, from)
	check(lines.job.begins_with("▶ GO to Pier 9") and lines.job.contains("min"), "objective line: " + lines.job)
	check(Waypoint.route(c, from, ts[0].dest).size() > 1 or from == ts[0].dest, "route found")
	check(Waypoint.city_lines(c, nb, c.places.docks.door).job.contains("You're here"), "arrived line")
	# street person target
	Game._set_job("Meet Nicky", "x", "produce", "mateo")
	var st := Waypoint.targets(c, nb)
	check(Vector2i(st[0].marker) == City.STREET_PEOPLE.mateo, "street person marker")
	check(c.is_road(st[0].dest), "street person dest is a road")
	# custom waypoint
	Waypoint.set_custom(Vector2i(30, 20), "Somewhere")
	check(Waypoint.custom().tile == Vector2i(30, 20), "custom set")
	var t2 := Waypoint.targets(c, nb)
	check(t2.size() == 2 and t2[1].kind == "wp" and c.is_road(t2[1].dest), "custom target snaps to road")
	check(Waypoint.city_lines(c, nb, from).wp.begins_with("◆ Waypoint"), "waypoint line")
	var click := Waypoint.click_target(c, c.places.lucia.rect.position)
	check(click.name == c.places.lucia.name and click.tile == c.places.lucia.door, "click on a building snaps to the door")
	Waypoint.clear_custom()
	check(Waypoint.custom().is_empty(), "cleared")
	# fog: an unknown district gives no precise route
	Game.facts.known = []
	Game._set_job("Far", "x", "taqueria", "")
	var f := Waypoint.targets(c, nb)
	check(f[0].known == false, "unknown district is fuzzy")
	check(Waypoint.how_far(c, from, f[0]).ends_with("away"), "no route for unknown ground: " + Waypoint.how_far(c, from, f[0]))
	# save/load survives (JSON turns ints into floats)
	Waypoint.set_custom(Vector2i(12, 14), "Saved")
	var back: Dictionary = JSON.parse_string(JSON.stringify(Game.facts))
	Game.facts = back
	check(Waypoint.custom().tile == Vector2i(12, 14), "waypoint survives JSON")
	# edge arrows: on screen = none, off screen = on the margin
	var vp := Vector2(1280, 720)
	var m := Rect2(46, 150, 0, 0)
	check(WaypointArrows.edge_point(vp / 2.0, vp, m) == Vector2.INF, "on-screen target has no arrow")
	var e := WaypointArrows.edge_point(Vector2(5000, 360), vp, m)
	check(e.x > 1000 and e.x < vp.x and e.y >= 150 and e.y <= vp.y, "arrow sits on the right edge " + str(e))
	var e2 := WaypointArrows.edge_point(Vector2(-900, -900), vp, m)
	check(e2.x >= 46 and e2.y >= 150, "arrow top-left " + str(e2))
	# interior lines
	var room: Dictionary = Interiors.ROOMS.warehouse.duplicate()
	room.people = Schedule.people_in("warehouse", Game)
	Game._set_job("See Sal", "Go.", "docks", "sal")
	var rl := Waypoint.room_lines(room, Vector2(100, 100), func(_id: String): return Vector2(400, 100))
	check(rl.job.begins_with("▶ Talk to") or rl.job.contains("isn't here"), "room line: " + rl.job)
	Game._set_job("Elsewhere", "x", "lucia", "lucia")
	check(Waypoint.room_lines(room, Vector2.ZERO, func(_id: String): return Vector2.ZERO).job.contains("Head out"), "leave line")
	# the scenes build and draw
	Game.new_game("romano", "")
	var cs: Node = load("res://scenes/city.tscn").instantiate()
	add_child(cs)
	for i in 4:
		await get_tree().process_frame
	check(cs.waypoints.targets.size() >= 0 and cs.hud.arrows.provider.is_valid(), "city scene wired")
	cs._set_waypoint(Vector2i(40, 20))
	for i in 3:
		await get_tree().process_frame
	check(cs.waypoints.targets.any(func(x): return x.kind == "wp"), "scene waypoint appears")
	cs._set_waypoint(Vector2i(40, 20))
	check(Waypoint.custom().is_empty(), "same spot clears")
	cs.queue_free()
	await get_tree().process_frame
	Game.location = "warehouse"
	var isc: Node = load("res://scenes/interior.tscn").instantiate()
	add_child(isc)
	for i in 4:
		await get_tree().process_frame
	check(isc.hud.arrows.provider.is_valid(), "interior wired")
	print("WAYPOINT OK" if ok else "WAYPOINT FAILED")
	get_tree().quit()
