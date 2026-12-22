extends Node
## Headless: add as a Driver autoload (see other tests)  (Kim and Hernandez crews)
var fails := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", msg)

func _ready() -> void:
	var game: Node = get_node("/root/Game")
	var voices: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/voices.json"))
	var chars: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/characters.json"))
	var npcs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npcs.json"))
	for g in ["kim", "hernandez"]:
		var ids := []
		for rk in Crew.CREW_OF[g]:
			ids.append_array(Crew.CREW_OF[g][rk])
		check(ids.size() == 3, g + " has 3 crew")
		var seen := {}
		for id in ids:
			check(game.PEOPLE.has(id) and game.PEOPLE[id].faction == g, id + " in PEOPLE with faction " + g)
			check(game.RANK_OF.has(id), id + " on cork board ladder")
			check(Crew.STARTERS.has(id), id + " has starter stats")
			var u: String = Crew.STARTERS[id][3]
			check(u != "" and Crew.ULTIMATES.has(u), id + " locked Ultimate " + u)
			check(not seen.has(u), id + " Ultimate unique in crew"); seen[u] = true
			check(voices.has(id) and chars.has(id) and npcs.has(id), id + " voice/character/npc data")
			check(FileAccess.file_exists("res://assets/portraits/%s.png" % id), id + " portrait")
			check(game.FAMILY.has(id) and game.CREW_INTRO.has(id), id + " family and intro")
			check(Schedule.home_of(id) != "", id + " has a home room")
			var home: String = Schedule.home_of(id)
			var tiles := [Interiors.ROOMS[home]["people"][id]]
			for v in Schedule.VISITS.get(id, {}).values():
				check(Interiors.ROOMS.has(v[0]), id + " visit room " + v[0])
				tiles.append(v[1])
			for t in tiles:
				check(t.x >= 0 and t.y >= 0 and t.x < 24 and t.y < 14, id + " tile in range")
	# rank 2 hires first guys, rank 3 the rest, only for the right gang (needs playable Kim/Hernandez)
	for g in (["kim", "hernandez"] if game.MULTI_FAMILY else []):
		game.new_game(g, "wheelman")
		game.story = 12
		game.crew = null
		game._promoted(2)
		check(game.crew.members.size() == 2, g + " rank 2 gives 2 guys")
		game._promoted(3)
		check(game.crew.members.size() == 3, g + " rank 3 gives 3rd")
		var vet: String = Crew.CREW_OF[g][3][0]
		check(game.crew.members[vet].skill >= Crew.RIGHT_HAND_MIN_SKILL and game.crew.set_right_hand(vet), g + " veteran can be right-hand")
		var t: Dictionary = game.talk(Crew.CREW_OF[g][2][0])
		check(t.text != "", g + " crew member talks")
		check(game.hierarchy(g).size() >= 6, g + " ladder lists crew")
	# Ultimates actually change the numbers
	if Crew.ABILITIES: # skipped while special abilities are off
		var c := Crew.new(); c.hire_known("minjun"); c.hire_known("sujin"); c.hire_known("hector")
		check(c.job_skill("minjun", ["fight"]) == 8.0, "dead eye on fights")
		check(c.job_skill("sujin", ["stealth"]) == 6.0 and c.job_skill("sujin") == 3.5, "ghost edge and weakness")
		check(c.job_skill("hector", ["driving"]) == 6.0, "wheelman")
	print("test_crews: ", "ok" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails > 0 else 0)
