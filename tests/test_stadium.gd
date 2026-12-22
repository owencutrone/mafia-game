extends Node
## Stadium cousin mission. Run as a Driver autoload in a copy of the repo.
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)
func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "wheelman")
	check(Game.PEOPLE.has("dario") and Game.people.has("dario"), "dario exists")
	check(Interiors.ROOMS.has("stadium") and City.PLACE_DEFS.stadium.interior == "stadium", "stadium has a room")
	for id in ["stad_1", "stad_2", "stad_3", "stad_4"]:
		check(StoryScenes.shots(id).size() > 3, id + " builds shots")
	check(not StadiumJob.wants("dario"), "not before chapter 2")
	Game.story = 2
	check(StadiumJob.wants("dario") and not StadiumJob.wants("lucia"), "dario first, nonna only at step 1")
	Game.facts["stadium_step"] = 1
	check(StadiumJob.wants("lucia"), "nonna joins at step 1")
	print("PASS" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
