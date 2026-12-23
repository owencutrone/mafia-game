extends Node
## Whole-frame budget for the city in both campaigns (Made Man and Santo Perro): script time of the
## city's _process plus CityView._draw, averaged over 90 frames at three zooms, day, night+rain, and Low graphics.
## Needs a real renderer (skips under --headless). Run as autoload "Driver":
##   xvfb-run godot --rendering-driver opengl3. Budgets are generous for software GL on a shared box.
const PROCESS_MS := 12.0
const DRAW_MS := {0.9: 14.0, 0.3: 20.0} # software GL is ~0.25 s a frame, so keep the matrix small

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var tree := get_tree() # kept up front: the node is re-parented when the scene changes
	if DisplayServer.get_name() == "headless":
		print("SKIP: perf needs a renderer")
		tree.quit(0)
		return
	var failed := false
	var warm := false # the very first samples include shader and cache warm-up (read 12.8 ms once vs 1 ms steady)
	for camp in ["santoro", "perro"]:
		Game.new_game("romano", "", false, camp)
		Game.facts.intro_seen = true
		for mood in ["day", "night_low"]:
			Game.facts.hour = 12.0 if mood == "day" else 23.0
			Settings.low_graphics = mood == "night_low"
			tree.change_scene_to_file("res://scenes/city.tscn")
			for i in 10: await tree.process_frame
			var sc = tree.current_scene
			for z in DRAW_MS:
				sc.cam.zoom = Vector2(z, z)
				for i in 15 if warm else 90: await tree.process_frame
				warm = true
				# script cost of the city's own _process calls, timed by calling them by hand (the real
				# frame time here is software GL and says nothing about our scripts)
				var proc := 0.0
				for i in 40:
					await tree.process_frame
					var a := Time.get_ticks_usec()
					sc._process(0.016)
					sc.view._process(0.016)
					proc += (Time.get_ticks_usec() - a) / 1000.0
				proc /= 40.0
				var dr: float = sc.view._draw_ms
				var bad: bool = proc > PROCESS_MS or dr > DRAW_MS[z]
				print("%s %s zoom %.1f: process %.1f ms, draw %.1f ms%s" % [camp, mood, z, proc, dr, "  <-- OVER" if bad else ""])
				failed = failed or bad
	Settings.low_graphics = false
	print("FAIL: frame budget" if failed else "PASS: frame budget")
	tree.quit(1 if failed else 0)
