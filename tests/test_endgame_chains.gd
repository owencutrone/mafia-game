extends Node
## The Skyline and The Candidate chains: scenes exist and build shots; gating follows tower and politics state.
## Run as a Driver autoload in a copy of the repo.
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)
func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	Game.new_game("romano", "wheelman")
	for id in ["sky_1", "sky_2", "sky_3", "sky_4", "sky_5", "pol_1", "pol_2", "pol_3", "pol_win", "pol_lose"]:
		check(StoryScenes.shots(id).size() > 3, id + " builds shots")
		check(id in StoryScenes.HOOKED, id + " is hooked")
	Game.money = 3000
	Game._start_outfit(true)
	var b: Dictionary = Game.facts.biz
	var s := Fronts.st(b)
	check(EndgameChains.scene_for("donna") == "", "nothing before the gate")
	Game.money = 3000000
	for i in 3:
		s.props.append({"name": "x", "d": "D", "paid": 1000, "value": 400000, "reno": 0, "rented": false})
	check(EndgameChains.scene_for("donna") == "sky_1", "donna starts the skyline")
	Game.facts["sky_step"] = 1
	check(EndgameChains.scene_for("donna") != "sky_2", "sky_2 waits for the lot")
	Tower.tw(b).stage = 1
	check(EndgameChains.scene_for("donna") == "sky_2", "lot owned: sky_2")
	Game.facts["sky_step"] = 3
	Tower.tw(b).stage = 5
	check(EndgameChains.scene_for("tony") == "sky_4", "frame up: night watch")
	Game.facts["sky_step"] = 4
	Tower.tw(b).stage = 7
	Tower.tw(b).open = true
	check(EndgameChains.scene_for("lucia") == "sky_5", "tower open: the roof")
	# candidate
	Game.facts["cand_step"] = 1
	check(EndgameChains.scene_for("dom") == "", "no rally without a campaign")
	Politics.pol(b).active = true
	check(EndgameChains.scene_for("dom") == "pol_2", "rally during campaign")
	Politics.pol(b).wins = 1
	check(EndgameChains.scene_for("sal") == "pol_win", "swearing-in after a win")
	print("PASS" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
