extends Node
## Drives a car around the real city: random WASD-style steps, traffic crashes, park/valet. Never stuck, never off-road.
## Run as a Driver autoload in a copy of the project (Godot 4.8).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Settings.text_speed = 0
	Game.new_game("romano", "wheelman")
	Game.facts.intro_seen = true
	Game.vehicle = "muscle"
	Game.facts.garage = ["muscle"]
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	for i in 8: await get_tree().process_frame
	var city = get_tree().current_scene
	check(city.get("path") != null, "city loaded")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var dirs := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	var d: Vector2i = Vector2i.RIGHT
	var moved := 0
	var stuck := 0
	var last: Vector2 = city.view.player_pos
	for step in 600:
		# a driver holding a key: keep going straight, turn when blocked
		var here: Vector2i = city.view.tile_at(city.view.player_pos)
		check(city.city.is_road(here), "on a road at %s" % here)
		if city.path.is_empty():
			var tries := 0
			while not city.city.is_road(here + d) and tries < 6:
				d = dirs[rng.randi() % 4]
				tries += 1
			if city.city.is_road(here + d):
				city.path = [here + d]
				city.view.player_dir = Vector2(d)
			else:
				stuck += 1
		await get_tree().create_timer(0.05).timeout
		if city.view.player_pos.distance_to(last) > 1.0:
			moved += 1
		last = city.view.player_pos
	check(moved > 150, "car actually moved (%d)" % moved)
	check(stuck < 10, "never boxed in (%d)" % stuck)
	check(Cars.damage(Game, "muscle") <= 100.0, "damage in range")
	check(city._throttle >= 0.2, "throttle sane")
	# park, wander off, valet
	Game.vehicle = "muscle"
	var t: Vector2i = city.view.tile_at(city.view.player_pos)
	Cars.park(Game, t)
	city.view.player_pos = city.view.tile_center(t + Vector2i(1, 0)) if city.city.is_road(t + Vector2i(1, 0)) else city.view.player_pos
	check(Game.vehicle == "", "on foot while parked")
	Cars.unpark(Game, Vector2i(0, 0))
	check(Game.vehicle == "muscle", "valet returns the car from afar")
	print("DRIVING REAL CITY OK" if ok else "DRIVING REAL CITY FAILED")
	get_tree().quit(0 if ok else 1)
