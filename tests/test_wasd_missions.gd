extends Node
## Missions on WASD driving: a ride-along ends the cop chase and parks your car state at the drop-off;
## the story waits while cops are on your tail. Driver autoload.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("jackson", "", false, "perro")
	Game.facts.intro_seen = true
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	await _frames(8)
	var s = get_tree().current_scene
	var city: City = s.city
	Game.vehicle = "sedan"
	var home: Vector2i = city.places["home"].door
	Game.player_tile = home
	s.view.player_pos = s.view.tile_center(home)
	await _frames(3)
	var md: MissionDriver = null
	for c in s.get_children():
		if c is MissionDriver:
			md = c
	check(md != null, "city has a mission driver")
	s._pursuit.stars = 2
	if md != null:
		await _frames(40)
		check(not md._free(), "story does not start while cops chase you")
	s._pursuit.reset()
	s._pursuit.stars = 2
	var to := "diner"
	await s.ride_along(to, "", [["d", "Hold on."]])
	check(s._pursuit.stars == 0, "a ride-along shakes the cops")
	check(s.view.player_pos.distance_to(s.view.tile_center(city.places[to].door)) < 2.0, "dropped at the door")
	check(Game.vehicle == "sedan", "your car is still yours after the ride")
	check(s._car.pos.distance_to(s.view.player_pos) < 2.0 and s._car.velocity_world.length() < 1.0, "car physics synced to the drop-off")
	await _frames(30)
	check(s.view.player_pos.distance_to(s.view.tile_center(city.places[to].door)) < 40.0, "car does not lurch after the ride")
	if md != null:
		await _frames(60)
		check(md._free() or not s.can_interrupt(), "story free again once stopped")
	print("PASS wasd missions" if fails == 0 else "FAILED wasd missions: %d" % fails)
	get_tree().quit()
