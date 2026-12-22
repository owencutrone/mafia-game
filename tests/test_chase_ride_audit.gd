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
				c.cfg = cfg.duplicate()
				c.cfg.merge(r, true)
				c.story = true
				c.length = float(c.cfg.get("length", 40))
				c.rivals = int(c.cfg.get("rivals", 0))
				c.ambush = bool(c.cfg.get("ambush", false))
				c.msg = Label.new()
				c.rng.seed = 5
				var n := 0
				while not c.done and n < 6000:
					c.step(0.02, Vector2(sin(c.t * 1.3), 0.0), int(c.t) % 3 == 0)
					n += 1
				check(c.done, tag + ": chase ends %s" % str(r))
				for cp in c.cops:
					check(cp.pos.x > -50.0 and cp.pos.x < Chase.W + 50.0, tag + ": car stays near road")
	check(rides >= 3 and chases >= 4, "found the story rides and chases (%d rides, %d chases)" % [rides, chases])
	# a rival ambush car appears from above and shoves
	var a := Chase.new()
	a.rivals = 1
	a.ambush = true
	a.msg = Label.new()
	a.rng.seed = 9
	a._spawn = 9999.0
	a._rival_t = 0.0
	a.step(0.02, Vector2.ZERO)
	check(a.cops.size() == 1 and a.cops[0].rival and a.cops[0].pos.y < 0.0, "ambush car drops in from ahead")
	var hp0 := a.hp
	for i in 600:
		a.step(0.02, Vector2.ZERO)
		if a.hp < hp0:
			break
	check(a.hp < hp0, "rival car shoves you")
	print("CHASE RIDE AUDIT ", "PASS" if ok else "FAIL")
	get_tree().quit()
