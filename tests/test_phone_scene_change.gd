extends Node
## Regression (found by the chapter 2 hand-play bot): the phone rings, the scene changes in the same moment, and Phone._ring/_show_text
## finished with the phone out of the tree ("get_visible_rect on null" in Phone._place). Run: tools/run_tests.sh phone_scene_change
## A script error is what fails this test (the runner greps stderr).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.new_game("jackson", "", false, "perro")

	Game.send_call("tre", "Hey.")
	var p := Phone.new()
	add_child(p)
	await get_tree().process_frame
	p._ring()
	remove_child(p) # the scene changes while the first await is pending
	await get_tree().process_frame
	await get_tree().process_frame
	var q := Phone.new()
	add_child(q)
	await get_tree().process_frame
	q._show_text()
	remove_child(q)
	await get_tree().process_frame
	await get_tree().process_frame
	p.free()
	q.free()
	print("PHONE SCENE CHANGE TEST PASS")
	get_tree().quit(0)
