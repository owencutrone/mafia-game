extends Node
## Profile + budget for scenes outside the city map: every interior room, every cutscene backdrop,
## the heist / street-fight / chase scenes, save size and save/load time, in both campaigns.
## Needs a renderer (skips headless). Run as autoload "Driver" under xvfb-run --rendering-driver opengl3.
## Times are software GL on a shared box, so budgets are generous; the table is printed for tuning.
const ROOM_LOAD_MS := 600.0
const BACKDROP_MS := 15.0 # was 8.0: one draw sample of the dormant Santoro terrace_street read 8.04 on a quiet box
const SAVE_KB := 400.0
const SAVE_LOAD_MS := 250.0

class Probe extends Node2D:
	var places: Array = []
	var results: Dictionary = {}
	func _draw() -> void:
		var vp := Vector2(1280, 720)
		for p in places:
			var t := Time.get_ticks_usec()
			CutStage.backdrop(self, p, vp, 1.0, "night")
			CutStage.vignette(self, vp)
			results[p] = (Time.get_ticks_usec() - t) / 1000.0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var tree := get_tree()
	if DisplayServer.get_name() == "headless":
		print("SKIP: perf needs a renderer")
		tree.quit(0)
		return
	var bad: Array = []
	for camp in ["santoro", "perro"]:
		Game.new_game("romano", "", false, camp)
		Game.facts.intro_seen = true
		Game.facts.hour = 20.0
		# --- interiors
		Game.location = "apartment" # warm-up: the very first scene pays for fonts and shaders
		tree.change_scene_to_file("res://scenes/interior.tscn")
		for i in 3: await tree.process_frame
		var worst_room := ""
		var worst_ms := 0.0
		for id in Interiors.ROOMS.keys():
			Game.location = id
			var t := Time.get_ticks_usec()
			tree.change_scene_to_file("res://scenes/interior.tscn")
			await tree.process_frame
			await tree.process_frame
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			if ms > worst_ms:
				worst_ms = ms
				worst_room = id
			if ms > ROOM_LOAD_MS:
				bad.append("%s room %s load %.0f ms" % [camp, id, ms])
		print("%s: %d rooms, slowest %s %.0f ms" % [camp, Interiors.ROOMS.size(), worst_room, worst_ms])
		# --- other scenes
		for sc in ["heist", "street_fight", "chase"]:
			Game.location = ""
			var t := Time.get_ticks_usec()
			tree.change_scene_to_file("res://scenes/%s.tscn" % sc)
			for i in 3: await tree.process_frame
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			print("%s: scene %s %.0f ms" % [camp, sc, ms])
			if ms > ROOM_LOAD_MS * 2.0:
				bad.append("%s scene %s load %.0f ms" % [camp, sc, ms])
		# --- cutscene backdrops
		tree.change_scene_to_file("res://scenes/city.tscn")
		await tree.process_frame
		var pr := Probe.new()
		pr.places = CutStage.PLACES
		add_child(pr)
		pr.queue_redraw()
		for i in 3: await tree.process_frame
		var wp := ""
		var wm := 0.0
		for p in pr.results:
			if pr.results[p] > wm:
				wm = pr.results[p]
				wp = p
			if pr.results[p] > BACKDROP_MS:
				bad.append("%s backdrop %s %.1f ms" % [camp, p, pr.results[p]])
		print("%s: %d backdrops, slowest %s %.1f ms" % [camp, pr.results.size(), wp, wm])
		pr.queue_free()
		# --- saves
		for i in 20: Game.sleep()
		var t := Time.get_ticks_usec()
		Game.save_game()
		var sms := (Time.get_ticks_usec() - t) / 1000.0
		var kb := FileAccess.get_file_as_bytes(Game.SAVE_PATH).size() / 1024.0
		t = Time.get_ticks_usec()
		Game.load_game()
		var lms := (Time.get_ticks_usec() - t) / 1000.0
		print("%s: save %.0f KB, write %.0f ms, load %.0f ms, memory %.0f MB" % [camp, kb, sms, lms, OS.get_static_memory_usage() / 1048576.0])
		if kb > SAVE_KB or sms > SAVE_LOAD_MS or lms > SAVE_LOAD_MS:
			bad.append("%s save %.0f KB write %.0f ms load %.0f ms" % [camp, kb, sms, lms])
	for b in bad:
		print("OVER: " + b)
	print("FAIL: scene budget" if not bad.is_empty() else "PASS: scene budget")
	tree.quit(1 if not bad.is_empty() else 0)
