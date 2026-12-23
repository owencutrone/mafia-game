extends Node
## Audit of every chase and ride-along in the Santo Perro missions: drivers exist, destinations exist and are reachable by road,
## chase vehicles are known, and a rival/ambush chase can be survived or lost without stuck state. Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _walk(x: Variant, out: Array) -> void:
	if x is Dictionary:
		if x.get("do", "") in ["ride", "chase"]:
			out.append(x)
		for k in x:
			_walk(x[k], out)
	elif x is Array:
		for v in x:
			_walk(v, out)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("jackson", "", false, "perro")
	var city := City.new()
	var steps: Array = []
	for f in DirAccess.get_files_at("res://content/perro"):
		if f.begins_with("m") and f.ends_with(".json"):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/perro/" + f))
			var before := steps.size()
			_walk(d, steps)
			for i in range(before, steps.size()):
				steps[i]["_file"] = f
	var rides := 0
	var chases := 0
	for s in steps:
		var tag := "%s %s" % [s._file, s["do"]]
		if s["do"] == "ride":
			rides += 1
			var drv: String = str(s.get("driver", ""))
			check(drv == "" or Game.PEOPLE.has(drv), tag + ": driver '%s' exists" % drv)
			check(city.places.has(str(s.get("to", ""))), tag + ": destination exists")
			if city.places.has(str(s.get("to", ""))):
				var door: Vector2i = city.places[s.to].door
				for from_id in ["barbershop", "home"]:
					if city.places.has(from_id):
						var r: Array = city.road_path(city.places[from_id].door, door)
						check(r.size() >= 3, tag + ": road route from %s to %s (got %d)" % [from_id, s.to, r.size()])
			for ln in s.get("lines", []):
				check(ln is Array and ln.size() == 2 and ln[0] in ["d", "y"], tag + ": line shape")
		else:
			chases += 1
			var cfg: Dictionary = s.get("cfg", {})
			check(Chase.VEHICLES.has(str(cfg.get("vehicle", "sedan"))), tag + ": vehicle known")
			check(float(cfg.get("length", 40)) > 5.0, tag + ": length")
			for r in [{}, {"rivals": 2}, {"rivals": 2, "ambush": true}]:
				var c := Chase.new()
				var cc: Dictionary = cfg.duplicate()
				cc.merge(r, true)
				c.setup(cc)
				c.msg = Label.new()
				c.rng.seed = 5
				var n := 0
				while not c.done and n < 6000:
					c.step(0.02, Vector2(sin(c.t * 1.3), -0.5), int(c.t) % 3 == 0)
					n += 1
				check(c.done, tag + ": chase ends %s" % str(r))
				for cp in c.pu.cops:
					var tp: Vector2i = Pursuit.tile_of(cp.car.pos)
					check(tp.x > -3 and tp.y > -3 and tp.x < Chase.SIZE + 3 and tp.y < Chase.SIZE + 3, tag + ": cop stays in the arena")
	check(rides >= 3 and chases >= 4, "found the story rides and chases (%d rides, %d chases)" % [rides, chases])
	var g := Chase.new()
	g.setup({"rivals": 1, "cops": 0})
	var p := Chase.new()
	p.setup({"cops": 0})
	check(g.start_stars == p.start_stars + 1, "gang cars add a star")
	print("CHASE RIDE AUDIT ", "PASS" if ok else "FAIL")
	get_tree().quit()
