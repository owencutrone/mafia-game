extends Node
## Regression: Esc and clicks used on the gun range must not reach the city behind it (Esc opened the pause menu on top of the
## range result and a click also drove the car). Run: tools/run_tests.sh test_range_input
var ok := true
var leaked := 0


func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)


func _unhandled_input(e: InputEvent) -> void:
	if (e is InputEventKey and e.pressed) or (e is InputEventMouseButton and e.pressed):
		leaked += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.new_game("jackson", "", false, "perro")
	var g := RangeGame.new()
	g.stage = {"kind": "paper", "shots": 6}
	add_child(g)
	await get_tree().process_frame
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = true
	mb.position = Vector2(800, 330)
	get_viewport().push_input(mb)
	check(leaked == 0, "a click on the range reached the scene behind it")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	var got := []
	g.finished.connect(func(r): got.append(r))
	get_viewport().push_input(esc)
	check(leaked == 0, "Esc on the range reached the scene behind it (it opened the pause menu)")
	check(got.size() == 1, "Esc skips the lane")
	# a city that is no longer in the tree is "busy" instead of erroring (deferred story checks fire after you leave the map)
	var c: Node = load("res://scripts/city.gd").new()
	check(c._busy(), "a city outside the tree must report busy")
	c.free()
	# the place menu opens a frame later; if the map is gone by then it must not touch the viewport (runner fails on SCRIPT ERROR)
	var city: Node = load("res://scenes/city.tscn").instantiate()
	add_child(city)
	await get_tree().process_frame
	city._open_place("home")
	remove_child(city)
	await get_tree().process_frame
	await get_tree().process_frame
	city.free()
	print("PASS: range input" if ok else "FAILED: range input")
	get_tree().quit(0 if ok else 1)
