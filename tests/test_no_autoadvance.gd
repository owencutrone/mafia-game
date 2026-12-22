extends Node
## Owen's rule: story text never leaves on its own. No cutscene/story step may carry a timer,
## and no UI script that shows story text may wait on a timeout.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func scan(shots: Array, where: String) -> void:
	for s: Dictionary in shots:
		for k in ["wait", "auto", "auto_advance", "duration", "delay", "linger", "seconds"]:
			check(not s.has(k), "%s: timed key '%s'" % [where, k])
		scan(s.get("reply", []), where + " reply")
		for o: Dictionary in s.get("ask", []):
			scan(o.get("reply", []), where + " ask")

func _ready() -> void:
	await get_tree().process_frame
	var d: Dictionary = Game.content.cutscenes
	for id: String in d.rides:
		for i in d.rides[id].size(): scan(d.rides[id][i], "ride " + id)
	for k in ["cab", "transit"]:
		for i in d[k].size(): scan(d[k][i], k)
	for g: String in d.moments:
		for k: String in d.moments[g]: scan(d.moments[g][k], k)
	for id: String in Game.content.story_scenes.scenes:
		for b: Dictionary in Game.content.story_scenes.scenes[id].beats:
			for k in ["wait", "auto", "duration", "delay", "linger"]:
				check(not b.has(k), "story %s: timed key %s" % [id, k])
	# code: story UI files must not wait on timers
	for f in ["cutscene", "intro_card", "chapter_card", "dialogue_box", "newspaper", "phone"]:
		var src := FileAccess.get_file_as_string("res://scripts/ui/%s.gd" % f)
		check(not src.contains("create_timer"), f + ".gd uses a timer")
		check(not (f in ["cutscene", "chapter_card"] and src.contains("_wait(")), f + ".gd has a timed wait")
	print("NOAUTO OK" if ok else "NOAUTO FAILED")
	get_tree().quit(0 if ok else 1)
