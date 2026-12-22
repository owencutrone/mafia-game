extends Node
## Perf probe (not a pass/fail test): loads the city and prints avg ms/frame and memory at several zooms.
## Run: Driver autoload in a repo copy, xvfb-run godot --rendering-driver opengl3 (needs a display).
func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	Game.new_game("romano", "wheelman")
	Game.facts.intro_seen = true
	Game.location = ""
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	for i in 10: await get_tree().process_frame
	var sc = get_tree().current_scene
	var cam: Camera2D = sc.cam
	print("mem MB static: %.0f  nodes: %d" % [OS.get_static_memory_usage() / 1048576.0, get_tree().get_node_count()])
	for z in [0.9, 0.5]:
		for hour in [12.0]:
			Game.facts.hour = hour
			cam.zoom = Vector2(z, z)
			for i in 8: await get_tree().process_frame
			var t0 := Time.get_ticks_usec()
			for i in 40: await get_tree().process_frame
			var ms := (Time.get_ticks_usec() - t0) / 60000.0
			print("zoom %.2f hour %02d: _draw script %.1f ms, draw calls %d" % [z, int(hour), sc.view._draw_ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("mem MB static after: %.0f" % [OS.get_static_memory_usage() / 1048576.0])
	get_tree().quit(0)
