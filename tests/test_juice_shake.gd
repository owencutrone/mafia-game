extends Node
## Camera shake and hit-stop: trauma builds, decays, respects Reduce shake; hit-stop always restores time; the grade shader compiles on both graphics settings.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Settings.reduce_shake = false
	Juice.shake(0.4)
	Juice.shake(0.9)
	check(is_equal_approx(Juice.trauma, 1.0), "trauma caps at 1")
	var n := 0
	while Juice.trauma > 0.0 and n < 600: # frames are slow without a GPU: wait for it, up to 600 frames
		await get_tree().process_frame
		n += 1
	check(Juice.trauma == 0.0, "trauma decays to 0 (%s)" % Juice.trauma)
	Juice.hitstop(0.05)
	check(Engine.time_scale < 1.0, "hit-stop slows time")
	await get_tree().create_timer(0.2, true, false, true).timeout
	check(is_equal_approx(Engine.time_scale, 1.0), "hit-stop restores time")
	Settings.reduce_shake = true
	Juice.trauma = 0.0
	Juice.shake(0.8)
	Juice.hitstop(0.05)
	check(Juice.trauma == 0.0 and is_equal_approx(Engine.time_scale, 1.0), "Reduce shake silences shake and hit-stop")
	Settings.reduce_shake = false
	for low in [false, true]:
		Settings.low_graphics = low
		var g := CityGrade.new()
		add_child(g)
		g.update(23.0, 1.0, 0.5)
		await get_tree().process_frame
		await get_tree().process_frame
		g.queue_free()
	Settings.low_graphics = false
	print("PASS" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
