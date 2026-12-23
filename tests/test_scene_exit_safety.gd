extends Node
## Regression (Chapter 3 hand-test): a text message or a city timer that lands as a scene is left (a story fight or chase opens)
## used to throw "get_tree() is null" errors (Phone._show_text, City._busy). Both must now quietly do nothing.
## Run: tools/run_tests.sh scene_exit_safety
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var ph := Phone.new()
	add_child(ph)
	remove_child(ph) # the scene is gone, the phone object lives a moment longer
	ph._show_text()
	await get_tree().process_frame
	var city: Node = load("res://scenes/city.tscn").instantiate()
	check(city._busy(), "a city outside the tree reports busy, never errors")
	city.free()
	ph.free()
	print("PASS: scene exit safety" if ok else "FAILED: scene exit safety")
	get_tree().quit(0 if ok else 1)
