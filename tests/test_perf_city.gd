extends Node
## Perf budget for the city map. Needs a real renderer: skips under --headless. Run with
## xvfb-run godot --rendering-driver opengl3 as autoload "Driver". The budget is script time of
## CityView._draw averaged over 60 frames (software GL / shared CI box, so it is generous).
const BUDGET_MS := {0.9: 14.0, 0.5: 20.0}
func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("SKIP: perf needs a renderer")
		get_tree().quit(0)
		return
	Game.new_game("romano", "wheelman")
	Game.facts.intro_seen = true
	Game.facts.hour = 12.0
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	for i in 10: await get_tree().process_frame
	var sc = get_tree().current_scene
	var failed := false
	for z in BUDGET_MS:
		sc.cam.zoom = Vector2(z, z)
		for i in 120: await get_tree().process_frame
		var ms: float = sc.view._draw_ms
		print("zoom %.2f: draw %.1f ms (budget %.0f)" % [z, ms, BUDGET_MS[z]])
		if ms > BUDGET_MS[z]:
			failed = true
	print("FAIL: city draw over budget" if failed else "PASS: city draw budget")
	get_tree().quit(1 if failed else 0)
