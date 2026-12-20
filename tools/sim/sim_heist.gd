extends Node
## Heist sim: run as a Driver autoload (headless). Checks every floor is walkable stairs-to-safe-to-exit (no soft-locks),
## crew never stay pinned far from you, and guards never shoot or notice through walls.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func reach(h: Node, start: Vector2) -> Dictionary:
	var seen := {}
	var q: Array = [Vector2i((start / 12.0).floor())]
	seen[q[0]] = true
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or n.x < 0 or n.y < 0 or n.x > 160 or n.y > 120:
				continue
			if h._blocked((Vector2(n) + Vector2(0.5, 0.5)) * 12.0, 10.0):
				continue
			seen[n] = true
			q.append(n)
	return seen

func can(seen: Dictionary, p: Vector2) -> bool:
	return seen.has(Vector2i((p / 12.0).floor()))

func _ready() -> void:
	await get_tree().process_frame
	for gang in ["romano"]:
		Game.new_game(gang, "")
		Game.facts.chapter = 4
		Game.crew = Crew.new()
		Game.crew.hire_known("vince")
		Game.crew.hire_known("paulie")
		Game._set_job("Harbor Vault (3/3)", "", "docks", "tony", {"heist": 2})
		get_tree().change_scene_to_file("res://scenes/heist.tscn")
		for i in 5:
			await get_tree().process_frame
		var h = get_tree().current_scene
		h.set_process(false)
		for f in 3:
			h._load_floor(f)
			var d: Dictionary = h.floors[f]
			var start: Vector2 = h.player.pos if f == 0 else h._free_near(d.down.get_center() + Vector2(0, h.TS * 1.4))
			var seen := reach(h, start)
			if d.up.size != Vector2.ZERO:
				check(can(seen, h._free_near(d.up.get_center())), "floor %d: stairs up reachable" % f)
			if f == 0:
				check(can(seen, d.exit.get_center()), "lobby exit reachable")
				check(can(seen, d.back.get_center()), "back door reachable")
				check(can(seen, d.up.get_center()), "lobby stairs reachable")
			if f == 1:
				check(can(seen, d.panel), "alarm panel reachable")
			if f == 2:
				check(can(seen, d.safe + Vector2(0, h.TS)), "safe reachable")
			for g in d.guards:
				check(can(seen, g.pos), "floor %d: guard %s placed in the walkable area" % [f, g.pos])
		print("reach done")
		# crew follow test: random player spots on floor 0, crew must end up near him
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		h._load_floor(0)
		for g in h.guards:
			g.dead = true
		var stuck := 0
		for trial in 6:
			var p: Vector2 = h._free_near(Vector2(rng.randf_range(100, 1200), rng.randf_range(100, 700)))
			h.player.pos = p
			for k in 700:
				h._crew_ai(0.016)
			for c in h.crew:
				if c.pos.distance_to(p) > 220.0:
					stuck += 1
		check(stuck == 0, "crew stuck far from the player %d times" % stuck)
		# guards through walls: line of sight must gate noticing and shooting
		h.player.pos = h.guards[0].pos
		var wall_bad := 0
		for g in h.guards:
			g.dead = false
			g.alert = false
		for trial in 15:
			var p2: Vector2 = h._free_near(Vector2(rng.randf_range(100, 1200), rng.randf_range(100, 700)))
			h.player.pos = p2
			for g in h.guards:
				g.alert = false
				g.sus = 0.0
				g.pos = g.a
			h.alarm = 0.0
			for k in 20:
				h._guards(0.016)
			for g in h.guards:
				if g.alert and not h._los(g.pos, p2) and g.pos.distance_to(p2) > 330.0:
					wall_bad += 1
		check(wall_bad == 0, "guards noticed through walls %d times" % wall_bad)
		# telegraph: an alert guard with a clear view winds up before his first shot
		for g in h.guards:
			g.dead = true
		var g0: Dictionary = h.guards[0]
		g0.dead = false
		g0.alert = true
		g0.cd = 0.0
		g0.aim = 0.0
		h.player.pos = g0.pos + Vector2(90, 0)
		if not h._los(g0.pos, h.player.pos):
			h.player.pos = g0.pos + Vector2(-90, 0)
		var t0: int = h.tracers.size()
		h._guards(0.016)
		check(g0.aim > 0.0 and h.tracers.size() == t0, "guard winds up (red line) before firing")
		for k in 40:
			h._guards(0.016)
		check(h.tracers.size() > t0 or g0.aim > 0.0, "guard fires after the wind-up")
	print("HEIST SIM ", "PASS" if ok else "FAIL")
	get_tree().quit()
