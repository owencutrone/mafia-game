extends Node
## Walks the Santoro story in order through the real talks and checks that each scene becomes due at its own moment,
## that nothing is due early, and that a missed scene never blocks the rest. Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func due(expect: String, why: String) -> void:
	var got: String = StoryScenes.next()
	check(got == expect, "%s: expected '%s', got '%s'" % [why, expect, got])
	if got != "" and got == expect:
		Game.facts.get_or_add("scenes_seen", {})["story_" + got] = true

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "wheelman")
	Game.facts.card_shown = 1
	Game.facts.scenes_seen = {"story_c1_dish_pit": true}
	due("", "story 0: nothing due")
	# Chapter 1
	Game.talk("lucia", ""); Game.talk("lucia", "humble"); Game.talk("lucia", "car"); Game.talk("lucia", "take")
	check(Game.story == 1, "crate in hand")
	due("c1_pier9_handoff", "arriving at Pier 9 with the crate")
	Game.talk("sal", ""); Game.talk("sal", "give")
	due("", "after the handoff, the objective is Tony")
	Game.talk("tony", ""); Game.talk("tony", "go"); Game.talk("park", ""); Game.talk("park", "take"); Game.talk("tony", ""); Game.talk("tony", "give")
	check(Game.story == 5, "suit returned, story 5")
	due("c1_meet_nicky", "Nicky meets you at Pier 9 after the suit")
	Game.talk("paulie", ""); Game.talk("paulie", "go")
	due("c1_vince_and_paulie", "at Gino's")
	Game.talk("gino", ""); Game.talk("gino", "pay")
	Game.talk("paulie", "")
	check(Game.story == 8 and Game.job.get("person", "") == "dom", "Paulie sends you to Father Dom (story %d, job %s)" % [Game.story, str(Game.job)])
	due("c1_dom_envelope", "at the church")
	Game.talk("dom", "")
	check(Game.job.get("place", "") == "home", "after Dom, go home to sleep")
	due("c1_last_run", "at home, night")
	Game.story = 9
	due("c1_alley", "Nicky found")
	check(not StoryScenes.ready("c2_uncle_frankie"), "no Chapter 2 scene during Chapter 1")
	# a missed scene never blocks the rest
	Game.new_game("romano", "wheelman")
	Game.facts.card_shown = 1
	Game.facts.scenes_seen = {"story_c1_dish_pit": true}
	Game.story = 7
	due("c1_vince_and_paulie", "the pizzeria window is still open at story 7")
	due("c1_dom_envelope", "Nicky's scene is missed once the story moved on, so the next one is due")
	# Chapter 2
	Game.new_game("romano", "wheelman")
	Game.story = 12
	Game.facts.card_shown = 2
	Game.facts.chapter = 2
	Game.facts.scenes_seen = {"story_c1_dish_pit": true}
	for id: String in ["c1_pier9_handoff", "c1_meet_nicky", "c1_vince_and_paulie", "c1_dom_envelope", "c1_last_run", "c1_alley"]:
		Game.facts.scenes_seen["story_" + id] = true
	due("c2_uncle_frankie", "the wake starts Chapter 2")
	due("c2_cousin_joey", "wake: Joey")
	due("c2_cousin_angie", "wake: Angie")
	due("c2_napkin_map", "Sal's napkin map")
	due("", "the lessons wait for a practice run")
	Game.job = {"lesson": "2_0", "run": true, "person": "ray"}
	due("c2_ray_diner", "Ray, with lesson 1")
	Game.facts["lesson_2_0"] = true
	Game.job = {"lesson": "2_1", "run": true, "person": "rosa"}
	due("c2_rosa", "Rosa, with lesson 2")
	Game.facts["lesson_2_1"] = true
	Game.job = {"lesson": "2_2", "run": true, "person": "tal"}
	due("c2_pastel_bathhouse", "Tal, with lesson 3")
	Game.facts["lesson_2_2"] = true
	Game.job = {}
	due("c2_mateo_border", "Mateo")
	due("c2_sal_fight", "the fight")
	due("c2_vince_casserole", "casserole")
	due("c2_nonna_night", "Nonna's kitchen ends Chapter 2")
	Game.talk("sal", "")
	check(Game.chapter() == 3, "Chapter 3 starts after Nonna's kitchen (got %d)" % Game.chapter())
	# Chapter 3
	Game.facts.card_shown = 3
	Game.job = {"lesson": "3_0", "run": true, "person": "donna"}
	due("c3_donna_books", "Donna's books")
	Game.facts["lesson_3_0"] = true
	Game.job = {"lesson": "3_1", "run": true, "person": "gino"}
	due("c3_tony_risk", "Tony on risk")
	Game.facts["lesson_3_1"] = true
	Game.job = {"lesson": "3_2", "run": true, "person": "dooho"}
	due("c3_sitdown_dooho", "the sit-down")
	Game.facts["lesson_3_2"] = true
	Game.job = {}
	check(StoryScenes.next() == "c3_gun_range", "range after the sit-down")
	Game.facts.scenes_seen["story_c3_gun_range"] = true
	Game.job = {"lesson": "3_3", "run": true, "person": "lucia"}
	due("c3_sunday_dinner", "Sunday dinner")
	due("c3_offer", "the offer, same visit")
	# every scene: valid place, a clock, nobody talks before they exist
	for id: String in StoryScenes.ORDER:
		var sc: Dictionary = StoryScenes.scenes()[id]
		check(StoryScenes.PLACE_NAMES.has(sc.get("place", "")) or sc.get("place", "") in ["car", "home"], "%s: place %s" % [id, sc.get("place", "")])
		if not id in StoryScenes.HOOKED and id != "c1_dish_pit" and not id.begins_with("p2_"):
			check(StoryScenes.AT.has(id), "%s has a trigger place" % id)
		for b: Dictionary in sc.beats:
			check(not str(b.text).contains("Chapter 5"), "%s says Chapter 5" % id)
	print("PASS: story order" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
