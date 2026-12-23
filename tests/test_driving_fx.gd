extends Node
## Driving sounds and smashable street props. Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	for f in ["engine_loop", "prop_cone", "prop_bin", "prop_fence", "tire_screech", "siren"]:
		check(ResourceLoader.exists("res://assets/audio/sfx/%s.ogg" % f), "sound exists: " + f)
	# engine and tyre loops start, follow speed, and clean up
	Audio.drive_update(0.1, 0.0, false)
	var low: float = Audio._engine.pitch_scale
	Audio.drive_update(1.0, 0.8, false)
	check(Audio._engine.pitch_scale > low + 0.5, "engine pitch rises with speed")
	for i in 20:
		Audio.drive_update(1.0, 1.0, false)
	check(Audio._tyres.volume_db > -30.0, "tyres audible when sliding")
	for i in 40:
		Audio.drive_update(0.5, 0.0, false)
	check(Audio._tyres.volume_db < -60.0, "tyres fade out when grip returns")
	Audio.drive_stop()
	check(Audio._engine == null and Audio._tyres == null, "loops removed on foot")
	# siren gets louder as the cop closes in
	Audio.siren_start()
	for i in 30:
		Audio.siren_distance(800.0)
	var far: float = Audio._siren.volume_db
	for i in 30:
		Audio.siren_distance(60.0)
	check(Audio._siren.volume_db > far + 10.0, "siren louder when close")
	Audio.siren_stop()
	Audio.siren_distance(10.0) # no siren: silent no-op
	for k in ["cone", "bin", "fence", "bogus"]:
		Audio.prop_smash(k, 100.0)
	# props
	var city := City.new()
	var props := StreetProps.build(city)
	check(props.size() > 20, "city has street props (%d)" % props.size())
	var p: Dictionary = props[0]
	check(StreetProps.smash(props, p.pos + Vector2(100, 100), Vector2(100, 0)).is_empty(), "no hit when far away")
	var hit := StreetProps.smash(props, p.pos, Vector2(200, 0))
	check(not hit.is_empty() and hit.state == 1, "car hits and launches a prop")
	check(StreetProps.smash([p], p.pos, Vector2(200, 0)).is_empty(), "a flying prop cannot be hit twice")
	var start: Vector2 = p.pos
	for i in 90:
		StreetProps.update(props, 0.016)
	check(p.state == 2 and p.pos != start, "prop flies off and disappears")
	for i in 600:
		StreetProps.update(props, 0.2)
	check(p.state == 0 and p.pos == p.home, "prop respawns at home")
	for pr in props:
		var t := Vector2i(int(pr.home.x / StreetProps.TS), int(pr.home.y / StreetProps.TS))
		if not city.is_road(t):
			check(false, "prop on a non-road tile %s" % t)
			break
	print("driving fx test done, ok=", ok)
	get_tree().quit(0 if ok else 1)
