extends Node
## Rocco's best friend Vince follows him into Part 2; if he dies the Santoros hear. Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.facts.intro_seen = true
	Game._start_outfit(false)
	check(Game.crew != null and Game.crew.members.has("vince"), "Vince comes along")
	check(Game.crew.members.size() == 1, "nobody else from the family crew")
	check(Game.facts.get("vince_comes", false), "flag set")
	Game.people.vince.alive = false
	Game.crew.members.vince.alive = false
	Game.sleep()
	check(Game.facts.get("vince_mourned", false), "the Santoros hear about Vince")
	check(StoryScenes.ready("p2_vince_funeral"), "funeral scene due")
	Game.new_game("romano", "")
	Game.people.vince.alive = false
	Game._start_outfit(false)
	check(not Game.facts.get("vince_comes", false), "no friend if he died earlier")
	print("PASS: friend" if ok else "FAIL: friend")
	get_tree().quit(0 if ok else 1)
