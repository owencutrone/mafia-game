extends Node
## Rocco's story scenes: every scene is wired to a story beat, converts to valid shots, plays headless, plays once,
## skipping is safe, and the due-scene picker follows the story. Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Settings.text_speed = 0
	Game.new_game("romano", "wheelman")
	var all: Dictionary = StoryScenes.scenes()
	check(all.size() >= 29, "scenes loaded: %d" % all.size())
	for id: String in all:
		check(id in StoryScenes.ORDER, "scene wired into ORDER: " + id)
	for id: String in StoryScenes.ORDER:
		check(all.has(id), "ORDER id exists: " + id)
	for id: String in StoryScenes.HOOKED:
		check(id in StoryScenes.ORDER, "hooked id in ORDER: " + id)
	Game.facts.card_shown = 1
	check(StoryScenes.next() == "", "the dish pit replays the kitchen talk, so nothing plays at story 0: " + StoryScenes.next())
	for id: String in StoryScenes.ORDER:
		for s: Dictionary in StoryScenes.shots(id):
			if s.has("say"):
				check(s.say == "" or s.say == "you" or Game.PEOPLE.has(s.say), "%s: speaker %s" % [id, s.say])
			for pid: String in s.get("cast", []):
				check(Game.PEOPLE.has(pid), "%s: cast %s" % [id, pid])
		var holder := {}
		var f := func(): holder.ok = await StoryScenes.play(self, id)
		f.call()
		await _drive()
		check(holder.get("ok", false), "plays: " + id + " gun=" + str(Game.facts.get("first_gun")) + " seen=" + str(StoryScenes.seen(id)))
		check(StoryScenes.seen(id), "marked seen: " + id)
		var again: bool = await StoryScenes.play(self, id)
		check(not again, "plays once: " + id)
	check(StoryScenes.next() == "", "nothing left to play")
	Game.facts.scenes_seen.erase("story_c1_dish_pit")
	var rel0: int = Game.people.lucia.rel
	var h2 := {}
	var g := func(): h2.ok = await StoryScenes.play(self, "c1_dish_pit")
	g.call()
	for i in 3:
		await get_tree().process_frame
	get_tree().get_first_node_in_group("cutscene").skip()
	var until := Time.get_ticks_msec() + 4000 # fade-out is a timed tween: wait in real time
	while not h2.has("ok") and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	check(h2.get("ok", false) and StoryScenes.seen("c1_dish_pit"), "skipped scene counts as seen")
	check(Game.people.lucia.rel == rel0, "skip changes no feelings")
	var saved = JSON.parse_string(JSON.stringify(Game.facts))
	check(saved.scenes_seen.has("story_c4_dawn_ending"), "seen scenes survive save")
	Game.new_game("kim", "wheelman", true)
	Game.facts.card_shown = 1
	check(StoryScenes.next() == "", "other gangs get no Rocco scenes")
	Game.new_game("romano", "wheelman")
	Game.facts.card_shown = 1
	Game.facts.scenes_seen = {"story_c1_dish_pit": true}
	Game.story = 0
	check(StoryScenes.next() == "", "pier 9 waits until you carry the crate (story step 1)")
	Game.story = 1
	check(StoryScenes.next() == "c1_pier9_handoff", "story step 1 unlocks pier 9")
	print("PASS: story scenes" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)

func _drive() -> void:
	for i in 3000:
		await get_tree().process_frame
		var cs: Cutscene = get_tree().get_first_node_in_group("cutscene")
		if cs == null:
			if i > 5 and not (StoryScenes.seen("c3_gun_range") and not Game.facts.get("first_gun", false)): return
			continue
		if cs._asking:
			cs.pick(0)
		else:
			cs.advance()
