extends Node
## Roaming street scenes (scripts/world/world_scenes.gd): fit hour/cooldown, spawn on a road near you, open only when close
## and stopped, every choice of every scene resolves (cash, respect, heat, faction rep), nothing fires while driving.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	Game.new_game("romano", "wheelman")
	var city := City.new()
	var road := func(t: Vector2i) -> bool: return city.is_road(t)
	check(WorldScenes.SCENES.size() >= 12, "at least 12 scenes")
	var ids := {}
	for s: Dictionary in WorldScenes.SCENES:
		check(not ids.has(s.id), "unique id %s" % s.id)
		ids[s.id] = true
		check((s.choices as Array).size() >= 2, "%s has choices" % s.id)
		for c: Dictionary in s.choices:
			check(c.has("label") and (c.has("text") or c.has("win")), "%s choice complete" % s.id)
	# every hour has something to find
	for h in 24:
		Game.facts["hour"] = float(h)
		check(not WorldScenes.new().pool(Game, "D").is_empty(), "scene fits hour %d" % h)
	# time of day: robbery at night only, parade by day only
	Game.facts["hour"] = 3.0
	var ws := WorldScenes.new()
	check(ws.pool(Game, "D").any(func(s): return s.id == "store_robbery") and not ws.pool(Game, "D").any(func(s): return s.id == "parade"), "night has robberies, no parades")
	Game.facts["hour"] = 12.0
	check(ws.pool(Game, "D").any(func(s): return s.id == "parade") and not ws.pool(Game, "D").any(func(s): return s.id == "store_robbery"), "noon has parades, no robberies")
	# spawn near the player on a road
	var from := Vector2i(city.places.values()[0].door)
	Game.facts.erase("event_card")
	var spawned := false
	for i in 20:
		if ws.spawn(Game, city, from, rng, road):
			spawned = true
			break
	check(spawned and ws.is_active(), "scene spawns")
	var d := Vector2(ws.active.tile).distance_to(Vector2(from))
	check(d >= 3.0 and d <= WorldScenes.MAX_TILES + 1.0 and city.is_road(ws.active.tile), "on a road, near you (%.1f)" % d)
	check(not ws.spawn(Game, city, from, rng, road), "only one scene at a time")
	# nothing opens while you are moving or far away
	check(ws.tick(0.3, from, false) == "", "no card while driving")
	check(ws.tick(0.3, from + Vector2i(60, 0), true) == "", "no card when far")
	var near: Vector2i = ws.active.tile
	check(ws.tick(0.3, near, true) == "open", "opens when you stop beside it")
	var id: String = ws.active.def.id
	check(ws.open_card(Game, rng) and Game.facts.event_card.id == "scene_" + id and not ws.is_active(), "card opens")
	Game.facts.erase("event_card")
	# cooldown: same id not offered again the same day
	check(not ws.pool(Game, "D").any(func(s): return s.id == id), "cooldown")
	# it expires if ignored
	ws.active = {}
	Game.facts.erase("event_card")
	for i in 40:
		if ws.spawn(Game, city, from, rng, road):
			break
	check(ws.is_active(), "second scene")
	var gone := ""
	for i in 700:
		gone = ws.tick(0.3, from + Vector2i(80, 0), true)
		if gone != "":
			break
	check(gone == "gone" and not ws.is_active(), "expires when ignored")
	# bot: every choice of every scene resolves with the right consequences
	for s: Dictionary in WorldScenes.SCENES:
		for ci in (s.choices as Array).size():
			var w2 := WorldScenes.new()
			w2.active = {"def": s, "tile": from, "age": 0.0, "ttl": 100.0, "owner": "hernandez", "rival": "kim", "dkey": "X"}
			Game.facts.erase("event_card")
			Game.money = 500
			check(w2.open_card(Game, rng), "%s opens" % s.id)
			var card: Dictionary = Game.facts.event_card
			check(not str(card.text).contains("$") and not str(card.choices[ci].text).contains("$"), "%s no raw tokens" % s.id)
			var rp: Dictionary = Game.reps.duplicate()
			var line := Director.resolve(Game, ci)
			check(line != "" and not Game.facts.has("event_card"), "%s choice %d resolves" % [s.id, ci])
			Game.facts.erase("pending_job")
			for f in rp:
				check(int(Game.reps[f]) >= -100 and int(Game.reps[f]) <= 100, "rep in range")
	# a join-in robbery costs the district owner's trust and pleases the rival
	var rob := WorldScenes.by_id("store_robbery")
	var w3 := WorldScenes.new()
	w3.active = {"def": rob, "tile": from, "age": 0.0, "ttl": 100.0, "owner": "hernandez", "rival": "kim", "dkey": "X"}
	Game.facts.erase("event_card")
	Game.reps["hernandez"] = 0
	Game.reps["kim"] = 0
	w3.open_card(Game, rng)
	Director.resolve(Game, 1)
	check(Game.reps["hernandez"] < 0 and Game.reps["kim"] > 0, "joining in: owner angry (%d), rival pleased (%d)" % [Game.reps["hernandez"], Game.reps["kim"]])
	# a ride request hands a fare job to the city
	var w4 := WorldScenes.new()
	w4.active = {"def": WorldScenes.by_id("ride_request"), "tile": from, "age": 0.0, "ttl": 100.0, "owner": "", "rival": "kim", "dkey": "D"}
	Game.facts.erase("event_card")
	w4.open_card(Game, rng)
	Director.resolve(Game, 0)
	check(Game.facts.get("pending_job", "") == "fare", "ride request queues a fare")
	print("world scenes fails=", fails)
	get_tree().quit(1 if fails else 0)
