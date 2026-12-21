extends Node
## DEV_SKIP: the "[TEST] Skip to business" start is a consistent Part 2 game and survives a save. Run as a Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.save_slot = 3
	Game.dev_skip_to_business()
	check(Game.chapter() == 5 and Game.owns_gang and Game.story == 12, "in part 2")
	check(Game.facts.has("biz") and int(Game.facts.biz.guide) == 4, "business and guided week live")
	check(Game.crew != null and Game.crew.members.size() <= 1, "starts with at most Vince in the crew")
	check(Game.money > 0 and Game.facts.hideout == "trailer", "cash and hideout")
	check(Game.job.get("title", "") == "Your own outfit" and Game.job.text != "", "job text")
	var b: Dictionary = Game.facts.biz
	check(Production.setup(b, Game, "weed", "") .begins_with("You set up"), "a production line can be set up")
	check(Game.save_game(), "saves")
	Game.new_game("romano", "")
	check(Game.load_game(3) and Game.chapter() == 5 and Game.crew != null, "loads")
	Game.delete_slot(3)
	print("DEV SKIP OK" if ok else "DEV SKIP FAILED")
	get_tree().quit(0 if ok else 1)
