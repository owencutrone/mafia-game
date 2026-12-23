extends Node
## Car-jacking rules in the real city scene: J works on civilian traffic only. A cop or gang car next to you is not a free sedan.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var tree := get_tree()
	Game.new_game("santoro", "wheelman")
	Game.facts.intro_seen = true
	Game.vehicle = ""
	tree.change_scene_to_file("res://scenes/city.tscn")
	for i in 10: await tree.process_frame
	var s = tree.current_scene
	var view = s.view
	view._life.parked.clear()
	var segs: Array = view._ai.segs
	var sg: Dictionary = segs[0]
	view._cars.clear()
	var at: float = maxf(sg.lo, 0.0) + 200.0
	var car := {"seg": sg, "h": sg.h, "line": sg.line, "at": at, "dir": 1.0, "lo": sg.lo, "hi": sg.hi, "speed": 0.0, "color": Color.RED, "kind": "sedan", "cop": true}
	view._cars.append(car)
	view.player_pos = TrafficAI.pos(car) + Vector2(10, 0)
	check(not s._near_traffic(), "a cop car next to you is not jackable")
	car.erase("cop")
	car["gang"] = true
	check(not s._near_traffic(), "a gang car next to you is not jackable")
	car.erase("gang")
	check(s._near_traffic(), "a civilian car next to you is jackable")
	var t: Dictionary = s._jack_target()
	check(t.kind == "sedan" and view._cars.is_empty(), "the jacked car leaves the street")
	print("JACK RULES ", "PASS" if fails == 0 else "FAIL")
	tree.quit(1 if fails > 0 else 0)
